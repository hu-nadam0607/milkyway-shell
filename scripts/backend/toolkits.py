"""The shell's colours for GTK and Qt programs, changed while they run.

GTK 4 with libadwaita  goes by the system's light/dark setting; milkyway.css holds the shades of both
GTK 3, plain GTK 4     read a theme again only when its name changes, hence milkyway-a and milkyway-b by turns
Qt 5 and 6             qtengine watches its colours; KDE programs also take kdeglobals
qutebrowser            reads its own config again
Luciole                only gets told light or dark
Icons, cursor          drawn here (icons.py, cursors.py), also by turns; Niri reads its cursor from modules/cursor.kdl
Qt Creator, Shotcut    the same, for their next start
Browsers, Electron     follow the light/dark setting too, through the desktop portal

Each part only works where the theme is switched on (see themes/README.md).
Transparency and blur need nothing here: Niri puts them on every window (modules/rules.kdl).
"""
import colorsys
import configparser
import glob
import json
import os
import re
import socket
import subprocess
import time

import paths
from backend import cursors, icons as drawn

HOME = os.path.expanduser("~")
CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
DATA = os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local/share")
INTERFACE = "org.gnome.desktop.interface"
# The accents GNOME programs know; they can't take any other while running
GNOME_ACCENTS = {"blue": "#3584E4", "teal": "#2190A4", "green": "#3A944A", "yellow": "#C88800", "orange": "#ED5B00",
                 "red": "#E62D42", "pink": "#D56199", "purple": "#9141AC"}


def hls(h):
    return colorsys.rgb_to_hls(*(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)))


def gnome_accent(h):
    hue, _, sat = hls(h)
    if sat < 0.15:
        return "slate"
    return min(GNOME_ACCENTS, key=lambda n: abs((hls(GNOME_ACCENTS[n])[0] - hue + 0.5) % 1 - 0.5))


def surfaces(p):
    """libadwaita's names for the surfaces of a window"""
    window, view = (p["panel"], p["bg"]) if p["light"] else (p["bg"], p["panel"])
    return {
        "window": window, "view": view, "headerbar": window, "sidebar": p["raised"] if p["light"] else p["panel"],
        "secondary_sidebar": window, "card": p["bg"] if p["light"] else p["raised"], "popover": p["bg"] if p["light"] else p["raised"],
        "dialog": p["bg"] if p["light"] else p["panel"], "thumbnail": p["bg"] if p["light"] else p["raised"],
    }


def css_names(p):
    """For themes that go by @define-color"""
    lines = []
    for name, c in surfaces(p).items():
        lines += [f"@define-color {name}_bg_color {c};", f"@define-color {name}_fg_color {p['fg']};"]
    lines += [f"@define-color {n}_backdrop_color {surfaces(p)[n]};" for n in ("headerbar", "sidebar", "secondary_sidebar")]
    lines += [f"@define-color accent_bg_color {p['accent']};", f"@define-color accent_fg_color {p['ink']};", f"@define-color accent_color {p['accent']};"]
    for name, c in {"destructive": "red", "error": "red", "success": "green", "warning": "yellow"}.items():
        lines += [f"@define-color {name}_bg_color {p[c]};", f"@define-color {name}_fg_color {p['bg']};", f"@define-color {name}_color {p[c]};"]
    return "\n".join(lines) + "\n"


def css_vars(p):
    """For libadwaita; without the accent, which it takes from the system"""
    out = []
    for name, c in surfaces(p).items():
        n = name.replace("_", "-")
        out += [f"--{n}-bg-color: {c};", f"--{n}-fg-color: {p['fg']};"]
    out += [f"--{n}-backdrop-color: {surfaces(p)[n.replace('-', '_')]};" for n in ("headerbar", "sidebar", "secondary-sidebar")]
    return ":root {\n  " + "\n  ".join(out) + "\n}\n"


def gtk4_shades(both):
    """gtk-4.0/milkyway.css; the system's light/dark setting picks the half that counts"""
    return "/* Written by milkyway-shell (scripts/backend/toolkits.py) */\n" + "\n".join(
        f"@media (prefers-color-scheme: {n}) {{\n{css_vars(q)}}}" for n, q in both.items())


