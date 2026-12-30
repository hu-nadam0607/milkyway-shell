#!/usr/bin/env python3
"""The shortcuts in Niri's configuration as JSON: [{id, name, rows: [{k: [keys], d: what it does}]}].
A bind may carry its own description, hotkey-overlay-title="..."; with hotkey-overlay-title=null it is left out.
"""
import json
import os
import re
import sys

import kdl
from lang import t

sys.dont_write_bytecode = True
CONF = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "niri/config.kdl")

SHELL = {
    "toggleLauncher": "Alkalmazások", "togglePower": "Kikapcsoló menü", "toggleSettings": "Beállítások", "toggleNotifs": "Értesítések",
    "toggleQuick": "Gyorskapcsolók", "toggleWallpapers": "Háttérképek", "toggleClipboard": "Vágólap-előzmények", "toggleShortcuts": "Gyorsbillentyűk",
    "lock": "Zárolás", "screenshotFull": "Képernyőkép", "screenshotRegion": "Képkivágás", "toggleGameMode": "Játékmód", "toggleLiveWallpaper": "Élő háttér", "toggleDnd": "Ne zavarjanak",
    "toggleNightShift": "Night Shift", "randomWallpaper": "Véletlen háttérkép", "openWelcome": "Üdvözlőképernyő",
}
WINDOWS = {
    "focus-column-left": "Ablak balra", "focus-column-right": "Ablak jobbra", "focus-window-up": "Ablak feljebb", "focus-window-down": "Ablak lejjebb",
    "move-column-left": "Mozgatás balra", "move-column-right": "Mozgatás jobbra", "move-window-up": "Mozgatás feljebb", "move-window-down": "Mozgatás lejjebb",
    "switch-preset-column-width": "Szélesség váltása", "maximize-column": "Ablak nagyítása", "fullscreen-window": "Teljes képernyő", "center-column": "Középre",
    "toggle-window-floating": "Lebegő vagy csempézett", "switch-focus-between-floating-and-tiling": "Váltás a lebegőkre és vissza",
    "toggle-window-rule-opacity": "Átlátszóság ki és be", "close-window": "Bezárás", "consume-or-expel-window-left": "Oszlopba balra",
    "consume-or-expel-window-right": "Oszlopba jobbra", "set-column-width": "Szélesség állítása", "set-window-height": "Magasság állítása",
}
WORKSPACES = {
    "focus-workspace-up": "Előző munkaterület", "focus-workspace-down": "Következő munkaterület", "focus-workspace": "Ugrás munkaterületre",
    "move-column-to-workspace-up": "Ablak az előzőre", "move-column-to-workspace-down": "Ablak a következőre", "move-column-to-workspace": "Ablak átvitele",
    "focus-workspace-previous": "Vissza az előbbire", "toggle-overview": "Áttekintés",
}
SYSTEM = {"quit": "Kijelentkezés", "power-off-monitors": "Kijelző kikapcsolása", "show-hotkey-overlay": "A Niri billentyűi", "screenshot": "Képkivágás",
          "screenshot-screen": "Képernyőkép", "screenshot-window": "Kép az ablakról"}
OPEN = {"web": "Böngésző", "files": "Fájlkezelő", "mail": "Levelező", "text": "Szövegszerkesztő", "image": "Képnézegető", "video": "Videólejátszó",
        "audio": "Zenelejátszó", "pdf": "PDF-olvasó"}
PROGRAMS = {"maximize.sh": ("windows", "Ablak nagyítása")}
MEDIA = {"XF86AudioRaiseVolume": "Hangosabb", "XF86AudioLowerVolume": "Halkabb", "XF86AudioMute": "Némítás", "XF86AudioMicMute": "Mikrofon némítása",
         "XF86AudioPlay": "Lejátszás, szünet", "XF86AudioNext": "Következő szám", "XF86AudioPrev": "Előző szám", "XF86AudioStop": "Leállítás",
         "XF86MonBrightnessUp": "Világosabb", "XF86MonBrightnessDown": "Sötétebb"}
