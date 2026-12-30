#!/usr/bin/env python3
"""Screens for the Monitor page of Settings.
  get           the connected screens as JSON
  try <json>    applies changes, {"DP-1": {"mode": "1920x1080@60.000", "scale": 1.25, "transform": "90", "vrr": true, "x": 0, "y": 0, "on": true}},
                prints "applied", then waits for a line: "keep" writes them into Niri's outputs.kdl. Anything else takes them back:
                another answer, 16 seconds of silence, or the shell going away.
"""
import json
import os
import re
import select
import signal
import subprocess
import sys
import time

import kdl
import paths

sys.dont_write_bytecode = True

CONF = os.path.join(paths.MODULES, "outputs.kdl")
WAIT = 16


def niri(*args):
    res = subprocess.run(["niri", "msg", *args], capture_output=True, text=True, timeout=5, check=False)
    if res.returncode:
        raise RuntimeError(res.stderr.strip() or "niri msg " + " ".join(args))
    return res.stdout


def screens():
    out = []
    for o in json.loads(niri("--json", "outputs")).values():
        log, modes = o.get("logical"), o["modes"]
        cur = o.get("current_mode")
        if cur is None:
            cur = next((i for i, m in enumerate(modes) if m["is_preferred"]), 0)
        title = " ".join(x for x in (o.get("make"), o.get("model")) if x and x != "Unknown")
        out.append({"name": o["name"], "title": title, "ids": [o["name"], f"{o.get('make')} {o.get('model')} {o.get('serial') or 'Unknown'}"],
                    "modes": [{"w": m["width"], "h": m["height"], "r": m["refresh_rate"], "best": m["is_preferred"]} for m in modes],
                    "mode": cur, "on": log is not None, "vrrOk": o["vrr_supported"], "vrr": o["vrr_enabled"],
                    "x": log["x"] if log else 0, "y": log["y"] if log else 0, "scale": log["scale"] if log else 1,
                    "transform": re.sub(r"(?<=d)(?=\d)", "-", log["transform"].lower()) if log else "normal"})
    return sorted(out, key=lambda o: (o["x"], o["y"], o["name"]))


def mode_text(m):
    return f"{m['w']}x{m['h']}@{m['r'] / 1000:.3f}"


def apply(name, ch):
    # A screen has to be on before anything else can be told about it
    if ch.get("on") is True:
        niri("output", name, "on")
    if "mode" in ch:
        niri("output", name, "mode", ch["mode"])
    if "scale" in ch:
        niri("output", name, "scale", f"{ch['scale']:g}")
    if "transform" in ch:
        niri("output", name, "transform", ch["transform"])
    if "vrr" in ch:
        niri("output", name, "vrr", "on" if ch["vrr"] else "off")
    if "x" in ch:
        niri("output", name, "position", "set", "--", str(ch["x"]), str(ch["y"]))
    if ch.get("on") is False:
        niri("output", name, "off")


def before(o, ch):
    """What to say to Niri to get back to how it was"""
    if not o["on"]:
        return {"on": False}
    old = {"mode": mode_text(o["modes"][o["mode"]]), "scale": o["scale"], "transform": o["transform"], "vrr": o["vrr"], "x": o["x"], "y": o["y"], "on": True}
    return {k: v for k, v in old.items() if k in ch or (k == "y" and "x" in ch) or k == "on"}


def wanted(ch):
    """Keyword -> its new line; None takes it out (only what was changed is touched)"""
    out = {}
    if "mode" in ch:
        out["mode"] = f'mode "{ch["mode"]}"'
    if "scale" in ch:
        out["scale"] = f"scale {ch['scale']:g}"
    if "transform" in ch:
        out["transform"] = f'transform "{ch["transform"]}"' if ch["transform"] != "normal" else None
    if "x" in ch:
        out["position"] = f"position x={ch['x']} y={ch['y']}"
    if "vrr" in ch:
        out["variable-refresh-rate"] = "variable-refresh-rate" if ch["vrr"] else None
    if "on" in ch:
        out["off"] = None if ch["on"] else "off"
    return out


def rewrite(text, name, ids, ch):
    ids = [i.lower() for i in ids]
    return kdl.put(text, [(f'output "{name}"', lambda arg: arg is not None and arg.lower() in ids)], wanted(ch))


def save(changes, ids):
    for name, ch in changes.items():
        # Next to a configuration of the user's own the screen may be described in there; a second description would not count
        known = [i.lower() for i in ids[name]]
        path = paths.BESIDE and kdl.holder(os.path.join(paths.NIRI, "config.kdl"), "output", lambda arg: arg is not None and arg.lower() in known) or CONF
        text = kdl.read(path)
        new = rewrite(text, name, ids[name], ch)
        if new != text:
            kdl.save(path, new)


def try_out(changes):
    now = {o["name"]: o for o in screens()}
    changes = {n: c for n, c in changes.items() if n in now}
    old = {n: before(now[n], c) for n, c in changes.items()}

    def back():
        # Turning things on comes first, so that there is a screen at every moment
        for n, c in sorted(old.items(), key=lambda x: not x[1]["on"]):
            try:
                apply(n, c)
            except (RuntimeError, subprocess.SubprocessError, OSError) as e:
                print("error", str(e).replace("\n", " "), flush=True)

    def stop(*_):
        back()
        sys.exit(0)
    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGHUP, stop)
    signal.signal(signal.SIGPIPE, signal.SIG_IGN)
    try:
        for n, c in sorted(changes.items(), key=lambda x: x[1].get("on") is False):
            apply(n, c)
        time.sleep(0.6)
        if not any(o["on"] for o in screens()):
            raise RuntimeError("no screen left")
        print("applied", flush=True)
        ready, _, _ = select.select([sys.stdin], [], [], WAIT)
        if ready and sys.stdin.readline().strip() == "keep":
            save(changes, {n: now[n]["ids"] for n in changes})
            print("kept", flush=True)
            return
    except (RuntimeError, subprocess.SubprocessError, OSError, ValueError) as e:
        back()
        print("error", str(e).replace("\n", " "), flush=True)
        return
    back()
    try:
        print("reverted", flush=True)
    except OSError:
        pass


if __name__ == "__main__":
    if sys.argv[1:2] == ["get"]:
        print(json.dumps(screens()))
    elif sys.argv[1:2] == ["try"]:
        try_out(json.loads(sys.argv[2]))
    else:
        sys.exit(__doc__)
