#!/usr/bin/env python3
"""Collects what helps to find a bug into ~/.cache/milkyway-shell/report.md. It is sent nowhere; have a look before you post it.
Left out: names of the user, the computer, networks and devices, addresses, the place of the weather, notifications, clipboard, window titles.
"""
import glob
import json
import os
import platform
import re
import socket
import subprocess
import sys
import time

sys.dont_write_bytecode = True
import paths

HOME = os.path.expanduser("~")
OUT = os.path.join(os.environ.get("XDG_CACHE_HOME") or HOME + "/.cache", "milkyway-shell/report.md")
# The only settings that go in; whatever is added to the shell later stays out until it is named here
SETTINGS = re.compile(r"lang|scheme|wpLight|tempo|bounce|cap\w+|own\w+|bar\w*|island\w*|hint\w*|hour12|date\w*|idle\w*|shadow\w*|wpLive|clip\w*|upd\w*|"
                      r"night|nightAuto|welcome|notifSecs|battLow|notifSound|notifLoud|osd\w*|dnd|dndAuto")


def out(*cmd, wait=8):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=wait, check=False, env=dict(os.environ, LC_ALL="C.UTF-8", NO_COLOR="1"))
        return re.sub(r"\x1b\[[0-9;]*m", "", r.stdout + r.stderr).strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def private():
    """Words that may turn up in a log and are nobody's business"""
    words = {os.environ.get("USER", ""), os.path.basename(HOME), socket.gethostname()}
    words |= set(out("nmcli", "-g", "NAME", "connection", "show").replace("\\:", ":").splitlines())
    words |= {line.split(" ", 2)[2] for line in out("bluetoothctl", "devices").splitlines() if re.match(r"Device \S+ .", line)}
    prefs = load(paths.PREFS)
    words |= {str(v) for k, v in prefs.items() if re.search(r"city|place|name", k, re.I) and isinstance(v, str)}
    return sorted((w for w in words if len(w) > 2 and w not in ("lo", "Wired connection 1")), key=len, reverse=True)


def clean(text, words):
    text = text.replace(HOME, "~")
    for w in words:
        text = re.sub(rf"(?<!\w){re.escape(w)}(?!\w)", "***", text)
    text = re.sub(r"\b(?:[0-9A-Fa-f]{2}[:_]){5}[0-9A-Fa-f]{2}\b", "**:**", text)
    text = re.sub(r"\b\d{1,3}(?:\.\d{1,3}){3}\b", "*.*.*.*", text)
    text = re.sub(r"\b(?:[0-9a-f]{1,4}:){4,7}[0-9a-f]{1,4}\b", "*:*", text)
    text = re.sub(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)*\.[A-Za-z]{2,}\b", "***@***", text)
    # Pictures, music and the like: the kind of file is enough
    text = re.sub(r"(~|/run/media|/mnt|/media)/(?!\.config/(?:niri|quickshell)|\.local/(?:bin|state/milkyway)|\.cache/milky)[^\"'\n<>|]*?(\.\w{2,5})(?=[\s\"':,)]|$)", r"\1/…\2", text)
    return re.sub(r"\b(?:https?|file)://[^\s\"']+", "<address>", text)


def system():
    release = dict(re.findall(r'(?m)^(\w+)="?([^"\n]*)', open("/etc/os-release", encoding="utf-8").read())) if os.path.exists("/etc/os-release") else {}
    gpus = [m[1] for m in re.finditer(r"(?m)^\S+ (?:VGA|3D|Display)[^:]*: (.*)$", out("lspci"))]
    path = os.path.join(paths.ROOT, "VERSION")
    version = open(path, encoding="utf-8").read().strip() if os.path.exists(path) else "unknown version"
    head, changed = "", []
    if os.path.exists(os.path.join(paths.ROOT, ".git")):
        head = out("git", "-C", paths.ROOT, "log", "-1", "--format=%h of %cs")
        changed = out("git", "-C", paths.ROOT, "status", "--porcelain").splitlines()
    how = "next to a configuration of the user's own" if paths.BESIDE else "whole configuration"
    how += ", by the installer" if os.path.exists(os.path.join(HOME, ".local/state/milkyway-shell/setup/journal.json")) else ", by hand"
    mem = re.search(r"MemTotal:\s+(\d+)", open("/proc/meminfo", encoding="utf-8").read())
    return [("milkyway-shell", version + (f", {head}" if head else "") + (f", {len(changed)} files changed" if changed else "")), ("Installed", how),
            ("System", release.get("PRETTY_NAME", platform.system())), ("Kernel", platform.release()), ("Niri", out("niri", "--version").replace("niri ", "")),
            ("Quickshell", out("quickshell", "--version").splitlines()[0] if out("quickshell", "--version") else "missing"),
            ("Qt", next((m[1] for p in glob.glob("/usr/lib*/libQt6Core.so.6.*") if (m := re.search(r"\.so\.(6\.\d+\.\d+)$", p))), "?")),
            ("Python", platform.python_version()), ("Graphics", "; ".join(gpus) or "?"), ("Memory", f"{int(mem[1]) // 1048576} GB" if mem else "?"),
            ("Language", os.environ.get("LANG", "?"))]


