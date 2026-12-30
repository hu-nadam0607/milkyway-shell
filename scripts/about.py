#!/usr/bin/env python3
"""What the About page shows, asked once."""
import glob, json, os, re, subprocess, sys, time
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
    m = re.search(r"(\d[\d.]*)\D+revision (\w{7})", out("quickshell", "--version"))
    return "%s (%s)" % m.groups() if m else tr("Ismeretlen")


def qt():
    v = [m.group(1) for m in (re.search(r"\.so\.(6\.\d+\.\d+)$", p) for p in glob.glob("/usr/lib*/libQt6Core.so.6.*")) if m]
    return v[0] if v else tr("Ismeretlen")


def rss():
    m = re.search(r"^Rss:\s+(\d+)", st.read("/proc/%d/smaps_rollup" % os.getppid()), re.M)
    return "%d MB" % (int(m.group(1)) // 1024) if m else tr("Ismeretlen")


root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
last = max(os.path.getmtime(f) for f in glob.glob(root + "/*.qml"))
cpu, threads = st.cpu_static()
ram = st.ram_static()
gpu = st.GPU["name"] if st.GPU else tr("Ismeretlen")
rows = [(0xF08C7, tr("Operációs rendszer"), st.get_os()), (0xF033D, "Kernel", "Linux " + os.uname().release),
        (0xF056E, tr("Ablakkezelő (WM)"), niri()), (0xF0018, "Desktop-shell", "milkyway-shell"),
        (0xF0328, "Quickshell", quickshell()), (0xF0169, "Qt", qt()),
        (0xF0EE0, tr("Processzor"), cpu), (0xF08AE, tr("Videokártya"), gpu),
        (0xF035B, " • ".join(x for x in (tr("Memória"), ram[1]) if x), ram[0] or tr("Ismeretlen")), (0xF029A, tr("A shell memóriája most"), rss())]
print(json.dumps({"built": tr("Utolsó módosítás: ") + time.strftime(tr("%Y. %m. %d."), time.localtime(last)),
                  "rows": [dict(icon=i, label=l, value=v) for i, l, v in rows]}, ensure_ascii=False))