def gsettings(*args):
    return subprocess.run(["gsettings", *args], capture_output=True, text=True, check=False, timeout=5).stdout.strip().strip("'")


def gtk(p, both, write):
    theme = gsettings("get", INTERFACE, "gtk-theme")
    now = re.fullmatch(r"milkyway-([ab])", theme)
    if not now:
        return
    write(os.path.join(CONFIG, "gtk-4.0/milkyway.css"), gtk4_shades(both).encode())

    def files(side):
        base = os.path.join(DATA, "themes", "milkyway-" + side)
        yield os.path.join(base, "index.theme"), f"[Desktop Entry]\nType=X-GNOME-Metatheme\nName=milkyway-{side}\n[X-GNOME-Metatheme]\nGtkTheme=milkyway-{side}\n"
        source = "adw-gtk3" if p["light"] else "adw-gtk3-dark"
        for v in ("3.0", "4.0"):
            css = f'@import url("file:///usr/share/themes/{source}/gtk-{v}/gtk.css");\n' + css_names(p) + (css_vars(p) if v == "4.0" else "")
            # Programs that insist on a dark theme get the same one
            for name in ("gtk.css", "gtk-dark.css"):
                yield os.path.join(base, f"gtk-{v}", name), css

    def same(path, text):
        try:
            with open(path, encoding="utf-8") as f:
                return f.read() == text
        except OSError:
            return False
    if not all(same(*x) for x in files(now[1])):
        other = "b" if now[1] == "a" else "a"
        for path, text in files(other):
            write(path, text.encode())
        gsettings("set", INTERFACE, "gtk-theme", "milkyway-" + other)
    want = {"color-scheme": "prefer-light" if p["light"] else "prefer-dark", "accent-color": gnome_accent(p["accent"]), "icon-theme": icons(p)}
    for key, value in want.items():
        if value and gsettings("get", INTERFACE, key) != value:
            gsettings("set", INTERFACE, key, value)


def before(key, value=None):
    """What was set before our own came; put back when they are switched off"""
    path = os.path.join(HOME, ".local/state/milkyway-shell/look-before.json")
    try:
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        d = {}
    if value is not None:
        with open(path, "w", encoding="utf-8") as f:
            json.dump({**d, key: value}, f)
    return d.get(key, "")


def turn(key, prefix, mark, make):
    """Draws the side that is not in use and switches over, if the one in use has another mark"""
    now = gsettings("get", INTERFACE, key)
    side = re.fullmatch(prefix + "-([ab])", now)
    if not side:
        before(key, now)
    try:
        with open(os.path.join(DATA, "icons", now, "stamp"), encoding="utf-8") as f:
            if side and f.read() == mark:
                return now
    except OSError:
        pass
    name = prefix + ("-b" if side and side[1] == "a" else "-a")
    make(name)
    gsettings("set", INTERFACE, key, name)
    return name


def put_back(key, prefix, other):
    if re.fullmatch(prefix + "-[ab]", gsettings("get", INTERFACE, key)):
        gsettings("set", INTERFACE, key, before(key) or other)


def own_icons(p, on, write):
    apps = drawn.programs()
    # Where the shell itself finds the pictures
    write(os.path.join(HOME, ".local/state/milkyway-shell/icons.json"), json.dumps(apps, indent=0).encode())
    if not on:
        put_back("icon-theme", "milkyway", "Adwaita")
        return
    parent = "Papirus-Light" if p["light"] else "Papirus-Dark"
    if not os.path.isdir("/usr/share/icons/" + parent):
        parent = before("icon-theme") or "Adwaita"
    turn("icon-theme", "milkyway", drawn.stamp(p, apps), lambda name: drawn.build(p, name, parent, apps, write))


