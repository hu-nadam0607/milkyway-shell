#!/usr/bin/env python3
"""For the login screen, which runs as a user of its own and can't look into anybody's home folder.
  sync       puts the wallpaper in use, the colours, the portrait and the look of the shell where it can read them
  state      how things stand, for Settings, as JSON
  niri       the settings of the Niri it runs in: the screens and the keyboard of the user, and nothing else
  sessions   the desktops to choose from, as JSON: [{id, name, command, env}]
The folder is $MILKYWAY_GREETER, or /var/lib/milkyway-greeter. Without it there is no login screen of ours, and nothing to do.
"""
import glob
import json
import os
import pwd
import re
import shlex
import shutil
import subprocess
import sys

import kdl
import paths

sys.dont_write_bytecode = True
SHARED = os.environ.get("MILKYWAY_GREETER") or "/var/lib/milkyway-greeter"
# Only what changes the look; the rest of the settings is nobody else's business
LOOK = ["lang", "scheme", "wpLight", "mainScreen", "fontStep", "shadow", "tempo", "bounce", "capFill", "capSunk", "hour12", "dateOrder", "dateNames", "dateDay"]


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def put(name, data):
    """In one go, so that the login screen never finds half a file; None takes it away"""
    path = os.path.join(SHARED, name)
    if data is None:
        if os.path.lexists(path):
            os.unlink(path)
        return
    with open(path + ".new", "wb") as f:
        f.write(data)
    os.chmod(path + ".new", 0o644)
    os.replace(path + ".new", path)


def same(source, name):
    try:
        a, b = os.stat(source), os.stat(os.path.join(SHARED, name))
    except OSError:
        return False
    return a.st_size == b.st_size and a.st_mtime_ns == b.st_mtime_ns


def copy(source, name):
    if same(source, name):
        return
    new = os.path.join(SHARED, name + ".new")
    shutil.copyfile(source, new)
    shutil.copystat(source, new)
    os.chmod(new, 0o644)
    os.replace(new, os.path.join(SHARED, name))


def layouts():
    """Codes of the keyboard layouts, as Niri was told: ["hu", "us"]"""
    for path in glob.glob(os.path.join(paths.NIRI, "**/*.kdl"), recursive=True):
        if m := re.search(r'(?m)^\s*layout\s+"([^"]*)"', kdl.read(path)):
            return [c.strip() for c in m[1].split(",") if c.strip()]
    return []


def sync():
    if not os.path.isdir(SHARED):
        return
    folder = os.path.join(SHARED, "config/milkyway-shell")
    os.makedirs(folder, exist_ok=True)
    for f in (folder, os.path.dirname(folder)):
        os.chmod(f, 0o755)
    me = pwd.getpwuid(os.getuid())
    style, prefs = load(paths.STYLE), load(paths.PREFS)
    try:
        wall = kdl.read(os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), "milkyway-wall")).strip()       # already in the size of the screen
    except OSError:
        wall = ""
    for path in (wall, style.get("wallpaper"), kdl.read(paths.LAST_WALLPAPER).strip()):
        if path and os.path.isfile(path):
            copy(path, "wall")
            break
    faces = [p for p in (os.path.join(me.pw_dir, ".face"), "/var/lib/AccountsService/icons/" + me.pw_name) if os.path.isfile(p)]
    if faces:
        copy(faces[0], "face")
    else:
        put("face", None)
    style["wallpaper"] = os.path.join(SHARED, "wall")
    put("config/milkyway-shell/style.json", json.dumps(style).encode())
    put("config/milkyway-shell/prefs.json", json.dumps({k: prefs[k] for k in LOOK if k in prefs}).encode())
    put("greeter.json", json.dumps({"user": me.pw_name, "layouts": layouts()}).encode())


def state():
    """next: what the computer starts with; back: what comes back when ours is switched off; why: what stands in the way"""
    def name(unit):
        unit = unit.removesuffix(".service")
        return {"gdm": "GDM", "sddm": "SDDM", "lightdm": "LightDM", "lxdm": "LXDM", "plasmalogin": "Plasma Login"}.get(unit, unit)

    def manager():
        try:
            return os.path.basename(os.readlink("/etc/systemd/system/display-manager.service"))
        except OSError:
            return ""
    on = manager() == "greetd.service" and os.path.exists("/etc/systemd/system/greetd.service.d/milkyway.conf")
    script = os.path.join(paths.ROOT, "scripts/greeter-setup.sh")
    ready = subprocess.run([script, "ready", *sys.argv[2:3]], capture_output=True, text=True, check=False)
    sys.path.insert(0, os.path.join(paths.ROOT, "scripts"))
    import setup
    print(json.dumps({"on": on, "greetd": os.path.exists("/usr/bin/greetd"), "next": name(manager()), "old": on and setup.greeter_is_old(),
                      "back": name(kdl.read("/etc/greetd/milkyway/before").strip()) if on else "", "why": ready.stderr.strip() if ready.returncode else ""}))


def niri():
    """Of a setting that stands in several files the last one counts, as in Niri itself"""
    screens, keyboard = {}, ""

    def look(path, seen):
        nonlocal keyboard
        path = os.path.realpath(path)
        if path in seen:
            return
        seen.add(path)
        text = kdl.read(path)
        for n in kdl.nodes(text):
            if name := kdl.included(text, n):
                look(os.path.join(os.path.dirname(path), name), seen)
            elif n.word == "output" and n.arg:
                screens[n.arg] = text[n.start:n.end]
            elif n.word == "input" and n.a is not None:
                keyboard = next((text[k.start:k.end] for k in kdl.nodes(text, n.a, n.b) if k.word == "keyboard"), keyboard)

    look(os.path.join(paths.NIRI, "config.kdl"), set())
    run = "quickshell -p /usr/local/share/milkyway-greeter/greeter.qml; niri msg action quit --skip-confirmation"
    print("// Made by milkyway greeter on; the screens and the keyboard are those of the user", *screens.values(),
          "input {\n" + keyboard + "\n}", "hotkey-overlay {\n    skip-at-startup\n}", "gestures {\n    hot-corners {\n        off\n    }\n}",
          'layout {\n    background-color "#05070D"\n}', "animations {\n    off\n}", "spawn-sh-at-startup " + json.dumps(run), sep="\n")


def sessions():
    found = []
    for path in sorted(glob.glob("/usr/local/share/wayland-sessions/*.desktop") + glob.glob("/usr/share/wayland-sessions/*.desktop")):
        entry = dict(re.findall(r"(?m)^([A-Za-z]+)=(.*)$", kdl.read(path).split("\n[Desktop Action")[0]))
        try:
            command = [w for w in shlex.split(entry.get("Exec", "")) if not re.fullmatch("%[a-zA-Z]", w)]
        except ValueError:
            continue
        if not command or not shutil.which(entry.get("TryExec") or command[0]) or "true" in (entry.get("Hidden"), entry.get("NoDisplay")):
            continue
        name = os.path.basename(path)[:-len(".desktop")]
        if any(s["id"] == name for s in found):
            continue
        desktop = ":".join(d for d in entry.get("DesktopNames", "").split(";") if d)
        found.append({"id": name, "name": entry.get("Name") or name, "command": command,
                      "env": ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=" + name] + (["XDG_CURRENT_DESKTOP=" + desktop] if desktop else [])})
    # Ours first, then by name
    print(json.dumps(sorted(found, key=lambda s: (s["id"] != "niri", s["name"].lower()))))


if __name__ == "__main__":
    {"sync": sync, "state": state, "niri": niri, "sessions": sessions}[sys.argv[1]]()
