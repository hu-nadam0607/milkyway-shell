#!/usr/bin/env python3
"""Hands the shell's colours to other programs: Ghostty, Neovim, Yazi, and whatever is made with GTK or Qt.

    app_themes.py light|dark '#accent' '#accent2' [icons] [cursor]

Neovim watches the palette file by itself; a running Ghostty and Yazi are told to read their themes again.
The prompt (themes/starship.toml) uses the colours of the terminal, so it needs nothing.
With "icons" and "cursor" the shell's own icon theme and mouse cursor are drawn in these colours too.
Nothing is written, and nobody is disturbed, when the colours are what they were.
"""
import colorsys
import fcntl
import json
import os
import plistlib
import re
import signal
import subprocess
import sys

import paths
from backend import toolkits

HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".local/state/milkyway-shell/palette.json")
YAZI = os.environ.get("YAZI_CONFIG_HOME") or os.path.join(HOME, ".config/yazi")
TEMPLATE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "themes/yazi/flavor.toml")

DARK = {
    "bg": "#0A0D15", "panel": "#10141F", "raised": "#1A2131", "line": "#2A3448",
    "fg": "#E0E6ED", "soft": "#B4BFCC", "muted": "#8793A3", "faint": "#4C586A",
}
LIGHT = {
    "bg": "#F4F7FB", "panel": "#E9EEF6", "raised": "#DCE4F0", "line": "#BECADC",
    "fg": "#17243F", "soft": "#33425F", "muted": "#5A6881", "faint": "#94A1B7",
}
# The shell's own signal colours and their neighbours; made readable for either background below
HUES = {
    "red": "#FF6B7A", "orange": "#FFB27A", "yellow": "#FFD166", "green": "#7BE0A0",
    "cyan": "#6FD6E0", "blue": "#7FC8FF", "purple": "#C9A0FF",
}


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def hexa(c):
    return "#" + "".join(f"{round(max(0, min(1, v)) * 255):02X}" for v in c)


def luminance(h):
    r, g, b = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in rgb(h)]
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    a, b = sorted((luminance(a), luminance(b)))
    return (b + 0.05) / (a + 0.05)


def mix(a, b, k):
    return hexa([x + (y - x) * k for x, y in zip(rgb(a), rgb(b))])


def readable(h, on, light, want=4.6):
    """Same hue, moved just until it can be read on this background"""
    hue, lum, sat = colorsys.rgb_to_hls(*rgb(h))
    while contrast(h, on) < want and 0 < lum < 1:
        lum = max(0, min(1, lum + (-0.01 if light else 0.01)))
        h = hexa(colorsys.hls_to_rgb(hue, lum, sat))
    return h


def palette(light, accent, accent2):
    p = dict(LIGHT if light else DARK)
    # Text also stands on the slightly raised surfaces, so that is what it has to be readable on
    for k, v in {**HUES, "accent": accent, "accent2": accent2}.items():
        p[k] = readable(v, p["panel"], light)
    p["ink"] = max((p["bg"], p["fg"]), key=lambda c: contrast(c, p["accent"]))      # text on the accent
    for k in ("red", "yellow", "green", "blue", "accent", "accent2"):
        p[k + "_bg"] = mix(p["bg"], p[k], 0.16 if light else 0.18)
    p["selection"] = mix(p["bg"], p["accent"], 0.26 if light else 0.32)
    return {"light": light, **p}


def write(path, data):
    """Writes only what differs, and in one step, so a reader never sees half a file"""
    try:
        with open(path, "rb") as f:
            if f.read() == data:
                return False
    except OSError:
        pass
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".tmp", "wb") as f:
        f.write(data)
    os.replace(path + ".tmp", path)
    return True


def syntax(p):
    """Colours of Yazi's code preview"""
    rules = {
        "comment": "muted", "string": "green", "constant.numeric, constant.language, constant": "orange",
        "constant.character.escape": "cyan", "keyword, storage, storage.type": "accent", "keyword.operator": "soft",
        "entity.name.function, support.function, variable.function": "blue",
        "entity.name.type, entity.name.class, support.type, support.class": "yellow",
        "entity.name.tag": "accent", "entity.other.attribute-name, variable.parameter": "cyan",
        "variable.language": "purple", "punctuation": "soft", "invalid": "red",
        "markup.heading, entity.name.section": "accent", "markup.raw": "green", "markup.underline.link": "cyan",
        "markup.inserted": "green", "markup.deleted": "red", "markup.changed": "yellow",
    }
    base = {"background": p["bg"], "foreground": p["fg"], "caret": p["accent"], "lineHighlight": p["raised"], "selection": p["selection"]}
    return plistlib.dumps({"name": "milkyway", "settings": [{"settings": base}] + [{"scope": s, "settings": {"foreground": p[c]}} for s, c in rules.items()]})


