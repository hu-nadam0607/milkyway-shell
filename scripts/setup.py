#!/usr/bin/env python3
"""Installs, updates and removes milkyway-shell for the current user. Works in the home folder only and never installs packages.
  install [--dry-run] [--yes] [--no-themes] [--anyway]     --anyway: even if something needed is missing
  update [--no-pull]     fetches the new version and merges it with what was changed in ~/.config/niri
  remove [--yes]         puts everything back the way it was
  check                  only says which packages are missing
What gets replaced is kept in ~/.local/state/milkyway-shell/setup/originals; journal.json there says where it belongs.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
import kdl

HOME = os.path.expanduser("~")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(HOME, ".config")
NIRI = os.path.join(CONFIG, "niri")
SETUP = os.path.join(HOME, ".local/state/milkyway-shell/setup")
JOURNAL, ORIGINALS, BASE = (os.path.join(SETUP, n) for n in ("journal.json", "originals", "niri-base"))
HU = (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "").startswith("hu")
INTERFACE = "org.gnome.desktop.interface"


def say(hu, en=None):
    print(hu if HU or en is None else en)


def stop(hu, en):
    sys.exit(hu if HU else en)


def ask(hu, en, default=False):
    if "--yes" in sys.argv:
        return True
    if not sys.stdin.isatty():
        stop("Nincs kit megkérdezni; --yes kapcsolóval kérdés nélkül fut.", "Nobody to ask; run it with --yes to go without questions.")
    yes, no = ("i", "n") if HU else ("y", "n")
    hint = f"[{yes.upper()}/{no}]" if default else f"[{yes}/{no.upper()}]"
    answer = input(f"{hu if HU else en} {hint} ").strip().lower()
    return answer[:1] in ("i", "y") if answer else default


def out(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=20, check=False).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def short(path):
    return path.replace(HOME, "~", 1)


# --- What it takes ---

def font(name):
    return lambda: name in out("fc-list", ":", "family")


def module(name):
    return lambda: subprocess.run([sys.executable, "-c", f"import {name}"], capture_output=True, check=False).returncode == 0


def quickshell():
    m = re.search(r"(\d+)\.(\d+)", out("quickshell", "--version"))
    return m is not None and (int(m[1]), int(m[2])) >= (0, 3)


def plugin(kind, name):
    return lambda: bool(glob.glob(f"/usr/lib/qt6/plugins/{kind}/*{name}*"))


# package, how to tell that it's there (a command, or a function), is it in the AUR
NEEDED = [
    ("niri", "niri", False), ("quickshell", quickshell, False), ("python-pillow", module("PIL"), False), ("python-gobject", module("gi"), False),
    ("networkmanager", "nmcli", False), ("bluez-utils", "bluetoothctl", False), ("wireplumber", "wpctl", False), ("libpulse", "pactl", False),
    ("awww", "awww", False), ("polkit", "pkexec", False), ("grim", "grim", False), ("slurp", "slurp", False), ("wl-clipboard", "wl-copy", False),
    ("cliphist", "cliphist", False), ("ffmpeg", "ffmpeg", False), ("libnotify", "notify-send", False), ("curl", "curl", False), ("playerctl", "playerctl", False),
    ("inter-font", font("Inter"), False), ("ttf-jetbrains-mono-nerd", font("JetBrainsMono Nerd Font"), False),
]
NICE = [
    ("xdg-desktop-portal-gnome", lambda: os.path.exists("/usr/lib/xdg-desktop-portal-gnome"), False, "képernyőmegosztás", "screen sharing"),
    ("xwayland-satellite", "xwayland-satellite", False, "X11-es programok", "X11 programs"),
    ("udisks2", "udisksctl", False, "pendrive-ok", "USB drives"),
    ("bluez-obex", "obexctl", False, "fájlküldés Bluetoothon", "sending files over Bluetooth"),
    ("hyprlock", "hyprlock", False, "tartalék képernyőzár", "stand-in for the lock screen"),
    ("git", "git", False, "frissítés", "updates"),
    ("pacman-contrib", "checkupdates", False, "frissítések figyelése", "looking for updates"),
    ("fastfetch", "fastfetch", False, "milkyway-fetch", "milkyway-fetch"),
    ("adw-gtk-theme", lambda: os.path.isdir("/usr/share/themes/adw-gtk3"), False, "GTK-programok színei", "colours of GTK programs"),
    ("qtengine", plugin("platformthemes", "engine"), True, "Qt-programok színei", "colours of Qt programs"),
    ("darkly-bin", plugin("styles", "arkly"), True, "Qt-programok színei", "colours of Qt programs"),
    ("mpvpaper", "mpvpaper", True, "mozgó háttérképek", "live wallpapers"),
    ("sawari-git", "sawari", True, "hangsávok", "visualiser"),
    ("papirus-icon-theme", lambda: os.path.isdir("/usr/share/icons/Papirus"), False, "a programok ikonjai", "pictures of the programs"),
    ("python-cairo", module("cairo"), False, "saját egérkurzor", "mouse cursor of its own"),
]


def there(test):
    return test() if callable(test) else shutil.which(test) is not None


def check():
    """Prints what is missing; True if all that is needed is there"""
    missing = [p for p, test, _ in NEEDED if not there(test)]
    nice = [(p, aur, hu if HU else en) for p, test, aur, hu, en in NICE if not there(test)]
    if missing:
        say("\nHiányzik, és szükség van rá:", "\nMissing, and needed:")
        print("  sudo pacman -S --needed " + " ".join(missing))
    if nice:
        say("\nNem kötelező, de ezek nélkül kimarad valami:", "\nOptional, but something is left out without them:")
        for p, aur, why in nice:
            print(f"  {p}{' (AUR)' if aur else ''}: {why}")
    if not missing and not nice:
        say("Minden szükséges csomag megvan.", "All packages are there.")
    return not missing


# --- The journal: what was there before ---

def read_journal():
    try:
        with open(JOURNAL, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def write_journal(j):
    os.makedirs(SETUP, exist_ok=True)
    with open(JOURNAL + ".tmp", "w", encoding="utf-8") as f:
        json.dump(j, f, indent=1)
    os.replace(JOURNAL + ".tmp", JOURNAL)


def make_folder(j, path):
    """Folders that weren't there are remembered, so that they can go again"""
    if not os.path.isdir(path):
        make_folder(j, os.path.dirname(path))
        j["folders"].append(os.path.relpath(path, HOME))
        write_journal(j)
        os.mkdir(path)