def own_cursor(p, on, write):
    niri = paths.MODULES
    head = "// Written by milkyway-shell (Settings, Appearance, Icons and cursor)\n"
    if on:
        try:
            name = turn("cursor-theme", "milkyway-cursor", cursors.stamp(p), lambda name: cursors.build(p, name, write))
        except (ImportError, ValueError) as e:       # no pycairo or no librsvg
            print("cursor:", e)
            return
        text = head + f'cursor {{\n    xcursor-theme "{name}"\n    xcursor-size {gsettings("get", INTERFACE, "cursor-size") or 24}\n}}\n'
    else:
        put_back("cursor-theme", "milkyway-cursor", "default")
        text = head
    if os.path.isdir(niri):
        write(os.path.join(niri, "cursor.kdl"), text.encode())


def icons(p):
    """The light or dark sibling of the icon theme in use, if it has one"""
    name = gsettings("get", INTERFACE, "icon-theme")
    base = re.sub(r"[-_](dark|light)$", "", name, flags=re.I)
    for d in (os.path.join(DATA, "icons"), os.path.join(HOME, ".icons"), "/usr/share/icons"):
        for end in ("-Light", "-light", "_Light") if p["light"] else ("-Dark", "-dark", "_Dark"):
            if name != base and os.path.isdir(os.path.join(d, base + end)):
                return base + end
    return name


def kde_colours(p):
    """KDE's colour groups, which qtengine reads as well"""
    s, rgb = surfaces(p), lambda h: ",".join(str(int(h[i:i + 2], 16)) for i in (1, 3, 5))
    out = {}
    for group, bg, alt in (("Window", s["window"], s["sidebar"]), ("View", s["view"], s["window"]), ("Button", p["raised"], p["line"]),
                           ("Tooltip", s["popover"], s["window"]), ("Header", s["window"], s["sidebar"]), ("Complementary", s["sidebar"], s["window"]),
                           ("Selection", p["accent"], p["accent"])):
        on = group == "Selection"
        fg = lambda c: rgb(p["ink"] if on else p[c])
        out[f"Colors:{group}"] = {
            "BackgroundNormal": rgb(bg), "BackgroundAlternate": rgb(alt), "ForegroundNormal": fg("fg"), "ForegroundInactive": fg("muted"),
            "ForegroundActive": fg("accent"), "ForegroundLink": fg("accent"), "ForegroundVisited": fg("purple"), "ForegroundNegative": fg("red"),
            "ForegroundNeutral": fg("yellow"), "ForegroundPositive": fg("green"), "DecorationFocus": rgb(p["accent"]), "DecorationHover": rgb(p["accent"]),
        }
    return out


def ini_text(sections):
    return "\n".join(f"[{name}]\n" + "".join(f"{k}={v}\n" for k, v in keys.items()) for name, keys in sections.items()).encode()


