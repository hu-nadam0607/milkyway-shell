#!/usr/bin/env python3
"""Brightness of the connected screens, without root.
  list                      JSON: [{"name": "DP-1", "how": "ddc", "id": "6", "max": 100, "value": 90, "why": ""}], value in percent.
                            "why" says what is missing: package, module, access, silent (the monitor doesn't answer) or none
  set <how> <id> <value>    in the unit of the screen, 0 to "max"
External monitors are told over DDC/CI (the package ddcutil, which also loads i2c-dev and gives the user access to it),
the panel of a laptop through logind.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

INSIDE = ("eDP", "LVDS", "DSI")
LOGIN = ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight"]


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return ""


def backlight(connector):
    """The one that belongs to this panel, or else the kind the kernel recommends"""
    kinds = ["firmware", "platform", "raw"]
    found = [d for d in glob.glob("/sys/class/backlight/*") if read(d + "/max_brightness").isdigit() and "ddcci" not in d]
    own = [d for d in found if os.path.realpath(d + "/device") == os.path.realpath(connector)]
    return min(own or found, key=lambda d: (kinds + [read(d + "/type")]).index(read(d + "/type")), default=None)


def panel(connector):
    d = backlight(connector)
    if d is None:
        return {"how": "backlight", "why": "none"}
    top = int(read(d + "/max_brightness")) or 1
    return {"how": "backlight", "id": os.path.basename(d), "max": top, "value": round(int(read(d + "/brightness") or top) * 100 / top)}


def buses(connector):
    """DisplayPort has its line below the connector, HDMI and DVI only a link to it"""
    below = [os.path.basename(d) for d in glob.glob(connector + "/i2c-*")]
    link = connector + "/ddc"
    if os.path.exists(link):
        below.append(os.path.basename(os.path.realpath(link)))
    return [b[4:] for b in dict.fromkeys(below) if re.fullmatch(r"i2c-\d+", b)]


def found_by_ddcutil(connector):
    """The driver of NVIDIA doesn't say which line belongs to which connector; ddcutil finds it by the name of the monitor"""
    try:
        text = subprocess.run(["ddcutil", "detect", "--brief"], capture_output=True, text=True, timeout=15, check=False).stdout
    except (OSError, subprocess.SubprocessError):
        return []
    own = [part for part in text.split("\n\n") if re.search(rf"^\s*DRM connector:\s+{re.escape(os.path.basename(connector))}\s*$", part, re.M)]
    return re.findall(r"/dev/i2c-(\d+)", "\n".join(own))


def monitor(connector):
    if shutil.which("ddcutil") is None:
        return {"how": "ddc", "why": "package"}
    if not glob.glob("/dev/i2c-*"):
        return {"how": "ddc", "why": "module"}
    lines = [b for b in buses(connector) if os.path.exists("/dev/i2c-" + b)] or found_by_ddcutil(connector)
    if not lines:
        return {"how": "ddc", "why": "silent"}
    lines = [b for b in lines if os.access("/dev/i2c-" + b, os.R_OK | os.W_OK)]
    if not lines:
        return {"how": "ddc", "why": "access"}
    for b in lines:
        try:
            res = subprocess.run(["ddcutil", "--bus", b, "getvcp", "10", "--brief"], capture_output=True, text=True, timeout=8, check=False)
        except (OSError, subprocess.SubprocessError):
            continue
        m = re.search(r"^VCP 10 C (\d+) (\d+)", res.stdout, re.M)
        if m and int(m[2]) > 0:
            return {"how": "ddc", "id": b, "max": int(m[2]), "value": min(100, round(int(m[1]) * 100 / int(m[2])))}
    return {"how": "ddc", "why": "silent"}


def one(connector):
    name = re.sub(r"^card\d+-", "", os.path.basename(connector))
    # The screen of a virtual machine is no monitor
    how = panel if name.startswith(INSIDE) else (lambda _: {"how": "ddc", "why": "none"}) if name.startswith("Virtual") else monitor
    return {"name": name, "id": "", "max": 0, "value": 0, "why": "", **how(connector)}


def screens():
    found = sorted(d for d in glob.glob("/sys/class/drm/card*-*") if read(d + "/status") == "connected")
    with ThreadPoolExecutor(max_workers=4) as pool:
        return list(pool.map(one, found))


def put(how, ident, value):
    if how == "ddc":
        command = ["ddcutil", "--bus", str(int(ident)), "setvcp", "10", str(int(value)), "--noverify"]
    else:
        command = LOGIN + [ident, str(int(value))]
    try:
        return subprocess.run(command, stdout=subprocess.DEVNULL, timeout=8, check=False).returncode
    except (OSError, subprocess.SubprocessError):
        return 1


if __name__ == "__main__":
    if sys.argv[1:] == ["list"]:
        print(json.dumps(screens()))
    elif sys.argv[1:2] == ["set"] and len(sys.argv) == 5:
        sys.exit(put(*sys.argv[2:]))
    else:
        sys.exit(__doc__)