def sweep():
    """Half-made configurations of an installation that was cut short"""
    for left in glob.glob(os.path.join(CONFIG, ".milkyway-niri-*")):
        shutil.rmtree(left, ignore_errors=True)


def claim(j, path):
    """Puts away what is at the path. It is written down first, so that an interrupted installation can be undone too."""
    rel = os.path.relpath(path, HOME)
    if any(e["path"] == rel for e in j["files"]):
        return
    had = os.path.lexists(path)
    j["files"].append({"path": rel, "had": had})
    write_journal(j)
    if had:
        os.makedirs(os.path.dirname(os.path.join(ORIGINALS, rel)), exist_ok=True)
        shutil.move(path, os.path.join(ORIGINALS, rel))
    make_folder(j, os.path.dirname(path))


def place(j, path, text):
    claim(j, path)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def link(j, path, target):
    if os.path.realpath(path) != os.path.realpath(target):
        claim(j, path)
        os.symlink(target, path)


# --- Niri ---

def valid(folder):
    """'' if Niri takes the configuration, else its complaint"""
    if not shutil.which("niri"):
        return ""
    res = subprocess.run(["niri", "validate", "-c", os.path.join(folder, "config.kdl")], capture_output=True, text=True, check=False)
    return "" if res.returncode == 0 else re.sub(r"\x1b\[[0-9;]*m", "", res.stderr).strip()[-1500:]


def collect(path, words, seen=None):
    """The top-level blocks of these names from a configuration and everything it includes"""
    seen = set() if seen is None else seen
    path = os.path.realpath(path)
    if path in seen:
        return []
    seen.add(path)
    text, found = kdl.read(path), []
    for n in kdl.nodes(text):
        if name := kdl.included(text, n):
            found += collect(os.path.join(os.path.dirname(path), name), words, seen)
        elif n.word in words and n.a is not None:
            found.append((n.word, text[n.start:n.end]))
    return found