def qt(p, write):
    """Qt 5 and 6, by way of qtengine: running programs notice a new milkyway.colors by themselves"""
    folder = os.path.join(CONFIG, "qtengine")
    conf = os.path.join(folder, "config.json")
    try:
        with open(conf, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        return
    if "/milkyway.colors\"" not in text:
        return
    write(conf, re.sub(r'("iconTheme":\s*")[^"]*', lambda m: m[1] + icons(p), text).encode())
    write(os.path.join(folder, "milkyway.colors"), ini_text({"General": {"ColorScheme": "milkyway", "Name": "milkyway"}, **kde_colours(p)}))


def kde(p, write):
    """The same for KDE's own programs, merged into kdeglobals; only if that says the scheme is ours"""
    path = os.path.join(CONFIG, "kdeglobals")
    ini = configparser.RawConfigParser(strict=False, delimiters=("=",))
    ini.optionxform = str
    if not ini.read(path, encoding="utf-8") or ini.get("General", "ColorScheme", fallback="") != "milkyway":
        return
    if not ini.has_section("Icons"):
        ini.add_section("Icons")
    ini["Icons"]["Theme"] = icons(p)
    if write(path, ini_text({**{n: dict(ini[n]) for n in ini.sections()}, **kde_colours(p)})):
        subprocess.run(["dbus-send", "--type=signal", "/KGlobalSettings", "org.kde.KGlobalSettings.notifyChange", "int32:0", "int32:0"], check=False, timeout=5)


def luciole(p, write):
    """A file manager with a toolkit and a look of its own. It only gets told whether it's day or night."""
    path = os.path.join(CONFIG, "luciole/config.toml")
    if not os.path.isdir(os.path.dirname(path)):
        return
    try:
        with open(path, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        text = "[browser]\n"
    line = f'color_scheme = "{"light" if p["light"] else "dark"}"'
    new, n = re.subn(r"^color_scheme\s*=.*$", line, text, flags=re.M)
    if not n:
        new, n = re.subn(r"^\[browser\][^\n]*$", lambda m: m[0] + "\n" + line, text, count=1, flags=re.M)
    write(path, (new if n else text + "\n[browser]\n" + line + "\n").encode())


def next_start(p, write):
    """Programs that read their theme when they start and save their settings when they quit; a running one is left alone"""
    day = "light" if p["light"] else "dark"
    for name, path, old, new in (("qtcreator", "QtProject/QtCreator.ini", r"^CreatorTheme=(?:dark|light)-2024$", f"CreatorTheme={day}-2024"),
                                 ("shotcut", "Meltytech/Shotcut.conf", r"^theme=(?:dark|light)$", f"theme={day}")):
        path = os.path.join(CONFIG, path)
        try:
            with open(path, encoding="utf-8") as f:
                text = f.read()
        except OSError:
            continue
        if subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", name], capture_output=True, check=False).returncode == 0:
            continue
        if name == "shotcut" and not re.search(r"^theme=", text, re.M):
            text = re.sub(r"^\[General\]$", "[General]\ntheme=dark", text, count=1, flags=re.M)
        write(path, re.sub(old, new, text, flags=re.M).encode())


def startpage(both, write):
    """Colours of qutebrowser's start page, if it asks for them"""
    folder = os.path.join(CONFIG, "qutebrowser/startpage")
    try:
        with open(os.path.join(folder, "index.html"), encoding="utf-8") as f:
            if 'href="milkyway.css"' not in f.read():
                return
    except OSError:
        return
    num = lambda h: " ".join(str(int(h[i:i + 2], 16)) for i in (1, 3, 5))
    out = ["/* Written by milkyway-shell (scripts/backend/toolkits.py) */"]
    for name, q in both.items():
        keys = {"accent": num(q["accent"]), "glass": num(q["bg"]), "fg": num(q["fg"]), "soft": num(q["soft"]), "muted": num(q["muted"]),
                "veil": f"rgb({num(q['bg'])} / {0.8 if q['light'] else 0.12})", "shadow": "none" if q["light"] else "0 2px 10px rgb(0 0 0 / 0.7)"}
        out.append(f"@media (prefers-color-scheme: {name}) {{ :root {{ " + " ".join(f"--{k}: {v};" for k, v in keys.items()) + " } }")
    write(os.path.join(folder, "milkyway.css"), ("\n".join(out) + "\n").encode())


def qutebrowser():
    """Its theme (themes/qutebrowser) works from palette.json; tell running ones to read it again.

    Open pages take the new setting only when some option of theirs changes, so one is turned over and back.
    """
    sockets = glob.glob(os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), "qutebrowser/ipc-*"))
    if sockets:
        time.sleep(0.6)           # the portal's message has to get there first
    turn = ":config-cycle -t content.print_element_backgrounds"
    ask = json.dumps({"args": [":config-source", turn, turn], "target_arg": "", "protocol_version": 1}).encode() + b"\n"
    for path in sockets:
        try:
            with socket.socket(socket.AF_UNIX) as s:
                s.settimeout(1)
                s.connect(path)
                s.sendall(ask)
        except OSError:
            pass


def apply(p, both, write, changed, own=()):
    parts = [lambda: own_icons(p, "icons" in own, write), lambda: own_cursor(both["dark"], "cursor" in own, write), lambda: gtk(p, both, write), lambda: qt(p, write), lambda: kde(p, write), lambda: luciole(p, write), lambda: next_start(p, write), lambda: startpage(both, write)] + ([qutebrowser] if changed else [])
    for part in parts:
        try:
            part()
        except (OSError, subprocess.SubprocessError, configparser.Error) as e:
            print("app themes:", e)
