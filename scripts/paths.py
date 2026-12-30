"""Where things are. The shell's own folder is only read; the user's settings live in ~/.config/milkyway-shell."""
import json
import os
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "milkyway-shell")
# Niri's folder, and the part of it that belongs to the shell: all of it, or only milkyway/ in there if it was installed
# next to a configuration of the user's own (scripts/setup.py)
NIRI = os.path.join(os.path.dirname(CONFIG), "niri")
BESIDE = os.path.isdir(os.path.join(NIRI, "milkyway/modules"))
MODULES = os.path.join(NIRI, "milkyway/modules" if BESIDE else "modules")
PREFS, STYLE, LAST_WALLPAPER = (os.path.join(CONFIG, n) for n in ("prefs.json", "style.json", "last_wallpaper"))


def screen_size():
    """Pixels of the largest screen, the way it is turned; wallpapers are scaled to this"""
    try:
        res = subprocess.run(["niri", "msg", "--json", "outputs"], capture_output=True, text=True, timeout=3, check=True)
        sizes = []
        for o in json.loads(res.stdout).values():
            if o.get("current_mode") is None or not o.get("logical"):
                continue
            m = o["modes"][o["current_mode"]]
            turned = "90" in o["logical"]["transform"] or "270" in o["logical"]["transform"]
            sizes.append((m["height"], m["width"]) if turned else (m["width"], m["height"]))
        return max(sizes, key=lambda s: s[0] * s[1])
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, IndexError, TypeError):
        return 2560, 1080
