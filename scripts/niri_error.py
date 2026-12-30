#!/usr/bin/env python3
"""Tells by notification what is wrong with Niri's configuration: which file, which line. Says nothing if it is fine."""
import re
import subprocess
import sys

sys.dont_write_bytecode = True
from lang import t


def find(text):
    """file, line and complaint, from the first mistake Niri points at (not from the include that led there)"""
    text = re.sub(r"\x1b\[[0-9;]*m", "", text)
    for part in text.split("Error:")[1:]:
        where = re.search(r"╭─\[(.+?):(\d+):\d+\]", part)
        if not where or "failed to parse included config" in part:
            continue
        line, last = where[2], ""
        for row in part.splitlines():
            if m := re.match(r"\s*(\d+) │", row):
                last = m[1]
            elif "·" in row and "┬" in row and last:
                line = last
                break
        why = re.search(r"×\s*(.+)", part)
        return where[1], line, why[1].strip() if why else ""
    return "", "", ""


if __name__ == "__main__":
    res = subprocess.run(["niri", "validate"], capture_output=True, text=True, timeout=10, check=False)
    if res.returncode:
        name, line, why = find(res.stderr)
        where = t("%1, line %2").replace("%1", name).replace("%2", line) if name else "niri validate"
        subprocess.run(["notify-send", "-a", "Niri", "-i", "dialog-warning", t("A mistake in Niri's configuration"),
                        where + (": " + why if why else "") + "\n" + t("The previous settings stay in force until then.")], check=False)
