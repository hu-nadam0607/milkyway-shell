#!/usr/bin/env python3
"""The shortcuts in Niri's configuration as JSON: [{id, name, rows: [{k: [keys], d: what it does}]}].
A bind may carry its own description, hotkey-overlay-title="..."; with hotkey-overlay-title=null it is left out.
"""
import json
import os
import re
import sys

import kdl
import paths
from lang import t

sys.dont_write_bytecode = True
CONF = os.path.join(paths.NIRI, "config.kdl")

SHELL = {
    "toggleLauncher": "Applications", "togglePower": "Power menu", "toggleSettings": "Settings", "toggleNotifs": "Notifications",
    "toggleQuick": "Quick switches", "toggleWallpapers": "Wallpapers", "toggleClipboard": "Clipboard history", "toggleShortcuts": "Shortcuts", "toggleEmoji": "Emoji",
    "lock": "Lock", "screenshotFull": "Screenshot", "screenshotRegion": "Screenshot of an area", "recordFull": "Screen recording", "recordRegion": "Recording of an area",
    "toggleGameMode": "Game mode", "toggleLiveWallpaper": "Live wallpaper", "toggleDnd": "Do not disturb",
    "toggleNightShift": "Night Shift", "brighter": "Brighter", "darker": "Darker", "randomWallpaper": "Random wallpaper", "openWelcome": "Welcome screen",
}
WINDOWS = {
    "focus-column-left": "Window to the left", "focus-column-right": "Window to the right", "focus-window-up": "Window above", "focus-window-down": "Window below",
    "move-column-left": "Move left", "move-column-right": "Move right", "move-window-up": "Move up", "move-window-down": "Move down",
    "switch-preset-column-width": "Change width", "maximize-column": "Maximise window", "fullscreen-window": "Full screen", "center-column": "Centre",
    "toggle-window-floating": "Floating or tiled", "switch-focus-between-floating-and-tiling": "To the floating ones and back",
    "toggle-window-rule-opacity": "Transparency off and on", "close-window": "Close", "consume-or-expel-window-left": "Into the column on the left",
    "consume-or-expel-window-right": "Into the column on the right", "set-column-width": "Set width", "set-window-height": "Set height",
}
WORKSPACES = {
    "focus-workspace-up": "Previous workspace", "focus-workspace-down": "Next workspace", "focus-workspace": "Jump to a workspace",
    "move-column-to-workspace-up": "Window to the previous", "move-column-to-workspace-down": "Window to the next", "move-column-to-workspace": "Take window along",
    "move-column-to-new-workspace-above": "Window to a new one above", "move-column-to-new-workspace-below": "Window to a new one below",
    "focus-workspace-previous": "Back to the last one", "toggle-overview": "Overview",
}
SYSTEM = {"quit": "Log out", "power-off-monitors": "Turn the screen off", "show-hotkey-overlay": "Niri's own list", "screenshot": "Screenshot of an area",
          "screenshot-screen": "Screenshot", "screenshot-window": "Screenshot of the window"}
OPEN = {"web": "Browser", "files": "File manager", "mail": "Mail", "text": "Text editor", "image": "Image viewer", "video": "Video player",
        "audio": "Music player", "pdf": "PDF reader"}
PROGRAMS = {"maximize.sh": ("windows", "Maximise window")}
MEDIA = {"XF86AudioRaiseVolume": "Louder", "XF86AudioLowerVolume": "Quieter", "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mute microphone",
         "XF86AudioPlay": "Play, pause", "XF86AudioNext": "Next track", "XF86AudioPrev": "Previous track", "XF86AudioStop": "Stop",
         "XF86MonBrightnessUp": "Brighter", "XF86MonBrightnessDown": "Darker"}
KEYS = {"Left": "←", "Right": "→", "Up": "↑", "Down": "↓", "Return": "Enter", "Escape": "Esc", "Print": "PrtSc", "Super": "Mod", "WheelScrollUp": "wheel ↑",
        "WheelScrollDown": "wheel ↓", "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol −", "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic",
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
                if action and action.word in ("press", "release") and action.a is not None:
                    action = next(kdl.nodes(text, action.a, action.b), None)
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
    names = {"shell": "Shell", "windows": t("Windows"), "workspaces": t("Workspaces"), "apps": t("Programs"), "media": t("Media")}
    out = []
    for g, rows in groups.items():
        done = []
        for r in rows:
            digits = [k for k in r["l"] if k.isdigit()]
            keys = [f"{digits[0]} – {digits[-1]}"] + [k for k in r["l"] if not k.isdigit()] if len(digits) > 2 else r["l"]
            shown = r["m"] + [x for k in keys for x in ("/", t(KEYS.get(k, k)))][1:]
            done.append({"k": shown, "d": r["d"]})
        if g == "windows" and done:          # Niri has these built in
            done += [{"k": ["Mod", "L"], "mouse": True, "d": t("Move")}, {"k": ["Mod", "R"], "mouse": True, "d": t("Resize")}]
        out.append({"id": g, "name": names[g], "rows": done})
    print(json.dumps(out))


if __name__ == "__main__":
    main()