# Which program a shortcut starts depends on what is installed; the first one found is taken
CHOICES = {
    "ghostty": ["ghostty", "kitty", "alacritty", "foot", "wezterm", "konsole", "ptyxis", "gnome-terminal", "xfce4-terminal", "xterm"],
}


def own_programs(text):
    span = kdl.follow(text, ["binds"])
    for n in reversed(list(kdl.nodes(text, *span))):
        action = next(kdl.nodes(text, n.a, n.b), None) if n.a is not None else None
        if not action or action.word != "spawn" or os.path.basename(action.arg) == "milkyway" or shutil.which(action.arg):
            continue
        other = next((c for c in CHOICES.get(action.arg, []) if shutil.which(c)), None)
        if other:
            text = text[:n.start] + text[n.start:n.end].replace(f'"{action.arg}"', f'"{other}"') + text[n.end:]
        else:
            text = kdl.put(text, ["binds"], {n.word: None})
    return text


def own_keyboard(text):
    """The layout the system is set to"""
    status = out("localectl", "status")
    found = {k: m[1] for k in ("Layout", "Variant") if (m := re.search(rf"X11 {k}: ([\w,-]+)", status))}
    return kdl.put(text, ["input", "keyboard", "xkb"], {w.lower(): f'{w.lower()} "{found[w]}"' if w in found else None for w in ("Layout", "Variant")})


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def give_user_file(folder):
    """The file for the user's own changes. Written once; from then on it is theirs. It isn't among the files of niri/,
    so that merging an update cannot get at it even by mistake."""
    path = os.path.join(folder, "user.kdl")
    if os.path.lexists(path):
        return False
    write(path, kdl.read(os.path.join(ROOT, "niri-user", "hu.kdl" if HU else "en.kdl")))
    return True


def build_niri(folder):
    """Our configuration, with the screens, keyboard and mouse of the one that was there"""
    shutil.copytree(os.path.join(ROOT, "niri"), folder, dirs_exist_ok=True)
    mod = os.path.join(folder, "modules")
    apps, inputs, outputs = (os.path.join(mod, n) for n in ("binds/apps.kdl", "input.kdl", "outputs.kdl"))
    write(apps, own_programs(kdl.read(apps)))
    old = collect(os.path.join(NIRI, "config.kdl"), ("input", "output")) if os.path.exists(os.path.join(NIRI, "config.kdl")) else []
    kept = []
    for word, path in (("input", inputs), ("output", outputs)):
        blocks = [text for w, text in old if w == word]
        if not blocks:
            continue
        before = kdl.read(path)
        write(path, "// Taken over from the configuration that was here before\n" + "\n".join(blocks) + "\n")
        if valid(folder):
            write(path, before)
        else:
            kept.append(word)
    if "input" not in kept:
        write(inputs, own_keyboard(kdl.read(inputs)))
    give_user_file(folder)
    return kept


# --- Other programs ---

