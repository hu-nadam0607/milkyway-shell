#!/usr/bin/env python3
"""Load, temperatures, fans, disks and network for the island. "stream" gives one line of JSON a second, otherwise there is one sample."""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

from lang import t as tr


def read(path, default=""):
    try:
        with open(path, encoding="utf-8", errors="ignore") as f:
            return f.read().strip()
    except OSError:
        return default


def num(path):
    try:
        return int(read(path))
    except ValueError:
        return 0


def get_os():
    m = re.search(r'^PRETTY_NAME="?([^"\n]+)', read("/etc/os-release"), re.M)
    return m[1] if m else "Linux"


def get_terminal():
    for t in ("ghostty", "kitty", "alacritty", "wezterm", "foot"):
        if shutil.which(t):
            return t.capitalize()
    return os.environ.get("TERMINAL", tr("Unknown"))


def percent(part, whole):
    return max(0, min(100, round(part / whole * 100))) if whole > 0 else 0


# The counters of the last sample; load and speed are what has been added since
PREV = {}


def get_cpu():
    ticks = [int(x) for x in read("/proc/stat").split("\n", 1)[0].split()[1:9]]
    total, idle = sum(ticks), ticks[3] + ticks[4]
    total0, idle0 = PREV.get("cpu", (total, idle))
    PREV["cpu"] = (total, idle)
    return percent(total - total0 - (idle - idle0), total - total0)