KEYS = {"Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "Return": "Enter", "Escape": "Esc", "Print": "PrtSc", "Super": "Mod", "WheelScrollUp": "görgő ↑",
        "WheelScrollDown": "görgő ↓", "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic",
        "XF86AudioPlay": "Play", "XF86AudioNext": "Next", "XF86AudioPrev": "Prev", "XF86AudioStop": "Stop", "XF86MonBrightnessUp": "☀ +", "XF86MonBrightnessDown": "☀ −"}


def binds(path, seen, out):
    """Follows the includes; the same keys later on replace what was there"""
    path = os.path.realpath(path)
    if path in seen:
        return
    seen.add(path)
    text = kdl.read(path)
    for n in kdl.nodes(text):
        if name := kdl.included(text, n):
            binds(os.path.join(os.path.dirname(path), name), seen, out)
        elif n.word == "binds" and n.a is not None:
            for b in kdl.nodes(text, n.a, n.b):
                if b.a is None or b.word.startswith(("/-", "//")):
                    continue
                action = next(kdl.nodes(text, b.a, b.b), None)
                if action:
                    # "Super+Shift+W" and "Shift+Mod+W" are the same keys to Niri
                    *mods, last = b.word.lower().split("+")
                    same = tuple(sorted("mod" if m in ("super", "win") else m for m in mods)), last
                    out.pop(same, None)
                    out[same] = (b.word, text[b.start:b.a - 1], action.word, re.findall(r'"((?:[^"\\]|\\.)*)"|(\S+)', text[action.start + len(action.word):action.end]))


def describe(key, head, action, args):
    """group, text"""
    args = [a or b for a, b in args]
    last = key.split("+")[-1]
    name = os.path.basename(args[0]) if args else ""
    if last in MEDIA:
        found = "media", t(MEDIA[last])
    elif action.startswith("spawn"):
        if action == "spawn-sh":
            args = args[0].split() if args else []
            name = os.path.basename(args[0]) if args else ""
        if name == "milkyway" and args[1:2] == ["open"]:
            found = "apps", t(OPEN.get(args[-1], args[-1]))
        elif name == "milkyway" and len(args) > 1:
            found = "shell", t(SHELL.get(args[1], args[1]))
        elif name in PROGRAMS:
            found = PROGRAMS[name][0], t(PROGRAMS[name][1])
        else:
            found = "apps", name[:1].upper() + name[1:]
    elif action in SYSTEM:
        found = "shell", t(SYSTEM[action])
    elif action in WORKSPACES or "workspace" in action:
        found = "workspaces", t(WORKSPACES.get(action, action))
    else:
        found = "windows", t(WINDOWS.get(action, action))
    own = re.search(r'hotkey-overlay-title=(null|#null|"((?:[^"\\]|\\.)*)")', head)
    if own:
        return (found[0], own.group(2)) if own.group(2) is not None else None
    return found


def main():
    found = {}
    binds(CONF, set(), found)
    groups = {"shell": [], "windows": [], "workspaces": [], "apps": [], "media": []}
    for key, head, action, args in found.values():
        what = describe(key, head, action, args)
        if not what:
            continue
        *mods, last = ["Mod" if m in ("Super", "Win") else m for m in key.split("+")]
        rows = groups[what[0]]
        same = next((r for r in rows if r["d"] == what[1] and r["m"] == mods), None)
        if same:
            same["l"].append(last)
        else:
            rows.append({"d": what[1], "m": mods, "l": [last]})
    names = {"shell": "Shell", "windows": t("Ablakok"), "workspaces": t("Munkaterületek"), "apps": t("Programok"), "media": t("Média")}
    out = []
    for g, rows in groups.items():
        done = []
        for r in rows:
            digits = [k for k in r["l"] if k.isdigit()]
            keys = [f"{digits[0]} – {digits[-1]}"] + [k for k in r["l"] if not k.isdigit()] if len(digits) > 2 else r["l"]
            shown = r["m"] + [x for k in keys for x in ("/", t(KEYS.get(k, k)))][1:]
            done.append({"k": shown, "d": r["d"]})
        if g == "windows" and done:          # Niri has these built in
            done += [{"k": ["Mod", "L"], "mouse": True, "d": t("Mozgatás")}, {"k": ["Mod", "R"], "mouse": True, "d": t("Méretezés")}]
        out.append({"id": g, "name": names[g], "rows": done})
    print(json.dumps(out))


if __name__ == "__main__":
    main()