def themes():
    """name, files it touches: [(path, function giving the new text from the old one)]"""
    def ours(name):
        return lambda _: kdl.read(os.path.join(ROOT, "themes", name))

    def ghostty(old):
        lines = [x for x in old.splitlines() if not re.match(r"\s*theme\s*=", x)]
        return "\n".join(lines + ["theme = milkyway"]) + "\n"

    def kdeglobals(old):
        if not old:
            return ours("qt/kdeglobals")(old)
        old = re.sub(r"(?m)^ColorScheme=.*\n?", "", old)
        return re.sub(r"(?m)^\[General\]$", "[General]\nColorScheme=milkyway", old, count=1) if re.search(r"(?m)^\[General\]$", old) else old + "\n[General]\nColorScheme=milkyway\n"

    def c(*p):
        return os.path.join(CONFIG, *p)

    found = []
    if there(NICE[7][1]):
        found.append(("GTK", [(c("gtk-3.0/gtk.css"), ours("gtk/gtk-3.css")), (c("gtk-3.0/thunar.css"), ours("gtk/thunar.css")), (c("gtk-4.0/gtk.css"), ours("gtk/gtk-4.css"))]))
    if there(NICE[8][1]) and there(NICE[9][1]):
        found.append(("Qt", [(c("qtengine/config.json"), ours("qt/qtengine.json")), (c("kdeglobals"), kdeglobals)]))
    if shutil.which("ghostty"):
        found.append(("Ghostty", [(c("ghostty/config"), ghostty)]))
    if shutil.which("yazi"):
        found.append(("Yazi", [(c("yazi/theme.toml"), lambda _: '[flavor]\ndark  = "milkyway-a"\nlight = "milkyway-a"\n')]))
    if shutil.which("starship") and shutil.which("ghostty"):
        found.append(("Starship", [(c("starship.toml"), ours("starship.toml"))]))
    if os.path.exists(c("nvim/lazyvim.json")):
        found.append(("LazyVim", [(c("nvim/lua/plugins/milkyway.lua"), ours("nvim/lazyvim.lua"))]))
    if shutil.which("qutebrowser") and os.path.exists(c("qutebrowser/config.py")):
        found.append(("qutebrowser", [(c("qutebrowser/milkyway.py"), ours("qutebrowser/milkyway.py")),
                                      (c("qutebrowser/config.py"), lambda old: old if "milkyway.py" in old else old.rstrip() + '\nconfig.source("milkyway.py")\n')]))
    # Every version of Blender has a folder of its own, there once it has been started
    versions = [v for v in (os.listdir(c("blender")) if os.path.isdir(c("blender")) else []) if re.fullmatch(r"\d+\.\d+", v) and os.path.isdir(c("blender", v, "config"))]
    if shutil.which("blender") and versions:
        newest = max(versions, key=lambda v: [int(n) for n in v.split(".")])
        found.append(("Blender", [(c("blender", newest, "scripts/startup/milkyway.py"), ours("blender/milkyway.py"))]))
    return found


def put_themes(j, chosen):
    for name, files in chosen:
        for path, make in files:
            text = kdl.read(path)
            new = make(text)
            if new != text:
                place(j, path, new)
        if name == "GTK":
            j["gsettings"] = {"gtk-theme": out("gsettings", "get", INTERFACE, "gtk-theme")}
            write_journal(j)
            subprocess.run(["gsettings", "set", INTERFACE, "gtk-theme", "milkyway-a"], check=False)


# --- The commands ---