def running(name):
    """The user's own processes of this name"""
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            with open(f"/proc/{pid}/comm") as f:
                if f.read().strip() == name and os.stat(f"/proc/{pid}").st_uid == os.getuid():
                    yield int(pid)
        except OSError:
            pass


def ghostty(p):
    """Rewrites the theme, if a config of Ghostty has it switched on"""
    base = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config"), "ghostty")
    texts = []
    for name in ("config", "config.ghostty"):
        try:
            with open(os.path.join(base, name), encoding="utf-8") as f:
                texts.append(f.read())
        except OSError:
            pass
    if not re.search(r"^theme\s*=\s*milkyway\s*$", "\n".join(texts), re.M):
        return
    # By day "black" and the "whites" have to be dark enough too: programs write with them
    black, white, bright = (p["fg"], p["muted"], p["soft"]) if p["light"] else (p["raised"], p["soft"], p["fg"])
    colours = [black, p["red"], p["green"], p["yellow"], p["accent"], p["purple"], p["cyan"], white,
               p["muted"], p["red"], p["green"], p["yellow"], p["blue"], p["purple"], p["cyan"], bright]
    lines = ["# Written by milkyway-shell (scripts/app_themes.py)"]
    lines += [f"palette = {i}={c}" for i, c in enumerate(colours)]
    lines += [f"palette = 17={p['raised']}",         # the capsules of the prompt
              f"background = {p['bg']}", f"foreground = {p['fg']}",
              f"cursor-color = {p['accent']}", f"cursor-text = {p['ink']}",
              f"selection-background = {p['selection']}", f"selection-foreground = {p['fg']}"]
    if not write(os.path.join(base, "themes/milkyway"), ("\n".join(lines) + "\n").encode()):
        return
    for pid in running("ghostty"):
        try:
            with open(f"/proc/{pid}/status") as f:
                caught = int(re.search(r"SigCgt:\s*(\w+)", f.read())[1], 16)
            if caught >> (signal.SIGUSR2 - 1) & 1:      # one that doesn't know this signal would quit
                os.kill(pid, signal.SIGUSR2)
        except OSError:
            pass


def yazi(p):
    """Refreshes the flavor, if theme.toml has it switched on.

    Yazi keeps the colours of its code preview for as long as their file has the same path,
    so there are two copies, and theme.toml points at the one that was not in use.
    """
    theme = os.path.join(YAZI, "theme.toml")
    try:
        with open(theme, encoding="utf-8") as f:
            text = f.read()
    except OSError:
        return
    now = re.search(r'"milkyway-([ab])"', text)
    if not now:
        return
    with open(TEMPLATE, encoding="utf-8") as f:
        flavor = re.sub(r'"\$(\w+)"', lambda m: f'"{p[m[1]]}"', f.read()).encode()

    def folder(side):
        return os.path.join(YAZI, f"flavors/milkyway-{side}.yazi")
    try:
        with open(os.path.join(folder(now[1]), "flavor.toml"), "rb") as f:
            if f.read() == flavor and os.path.exists(os.path.join(folder(now[1]), "tmtheme.xml")):
                return
    except OSError:
        pass
    other = "b" if now[1] == "a" else "a"
    write(os.path.join(folder(other), "tmtheme.xml"), syntax(p))
    write(os.path.join(folder(other), "flavor.toml"), flavor)
    write(os.path.realpath(theme), re.sub(r'"milkyway-[ab]"', f'"milkyway-{other}"', text).encode())
    if any(running("yazi")):
        subprocess.run(["ya", "emit-to", "0", "app:theme"], check=False, timeout=5)


def backdrop(p):
    """What lies behind the workspaces in Niri's overview. Next to a configuration of the user's own that is theirs to choose."""
    if not paths.BESIDE and os.path.isdir(paths.MODULES):
        write(os.path.join(paths.MODULES, "backdrop.kdl"),
              ('// Written by milkyway-shell, follows the light or dark theme\noverview {\n    backdrop-color "%s"\n}\n' % ("#D3DCEA" if p["light"] else "#0B1020")).encode())


def both_palettes(accent, accent2):
    return {n: palette(n == "light", accent, accent2) for n in ("light", "dark")}


def gtk4_shades():
    """For the installer: the accents don't matter, there are none in that file"""
    return toolkits.gtk4_shades(both_palettes("#C07BFF", "#7BA8FF"))


def main():
    # One at a time, so that the last change is also the last to be written
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    lock = open(STATE + ".lock", "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    p = palette(sys.argv[1] == "light", sys.argv[2].upper(), sys.argv[3].upper())
    changed = write(STATE, json.dumps(p, indent=1).encode())
    ghostty(p)
    yazi(p)
    backdrop(p)
    toolkits.apply(p, both_palettes(sys.argv[2].upper(), sys.argv[3].upper()), write, changed, sys.argv[4:])


if __name__ == "__main__":
    main()
