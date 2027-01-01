#!/usr/bin/env python3
"""Keyboard and mouse page of Settings, kept in Niri's input.kdl; Niri takes changes over as soon as the file is saved.
  get           the settings, the devices there are, and every keyboard layout, as JSON
  set <json>    changes some of them, {"numlock": true, "speed": 20}
"""
import gettext
import glob
import json
import os
import re
import sys

import kdl
import paths
from lang import english

sys.dont_write_bytecode = True
# Next to a configuration of the user's own the settings may be in there
CONF = paths.BESIDE and kdl.holder(os.path.join(paths.NIRI, "config.kdl"), "input") or os.path.join(paths.MODULES, "input.kdl")
RULES = "/usr/share/X11/xkb/rules/evdev.lst"
KB, XKB, MOUSE, PAD, INPUT = ["input", "keyboard"], ["input", "keyboard", "xkb"], ["input", "mouse"], ["input", "touchpad"], ["input"]

# name -> block, word in it, value when it isn't there
KEYS = {
    "numlock": (KB, "numlock", False), "delay": (KB, "repeat-delay", 600), "rate": (KB, "repeat-rate", 25),
    "speed": (MOUSE, "accel-speed", 0), "flat": (MOUSE, "accel-profile", False), "natural": (MOUSE, "natural-scroll", False),
    "left": (MOUSE, "left-handed", False), "scroll": (MOUSE, "scroll-factor", 100),
    "tap": (PAD, "tap", False), "padNatural": (PAD, "natural-scroll", False), "padTyping": (PAD, "dwt", False), "padSpeed": (PAD, "accel-speed", 0),
    "padScroll": (PAD, "scroll-factor", 100), "padOff": (PAD, "disabled-on-external-mouse", False),
    "follow": (INPUT, "focus-follows-mouse", False), "warp": (INPUT, "warp-mouse-to-focus", False),
}

PERCENT = {"speed", "padSpeed", "scroll", "padScroll"}          # Niri has them as fractions


def layouts():
    """Every layout and variant: {"v": "hu(qwerty)", "t": name}"""
    tr = gettext.translation("xkeyboard-config", languages=["hu"], fallback=True).gettext if not english() else (lambda s: s)
    out, part = [], ""
    try:
        with open(RULES, encoding="utf-8") as f:
            for line in f:
                if line.startswith("!"):
                    part = line[1:].strip()
                elif part == "layout" and (m := re.match(r"\s+(\S+)\s+(.+)", line)) and m[1] != "custom":
                    out.append({"v": m[1], "t": tr(m[2].strip())})
                elif part == "variant" and (m := re.match(r"\s+(\S+)\s+(\S+): (.+)", line)):
                    out.append({"v": f"{m[2]}({m[1]})", "t": tr(m[3].strip())})
    except OSError:
        pass
    return sorted(out, key=lambda x: x["t"].lower())


def has_touchpad():
    """udev knows it of every device; the name doesn't always tell ("bcm5974" in a MacBook)"""
    for path in glob.iglob("/run/udev/data/c13:*"):
        try:
            with open(path, encoding="utf-8", errors="replace") as f:
                if "\nE:ID_INPUT_TOUCHPAD=1\n" in f.read():
                    return True
        except OSError:
            pass
    return False


def state():
    text = kdl.read(CONF)
    out = {}
    for k, (path, word, default) in KEYS.items():
        v = kdl.get(text, path).get(word)
        if k == "flat":
            out[k] = v == "flat"
        elif isinstance(default, bool):
            out[k] = v is not None and v != "false"
        else:
            out[k] = default if v in (None, True) else round(float(v) * (100 if k in PERCENT else 1))
    x = kdl.get(text, XKB)
    names = [s.strip() for s in str(x.get("layout", "")).split(",") if s.strip()]
    variants = str(x.get("variant", "")).split(",") if x.get("variant") not in (None, True) else []
    out["layouts"] = [n + (f"({variants[i].strip()})" if i < len(variants) and variants[i].strip() else "") for i, n in enumerate(names)]
    out["options"] = [o for o in str(x.get("options", "")).split(",") if o]
    out["switch"] = next((o for o in out["options"] if o.startswith("grp:")), "")
    return out


def change(new):
    text = kdl.read(CONF)
    old = state()
    blocks = {}
    for k, v in new.items():
        if k in KEYS:
            path, word, default = KEYS[k]
            if k == "flat":
                line = f'{word} "flat"' if v else None
            elif isinstance(default, bool):
                line = word if v else None
            else:
                line = f"{word} {v / 100 if k in PERCENT else v:g}"
            # What is there already may have details of its own ("focus-follows-mouse max-scroll-amount=..."), so it is left alone
            if v != old[k]:
                blocks.setdefault(tuple(path), {})[word] = line
    if "layouts" in new or "switch" in new:
        ls = new.get("layouts", old["layouts"])
        if any(not re.fullmatch(r"[\w-]+(\([\w-]+\))?", s) for s in ls):
            raise ValueError("layout")
        parts = [re.fullmatch(r"([\w-]+)(?:\(([\w-]+)\))?", s).groups() for s in ls]
        variants = ",".join(p[1] or "" for p in parts)
        switch = new.get("switch", old["switch"]) if len(ls) > 1 else ""
        options = ",".join([o for o in old["options"] if not o.startswith("grp:")] + ([switch] if re.fullmatch(r"grp:\w+", switch) else []))
        blocks[tuple(XKB)] = {"layout": f'layout "{",".join(p[0] for p in parts)}"' if ls else None,
                              "variant": f'variant "{variants}"' if variants.strip(",") else None,
                              "options": f'options "{options}"' if options else None}
    before = text
    for path, want in blocks.items():
        text = kdl.put(text, list(path), want)
    if text != before:
        kdl.save(CONF, text)


if __name__ == "__main__":
    if sys.argv[1:2] == ["get"]:
        print(json.dumps(dict(state(), touchpad=has_touchpad(), all=layouts())))
    elif sys.argv[1:2] == ["set"]:
        try:
            change(json.loads(sys.argv[2]))
        except (RuntimeError, OSError, ValueError) as e:
            sys.exit(str(e))
    else:
        sys.exit(__doc__)