def install():
    dry = "--dry-run" in sys.argv
    if os.environ.get("XDG_CONFIG_HOME", CONFIG).rstrip("/") != CONFIG:
        stop("Az XDG_CONFIG_HOME máshová mutat, ezt még nem tudom kezelni.", "XDG_CONFIG_HOME points elsewhere; that isn't supported yet.")
    if read_journal() is not None:
        stop("Már telepítve van. Frissítés: milkyway update, eltávolítás: milkyway remove", "Already installed. To update: milkyway update, to remove: milkyway remove")
    if os.path.exists(os.path.join(NIRI, "modules/binds/shell.kdl")):
        stop("A ~/.config/niri már a milkyway-shellé, tehát kézzel lett telepítve. Nem nyúltam semmihez.",
             "~/.config/niri is that of milkyway-shell already, so it was set up by hand. Nothing was changed.")
    if not check() and not dry and "--anyway" not in sys.argv:
        stop("\nTelepítsd ezeket, majd indítsd újra. Nem nyúltam semmihez.", "\nInstall these, then run this again. Nothing was changed.")

    os.makedirs(CONFIG, exist_ok=True)
    sweep()
    folder = tempfile.mkdtemp(prefix=".milkyway-niri-", dir=CONFIG)
    try:
        os.chmod(folder, 0o755)
        kept = build_niri(folder)
        problem = valid(folder)
        if problem:
            stop("A Niri nem fogadja el a beállításokat; valószínűleg túl régi (26.12-vel készült). Nem nyúltam semmihez.\n" + problem,
                 "Niri doesn't accept the configuration; it is probably too old (this was made with 26.12). Nothing was changed.\n" + problem)
        look = themes() if "--no-themes" not in sys.argv else []

        say("\nEz fog történni:", "\nThis is what will happen:")
        bins = os.path.join(HOME, ".local/bin")
        if os.path.lexists(NIRI):
            say(f"  - {short(NIRI)} félrekerül, helyére a milkyway-shell beállításai jönnek", f"  - {short(NIRI)} is put aside and replaced by the one of milkyway-shell")
            if kept:
                say("    (a monitor-, billentyűzet- és egérbeállításaid megmaradnak; a saját billentyűid és ablakszabályaid nem)",
                    "    (your screen, keyboard and mouse settings are kept; your own shortcuts and window rules aren't)")
        else:
            say(f"  - {short(NIRI)} létrejön", f"  - {short(NIRI)} is created")
        say(f"  - a milkyway parancs a {short(bins)} mappába kerül", f"  - the milkyway command goes to {short(bins)}")
        if look:
            say("  - külön kérdés után a shell színeit kapja: " + ", ".join(n for n, _ in look), "  - after another question these take the colours of the shell: " + ", ".join(n for n, _ in look))
        say(f"  - amit lecserélek, az ide kerül: {short(ORIGINALS)}; a „milkyway remove” mindent visszatesz",
            f"  - what gets replaced is kept in {short(ORIGINALS)}; \"milkyway remove\" puts it all back")
        if dry:
            say("\nCsak próba volt, nem nyúltam semmihez.", "\nThis was a dry run; nothing was changed.")
            return
        if not ask("\nMehet?", "\nGo ahead?", True):
            stop("Rendben, nem nyúltam semmihez.", "All right, nothing was changed.")
        chosen = look if look and ask("A felsorolt programok színeit is átvegye a shell?", "Should the shell colour those programs too?", True) else []

        j = {"files": [], "folders": [], "gsettings": {}}
        os.makedirs(SETUP, exist_ok=True)
        shutil.copytree(os.path.join(ROOT, "niri"), BASE, dirs_exist_ok=True)
        claim(j, NIRI)
        os.rename(folder, NIRI)
    finally:
        shutil.rmtree(folder, ignore_errors=True)
    link(j, os.path.join(CONFIG, "quickshell/milkyway-shell"), ROOT)
    link(j, os.path.join(bins, "milkyway"), os.path.join(ROOT, "bin/milkyway"))
    if shutil.which("fastfetch"):
        link(j, os.path.join(bins, "milkyway-fetch"), os.path.join(ROOT, "fastfetch/milkyway-fetch"))
    prefs = os.path.join(CONFIG, "milkyway-shell/prefs.json")
    if not os.path.exists(prefs):
        os.makedirs(os.path.dirname(prefs), exist_ok=True)
        write(prefs, json.dumps({"lang": "hu" if HU else "en"}))
    put_themes(j, chosen)

    say("\nKész. Jelentkezz ki, és a belépésnél válaszd a Nirit.", "\nDone. Log out and choose Niri when logging in.")
    say("  Minden billentyű: Mod+F1, beállítások: Mod+I. A háttérképeidet a ~/Pictures/Wallpapers mappába tedd.",
        "  All shortcuts: Mod+F1, settings: Mod+I. Put your wallpapers in ~/Pictures/Wallpapers.")
    say("  Saját billentyűk, induló programok, ablakszabályok: ~/.config/niri/user.kdl. Ezt a frissítés soha nem írja át.",
        "  Shortcuts, startup programs and window rules of your own: ~/.config/niri/user.kdl. Updates never touch it.")
    others = [p for p in ("waybar", "mako", "dunst", "swaync", "fnott", "hyprpaper", "swww-daemon", "swayidle", "hypridle", "polkit-gnome-au", "gammastep", "wlsunset") if out("pgrep", "-x", p)]
    if others:
        say("  Ezek most futnak, és ütközhetnek a shellel, ha maguktól indulnak: " + ", ".join(others), "  These are running and may clash with the shell if they start by themselves: " + ", ".join(others))
    if bins not in os.environ.get("PATH", "").split(":"):
        say(f"  A milkyway parancshoz a {short(bins)} legyen a PATH-ban.", f"  For the milkyway command {short(bins)} has to be on your PATH.")


def merge(mine, base, new):
    """Three-way: their changes and ours; None where both changed the same lines"""
    with tempfile.TemporaryDirectory() as d:
        names = [os.path.join(d, n) for n in ("mine", "base", "new")]
        for n, text in zip(names, (mine, base, new)):
            write(n, text)
        res = subprocess.run(["git", "merge-file", "-p", *names], capture_output=True, text=True, check=False)
    return res.stdout if res.returncode == 0 else None