def get_mem():
    kb = {k: int(v) for k, v in re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo"), re.M)}
    total = kb["MemTotal"]
    used = total - kb["MemAvailable"]
    return percent(used, total), round(used / 1024**2, 1), round(total / 1024**2, 1)


def get_net():
    """Down and up, in kB a second"""
    rows = [line.replace(":", " ", 1).split() for line in read("/proc/net/dev").splitlines()[2:]]
    now = time.monotonic()
    rx, tx = (sum(int(r[i]) for r in rows if r[0] != "lo") for i in (1, 9))
    then, rx0, tx0 = PREV.get("net", (now, rx, tx))
    PREV["net"] = (now, rx, tx)
    if now - then < 0.05:
        return 0.0, 0.0
    return tuple(round(max(0, new - old) / 1024 / (now - then), 1) for new, old in ((rx, rx0), (tx, tx0)))


def get_fans():
    fans = []
    for path in sorted(glob.glob("/sys/class/hwmon/hwmon*/fan*_input")):
        rpm = num(path)
        if rpm > 0:
            chip = read(os.path.join(os.path.dirname(path), "name"), "FAN")
            number = re.search(r"fan(\d+)_input$", path)[1]
            fans.append({"name": read(path.replace("_input", "_label")) or f"{chip.split('_')[0]} #{number}", "rpm": rpm})
    return fans


def get_disks():
    disks = []
    seen = set()
    with open("/proc/self/mounts", encoding="utf-8", errors="ignore") as f:
        mounts = [line.split()[:2] for line in f]
    for src, target in mounts:
        if not src.startswith("/dev/"):
            continue
        if any(skip in src for skip in ("loop", "zram", "ram")):
            continue
        if target.startswith(("/boot", "/run", "/dev", "/sys", "/proc")):
            continue
        base = os.path.basename(src)
        if base in seen:
            continue
        target = target.replace("\\040", " ")
        try:
            v = os.statvfs(target)
        except OSError:
            continue
        if not v.f_blocks:
            continue
        seen.add(base)
        size, avail = v.f_blocks * v.f_frsize, v.f_bavail * v.f_frsize
        used = size - v.f_bfree * v.f_frsize
        kind = "NVMe" if "nvme" in base else "Disk"
        if base.startswith("sd"):
            kind = "HDD" if read(f"/sys/block/{base.rstrip('0123456789')}/queue/rotational") == "1" else "SSD"
        disks.append({
            "name": base,
            "kind": kind,
            "mount": target,
            "usedGb": round(used / (1024**3), 1),
            "freeGb": round(avail / (1024**3), 1),
            "totalGb": round(size / (1024**3), 1),
            "pct": -(-used * 100 // (used + avail)) if used + avail else 0
        })
    return disks


# --- Device names and the files to read: looked up once at startup ---
def cpu_static():
    info = read("/proc/cpuinfo")
    m = re.search(r"model name\s*:\s*(.+)", info)
    name = re.sub(r"\((R|TM)\)|\bCPU\b|@.*|\d+-Core Processor", "", m.group(1)) if m else tr("Processor")
    return " ".join(name.split()), os.cpu_count() or 0


def ram_static():
    """Memory modules from the DMI table (through udev, so no root needed)."""
    try:
        out = subprocess.check_output(["udevadm", "info", "-q", "property", "-p", "/devices/virtual/dmi/id"], text=True, stderr=subprocess.DEVNULL, timeout=3)
    except (OSError, subprocess.SubprocessError):
        return "", ""
    p = dict(line.split("=", 1) for line in out.splitlines() if "=" in line)
    ids = [k[:-len("_PART_NUMBER")] for k in p if re.fullmatch(r"MEMORY_DEVICE_\d+_PART_NUMBER", k)]
    ids = [k for k in ids if p.get(k + "_SIZE", "0") not in ("", "0") and p.get(k + "_PRESENT", "1") != "0"]
    if not ids:
        return "", ""
    parts = [p[k + "_PART_NUMBER"].strip() for k in ids]
    maker = p.get(ids[0] + "_MANUFACTURER", "").strip()
    maker = {"04CD": "G.Skill", "029E": "Corsair", "0198": "Kingston", "859B": "Crucial", "80CE": "Samsung", "80AD": "SK hynix"}.get(maker[:4].upper(), "" if re.fullmatch(r"[0-9A-Fx]+|Unknown|", maker) else maker)
    name = " + ".join("%d× %s" % (parts.count(x), x) for x in dict.fromkeys(parts))
    if maker:
        name = name.replace("× ", "× " + maker + " ", 1)
    kind, mts = p.get(ids[0] + "_TYPE", ""), p.get(ids[0] + "_CONFIGURED_SPEED_MTS", "")
    return name, kind + ("-" + mts if mts else "")


def gpu_find():
    """Sensor files of the AMD card; with several cards, the one with the most video memory."""
    best = None
    for d in glob.glob("/sys/class/drm/card[0-9]*/device"):
        vram = num(d + "/mem_info_vram_total")
        if os.path.exists(d + "/gpu_busy_percent") and (best is None or vram > best[1]):
            best = (d, vram)
    if best is None:
        return None
    d, vram = best
    dev, rev = read(d + "/device")[2:].upper(), "%02X" % int(read(d + "/revision", "0x0"), 16)
    name = "AMD Radeon"
    for line in read("/usr/share/libdrm/amdgpu.ids").splitlines():
        p = [x.strip() for x in line.split(",", 2)]
        if len(p) == 3 and p[0].upper() == dev and p[1].upper() == rev:
            name = p[2]
            break
    return dict(dir=d, name=name, vram=vram, hw=(glob.glob(d + "/hwmon/hwmon*") or [""])[0])


def cpu_temp_path():
    for d in glob.glob("/sys/class/hwmon/hwmon*"):
        if read(d + "/name") in ("coretemp", "k10temp", "zenpower"):
            return d + "/temp1_input"
    return ""


GPU = gpu_find()
CPU_TEMP = cpu_temp_path()


def get_gpu():
    if GPU is None:
        return None
    d, hw = GPU["dir"], GPU["hw"]
    return {"name": GPU["name"], "busy": num(d + "/gpu_busy_percent"), "temp": round(num(hw + "/temp1_input") / 1000),
            "watts": round((num(hw + "/power1_average") or num(hw + "/power1_input")) / 1e6),
            "vramUsed": round(num(d + "/mem_info_vram_used") / 1024**3, 2), "vramTotal": round(GPU["vram"] / 1024**3, 1)}


def static_info():
    cpu_name, threads = cpu_static()
    ram_name, ram_kind = ram_static()
    boot = re.search(r"^btime (\d+)", read("/proc/stat"), re.M)
    return {
        "os": get_os(),
        "wm": os.environ.get("XDG_CURRENT_DESKTOP", "niri").capitalize(),
        "shell": os.path.basename(os.environ.get("SHELL", "zsh")),
        "terminal": get_terminal(),
        "boot": int(boot.group(1)) if boot else 0,
        "cpuName": cpu_name, "cpuCores": threads, "ramName": ram_name, "ramKind": ram_kind,
    }


def sample(base):
    mem_pct, mem_used, mem_total = get_mem()
    down_k, up_k = get_net()
    return dict(base, cpu=get_cpu(), memPct=mem_pct, memUsedGb=mem_used, memTotalGb=mem_total, downKbps=down_k, upKbps=up_k,
                cpuTemp=round(num(CPU_TEMP) / 1000) if CPU_TEMP else 0, gpu=get_gpu(), fans=get_fans(), disks=get_disks())


if __name__ == "__main__":
    base = static_info()
    get_cpu()
    get_net()
    time.sleep(0.12)
    while True:
        try:
            print(json.dumps(sample(base), ensure_ascii=False), flush=True)
        except BrokenPipeError:
            os._exit(0)
        if "stream" not in sys.argv:
            break
        time.sleep(1.0 - time.time() % 1.0)