def screens():
    try:
        found = json.loads(out("niri", "msg", "--json", "outputs"))
    except ValueError:
        return "Niri doesn't answer"
    rows = []
    for o in found.values():
        mode, log = o["modes"][o["current_mode"]] if o.get("current_mode") is not None else None, o.get("logical")
        rows.append(f"{o['name']}: " + (f"{mode['width']}x{mode['height']}@{mode['refresh_rate'] / 1000:.2f}, scale {log['scale']}, {log['transform']}, at {log['x']},{log['y']}" if mode and log else "off"))
    return "\n".join(rows)


def running():
    """Memory, processor time and age of the shell's processes"""
    rows = []
    for line in out("ps", "-u", str(os.getuid()), "-o", "pid=,rss=,time=,etime=,args=").splitlines():
        pid, rss, cpu, age, args = line.split(None, 4)
        if re.search(r"milkyway-shell/|quickshell|awww-daemon|mpvpaper|sawari", args) and int(pid) != os.getpid() and "report" not in args:
            name = " ".join(os.path.basename(a) for a in args.split()[:3] if not a.startswith("-"))
            rows.append(f"{int(rss) // 1024:5} MB  processor {cpu}  running {age}  {name[:50]}")
    return "\n".join(rows) or "not running"


def log():
    """Warnings and errors only: the rest is of no use, and this way no title or message gets in"""
    lines, seen = [], {}
    for name in ("shell.qml", "lock.qml"):
        for line in out("quickshell", "log", "-p", os.path.join(paths.ROOT, name)).splitlines():
            m = re.search(r"\b(WARN|ERROR|FATAL|CRITICAL)\b.*", line)
            if m and "dbus.properties" not in line:
                seen[m[0]] = seen.get(m[0], 0) + 1
    for text, n in list(seen.items())[-40:]:
        lines.append(text[:300] + (f"   (x{n})" if n > 1 else ""))
    return "\n".join(lines) or "none"


def crashes():
    try:
        found = json.loads(out("coredumpctl", "--json=short", "--since", "-7 days", "list", "COREDUMP_COMM=quickshell"))
        rows = [f"{time.strftime('%Y-%m-%d %H:%M', time.localtime(c['time'] / 1e6))}, signal {c['sig']}" for c in found]
    except (ValueError, KeyError, TypeError):
        rows = []
    return "\n".join(rows[-8:]) or "none in the last week"


def main():
    words = private()
    prefs = {k: v for k, v in load(paths.PREFS).items() if SETTINGS.fullmatch(k) and not isinstance(v, (list, dict))}
    style = {k: v for k, v in load(paths.STYLE).items() if k in ("opacity", "blur")}
    config = out("niri", "validate")
    missing = out(sys.executable, os.path.join(paths.ROOT, "scripts/setup.py"), "check", wait=30)
    parts = ["| | |\n|---|---|\n" + "\n".join(f"| {k} | {v} |" for k, v in system())]
    for title, text in (("Screens", screens()), ("Processes", running()), ("Settings", json.dumps({**prefs, **style}, sort_keys=True)),
                        ("Niri configuration", "valid" if "config is valid" in config else config[-1200:]), ("Packages", missing),
                        ("Warnings of the shell", log()), ("Crashes", crashes())):
        parts.append(f"**{title}**\n```\n{text}\n```")
    text = clean("\n\n".join(parts), words) + f"\n\n<sub>milkyway report, {time.strftime('%Y-%m-%d')}</sub>\n"
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        f.write(text)
    print(text)
    print("-" * 60)
    print(f"Written to {OUT.replace(HOME, '~')}. Nothing was sent. Read it through, then paste it into the bug report.")


if __name__ == "__main__":
    main()