def update():
    if "--no-pull" not in sys.argv and os.path.isdir(os.path.join(ROOT, ".git")):
        if out("git", "-C", ROOT, "status", "--porcelain"):
            stop("A shell mappájában saját módosításaid vannak; előbb mentsd el őket (git commit vagy git stash).", "You changed files of the shell itself; commit or stash that first.")
        if subprocess.run(["git", "-C", ROOT, "pull", "--ff-only"], check=False).returncode:
            stop("Nem sikerült letölteni az új változatot. Nem nyúltam semmihez.", "The new version could not be fetched. Nothing was changed.")
        os.execv(sys.executable, [sys.executable, os.path.join(ROOT, "scripts/setup.py"), "update", "--no-pull"])
    source = os.path.join(ROOT, "niri")
    if not os.path.isdir(BASE):
        # Set up by hand: from here on we know what the files looked like
        os.makedirs(SETUP, exist_ok=True)
        shutil.copytree(source, BASE)
        say("A Niri beállításait most nem egyeztettem, mert kézi telepítésnél nem tudom, melyik változatból indultál. A következő frissítéstől igen.",
            "The Niri configuration wasn't merged this time: with a manual setup there is no telling which version you started from. From the next update on it will be.")
        check()
        return
    wrong = valid(NIRI)
    if wrong:
        stop("Hiba van a jelenlegi Niri-beállításaidban; javítsd ki, aztán frissíts újra. Nem írtam felül semmit.\n" + wrong,
             "There is a mistake in your present Niri configuration; correct it, then update again. Nothing was overwritten.\n" + wrong)
    change, clash = {}, []
    for path in sorted(glob.glob(source + "/**", recursive=True)):
        if not os.path.isfile(path):
            continue
        rel = os.path.relpath(path, source)
        if rel == "user.kdl":
            continue             # never ours to touch
        new, base, mine = kdl.read(path), kdl.read(os.path.join(BASE, rel)), kdl.read(os.path.join(NIRI, rel))
        known, present = os.path.exists(os.path.join(BASE, rel)), os.path.exists(os.path.join(NIRI, rel))
        if new == base or new == mine or (known and not present):
            continue
        text = new if not present or mine == base else (merge(mine, base, new) if known else None)
        if text is None:
            clash.append(rel)
        elif text != mine:
            change[rel] = text
    if change:
        with tempfile.TemporaryDirectory() as d:
            trial = os.path.join(d, "niri")
            shutil.copytree(NIRI, trial)
            for rel, text in change.items():
                os.makedirs(os.path.dirname(os.path.join(trial, rel)), exist_ok=True)
                write(os.path.join(trial, rel), text)
            problem = valid(trial)
        if problem:
            stop("Az egyeztetett Niri-beállítás hibás lenne, ezért nem írtam felül semmit:\n" + problem, "The merged Niri configuration would be invalid, so nothing was overwritten:\n" + problem)
        kept = os.path.join(SETUP, "before-update-" + time.strftime("%Y%m%d-%H%M%S"))
        for rel, text in change.items():
            target = os.path.join(NIRI, rel)
            os.makedirs(os.path.dirname(target), exist_ok=True)
            if os.path.exists(target):
                os.makedirs(os.path.dirname(os.path.join(kept, rel)), exist_ok=True)
                shutil.copy2(target, os.path.join(kept, rel))
            write(target + ".milkyway-tmp", text)
            if os.path.exists(os.path.join(source, rel)):
                shutil.copymode(os.path.join(source, rel), target + ".milkyway-tmp")
            os.replace(target + ".milkyway-tmp", target)
        say("Frissült a Niri beállításaiból: " + ", ".join(change) + f"\n  az előző változatuk: {short(kept)}", "Updated in the Niri configuration: " + ", ".join(change) + f"\n  what they were before: {short(kept)}")
    if give_user_file(NIRI):
        say("Új fájl a saját beállításaidnak: ~/.config/niri/user.kdl (a leírás benne van; ezt a frissítés soha nem írja át)",
            "A new file for changes of your own: ~/.config/niri/user.kdl (it explains itself; updates never touch it)")
    for rel in clash:
        shutil.copy2(os.path.join(source, rel), os.path.join(NIRI, rel + ".new"))
        say(f"Ezt te is módosítottad ugyanott, ezért a tiéd maradt: {rel}; az új változat mellette van: {rel}.new",
            f"You changed the same lines here, so yours stayed: {rel}; the new version is next to it: {rel}.new")
    shutil.rmtree(BASE)
    shutil.copytree(source, BASE)
    check()
    say("\nKész. Az új változat a „milkyway restart” után vagy a következő belépéskor indul.", "\nDone. The new version starts after \"milkyway restart\" or at the next login.")


