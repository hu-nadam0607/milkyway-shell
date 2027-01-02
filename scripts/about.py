#!/usr/bin/env python3
"""What the About page shows, asked once."""
import glob, json, os, re, subprocess, sys
sys.dont_write_bytecode = True
import island_stats as st
from lang import t as tr


def out(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=3).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def niri():
    # The version that is running, not the one on disk
    try:
        v = json.loads(out("niri", "msg", "--json", "version")).get("compositor", "")
    except ValueError:
        v = out("niri", "--version").replace("niri", "").strip()
    return "Niri " + v.split(" ")[0]


def quickshell():
    text = out("quickshell", "--version")
    version, revision = re.search(r"\d+(\.\d+)+", text), re.search(r"revision (\w{7})", text)      # packages may leave the revision empty
    if not version:
        return tr("Unknown")
    return version[0] + (f" ({revision[1]})" if revision else "")


def qt():
    v = [m.group(1) for m in (re.search(r"\.so\.(6\.\d+\.\d+)$", p) for p in glob.glob("/usr/lib*/libQt6Core.so.6.*")) if m]
    return v[0] if v else tr("Unknown")


def rss():
    m = re.search(r"^Rss:\s+(\d+)", st.read("/proc/%d/smaps_rollup" % os.getppid()), re.M)
    return "%d MB" % (int(m.group(1)) // 1024) if m else tr("Unknown")


root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
version = st.read(root + "/VERSION").strip()
last = max(os.path.getmtime(f) for f in glob.glob(root + "/*.qml"))
cpu, threads = st.cpu_static()
ram = st.ram_static()
gpu = st.GPU["name"] if st.GPU else tr("Unknown")
rows = [(0xF08C7, tr("Operating system"), st.get_os()), (0xF033D, "Kernel", "Linux " + os.uname().release),
        (0xF056E, tr("Window manager"), niri()), (0xF0018, "Desktop-shell", f"milkyway-shell {version}".strip()),
        (0xF0328, "Quickshell", quickshell()), (0xF0169, "Qt", qt()),
        (0xF0EE0, tr("Processor"), cpu), (0xF08AE, tr("Graphics card"), gpu),
        (0xF035B, " • ".join(x for x in (tr("Memory"), ram[1]) if x), ram[0] or tr("Unknown")), (0xF029A, tr("The shell's memory now"), rss())]
print(json.dumps({"last": last,
                  "rows": [dict(icon=i, label=l, value=v) for i, l, v in rows]}, ensure_ascii=False))
