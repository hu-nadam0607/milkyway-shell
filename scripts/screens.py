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
import tempfile
import time

CONF = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "niri/modules/outputs.kdl")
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


# --- outputs.kdl: only what was changed is rewritten, everything else in the file stays as it was ---

def code_only(s):
    """The text with comments and strings blanked out, letter for letter"""
    out, i = list(s), 0
    rules = [(r"//[^\n]*", 0), (r"/\*.*?\*/", re.S), (r'(#+)".*?"\1', re.S), (r'r(#*)".*?"\1', re.S), (r'"(?:\\.|[^"\\])*"', re.S)]
    while i < len(s):
        m = next((m for p, fl in rules if (m := re.compile(p, fl).match(s, i))), None)
        if m and m.end() > i:
            for j in range(i, m.end()):
                if s[j] != "\n":
                    out[j] = " " if s[i] == "/" else "_"
            i = m.end()
        else:
            i += 1
    return "".join(out)


def blocks(s):
    """(name, start of the body, end of the body) of every output"""
    code = code_only(s)
    for m in re.finditer(r"(?m)(?:^|;)[ \t]*output[ \t]+(_+|[^\s{;_]+)[^\n{;]*\{", code):
        if code.count("{", 0, m.start()) != code.count("}", 0, m.start()):
            continue
        depth, end = 1, m.end()
        while end < len(code) and depth:
            depth += {"{": 1, "}": -1}.get(code[end], 0)
            end += 1
        yield s[m.start(1):m.end(1)].strip('"'), m.end(), end - 1


def statements(body):
    """(word, start, end) of every line of a body"""
    code, depth, start = code_only(body), 0, 0
    for i, c in enumerate(code + "\n"):
        depth += {"{": 1, "}": -1}.get(c, 0)
        if c in ";\n" and depth == 0:
            m = re.match(r"\s*([\w/-]+)", code[start:i])
            if m:
                yield m.group(1), start + m.start(1), start + len(code[start:i].rstrip())
            start = i + 1


def wanted(ch):
    """Keyword -> its new line; None takes it out"""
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
    want = wanted(ch)
    found = next((b for b in blocks(text) if b[0].lower() in [i.lower() for i in ids]), None)
    if not found:
        lines = [v for v in want.values() if v]
        if not lines:
            return text
        return text.rstrip("\n") + ("\n" if text.strip() else "") + f'output "{name}" {{\n' + "".join(f"    {v}\n" for v in lines) + "}\n"
    _, a, b = found
    body, seen = text[a:b], set()
    for word, s, e in reversed(list(statements(body))):
        if word not in want:
            continue
        line = want[word] if word not in seen else None
        seen.add(word)
        if line is None:      # take the whole line along
            e += len(body[e:]) - len(body[e:].lstrip(" \t;"))
            first = len(body[:s].rstrip(" \t"))
            if body[e:e + 1] == "\n" and body[first - 1:first] == "\n":
                s, e = first, e + 1
        body = body[:s] + (line or "") + body[e:]
    new = [v for k, v in want.items() if v and k not in seen]
    if new:
        tail = body.rstrip()
        # A comment at the end would swallow what follows it, so new lines always start on their own
        body = tail + "".join(f"\n    {v}" for v in new) + "\n"
    return text[:a] + body + text[b:]


def save(changes, ids):
    try:
        with open(CONF, encoding="utf-8") as f:
            text = f.read()
    except FileNotFoundError:
        text = ""
    new = text
    for name, ch in changes.items():
        new = rewrite(new, name, ids[name], ch)
    if new == text:
        return
    real = os.path.realpath(CONF)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(real), prefix=".outputs-", suffix=".kdl")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(new)
        res = subprocess.run(["niri", "validate", "-c", tmp], capture_output=True, text=True, timeout=10, check=False)
        if res.returncode:
            raise RuntimeError("niri validate: " + res.stderr.strip()[-300:])
        if os.path.exists(real):
            os.chmod(tmp, os.stat(real).st_mode & 0o777)
        os.replace(tmp, real)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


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