def remove():
    j = read_journal()
    if j is None:
        stop("Nincs nyoma telepítésnek, így nem tudom, mi volt előtte. Nem nyúltam semmihez.", "There is no record of an installation, so what was there before is unknown. Nothing was changed.")
    say("Ezek kerülnek vissza, vagy tűnnek el, ha előtte nem voltak:", "These are put back, or go away if they weren't there before:")
    for e in j["files"]:
        print("  ~/" + e["path"])
    if not ask("Mehet?", "Go ahead?"):
        stop("Rendben, nem nyúltam semmihez.", "All right, nothing was changed.")
    aside = os.path.join(HOME, ".local/state/milkyway-shell", "removed-" + time.strftime("%Y%m%d-%H%M%S"))
    for e in reversed(list(j["files"])):
        path, original = os.path.join(HOME, e["path"]), os.path.join(ORIGINALS, e["path"])
        # Interrupted before it was put away? Then what is there is still the original
        if not (e["had"] and not os.path.lexists(original)):
            if os.path.lexists(path):
                os.makedirs(os.path.dirname(os.path.join(aside, e["path"])), exist_ok=True)
                shutil.move(path, os.path.join(aside, e["path"]))
            if e["had"]:
                shutil.move(original, path)
        j["files"].remove(e)
        write_journal(j)
    for path in reversed(j["folders"]):
        try:
            os.rmdir(os.path.join(HOME, path))
        except OSError:
            pass                 # something else lives there by now
    sweep()
    for key, value in j.get("gsettings", {}).items():
        if value:
            subprocess.run(["gsettings", "set", INTERFACE, key, value], check=False)
    # Our icons and cursor are only named in the settings of the desktop
    for key, other in (("icon-theme", "Adwaita"), ("cursor-theme", "default")):
        if re.fullmatch(r"'milkyway(-cursor)?-[ab]'", out("gsettings", "get", INTERFACE, key).strip()):
            try:
                with open(os.path.join(HOME, ".local/state/milkyway-shell/look-before.json"), encoding="utf-8") as f:
                    other = json.load(f).get(key) or other
            except (OSError, ValueError):
                pass
            subprocess.run(["gsettings", "set", INTERFACE, key, other], check=False)
    shutil.rmtree(SETUP)
    say(f"\nKész. Amit a shell használt, ide került: {short(aside)}", f"\nDone. What the shell was using is now in {short(aside)}")
    say(f"  Megmaradt: a shell mappája ({short(ROOT)}), a beállításai (~/.config/milkyway-shell) és a gyorsítótárai (~/.cache/milkyway*). Ezeket kézzel törölheted.",
        f"  Still there: the folder of the shell ({short(ROOT)}), its settings (~/.config/milkyway-shell) and caches (~/.cache/milkyway*). Delete them by hand if you like.")


if __name__ == "__main__":
    if os.geteuid() == 0:
        stop("Ne rendszergazdaként futtasd.", "Don't run this as root.")
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    known = {"install": {"--dry-run", "--yes", "--no-themes", "--anyway"}, "update": {"--no-pull"}, "remove": {"--yes"}, "check": set()}
    if command not in known or set(sys.argv[2:]) - known[command]:
        sys.exit(__doc__)
    try:
        code = {"install": install, "update": update, "remove": remove, "check": check}[command]()
    except (KeyboardInterrupt, EOFError):
        stop("\nMegszakítva.", "\nInterrupted.")
    sys.exit(1 if command == "check" and not code else 0)
