#!/usr/bin/env python3
import json, os, glob, re, subprocess, sys, time, shutil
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
    if os.path.isfile("/etc/os-release"):
        with open("/etc/os-release", "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                if line.startswith("PRETTY_NAME="):
                    return line.split("=", 1)[1].strip().strip('"')
    return "Arch Linux"

def get_terminal():
    for t in ("ghostty", "kitty", "alacritty", "wezterm", "foot"):
        if shutil.which(t):
            return t.capitalize()
    return os.environ.get("TERMINAL", tr("Ismeretlen"))

PREV = {}

def get_cpu_mem():
    cpu = 0
    try:
        with open("/proc/stat", "r") as f:
            vals = list(map(int, f.readline().split()[1:9]))
        total, idle = sum(vals), vals[3] + vals[4]
        if "cpu" in PREV:
            dt, di = total - PREV["cpu"][0], idle - PREV["cpu"][1]
            if dt > 0:
                cpu = int(round((1.0 - di / dt) * 100))
        PREV["cpu"] = (total, idle)
    except Exception:
        pass

    mem_pct, mem_used, mem_total = 0, 0.0, 0.0
    try:
        info = {}
        with open("/proc/meminfo", "r") as f:
            for line in f:
                k, v = line.split(":", 1)
                info[k.strip()] = int(v.strip().split()[0])
        tot = info.get("MemTotal", 1)
        avail = info.get("MemAvailable", 0)
        used = max(0, tot - avail)
        mem_pct = int(round((used / tot) * 100))
        mem_used = round(used / (1024 * 1024), 1)
        mem_total = round(tot / (1024 * 1024), 1)
    except Exception:
        pass
    return max(0, min(100, cpu)), max(0, min(100, mem_pct)), mem_used, mem_total

def get_net():
    rx, tx = 0, 0
    try:
        with open("/proc/net/dev", "r") as f:
            for line in f.readlines()[2:]:
                parts = line.split()
                iface = parts[0].rstrip(":")
                if iface == "lo":
                    continue
                rx += int(parts[1])
                tx += int(parts[9])
    except Exception:
        pass
    now = time.monotonic()
    down_kbps, up_kbps = 0.0, 0.0
    if "net" in PREV and now - PREV["net"][0] > 0.05:
        dt = now - PREV["net"][0]
        down_kbps = max(0.0, (rx - PREV["net"][1]) / 1024.0 / dt)
        up_kbps = max(0.0, (tx - PREV["net"][2]) / 1024.0 / dt)
    PREV["net"] = (now, rx, tx)
    return round(down_kbps, 1), round(up_kbps, 1)

def get_fans():
    fans = []
    for path in sorted(glob.glob("/sys/class/hwmon/hwmon*/fan*_input")):
        try:
            rpm = int(open(path).read().strip())
            if rpm <= 0:
                continue
            label_path = path.replace("_input", "_label")
            name_path = os.path.join(os.path.dirname(path), "name")
            if os.path.isfile(label_path):
                label = open(label_path).read().strip()
            else:
                chip = open(name_path).read().strip() if os.path.isfile(name_path) else "FAN"
                idx = os.path.basename(path).replace("fan", "").replace("_input", "")
                label = f"{chip.split('_')[0]} #{idx}"
            fans.append({"name": label, "rpm": rpm})
        except Exception:
            pass
    return fans

def get_disks():
    disks = []
    seen = set()
    with open("/proc/self/mounts", encoding="utf-8", errors="ignore") as f:
        mounts = [l.split()[:2] for l in f]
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
        kind = "NVMe" if "nvme" in base else ("SSD/HDD" if base.startswith("sd") else "Disk")
        try:
            if base.startswith("sd"):
                rot_path = f"/sys/block/{''.join(c for c in base if not c.isdigit())}/queue/rotational"
                if os.path.isfile(rot_path):
                    kind = "HDD" if open(rot_path).read().strip() == "1" else "SSD"
        except Exception:
            pass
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
    name = re.sub(r"\((R|TM)\)|\bCPU\b|@.*|\d+-Core Processor", "", m.group(1)) if m else tr("Processzor")
    return " ".join(name.split()), os.cpu_count() or 0

def ram_static():
    """Memory modules from the DMI table (through udev, so no root needed)."""
    try:
        out = subprocess.check_output(["udevadm", "info", "-q", "property", "-p", "/devices/virtual/dmi/id"], text=True, stderr=subprocess.DEVNULL, timeout=3)
    except Exception:
        return "", ""
    p = dict(l.split("=", 1) for l in out.splitlines() if "=" in l)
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
    cpu, mem_pct, mem_used, mem_total = get_cpu_mem()
    down_k, up_k = get_net()
    return dict(base, cpu=cpu, memPct=mem_pct, memUsedGb=mem_used, memTotalGb=mem_total, downKbps=down_k, upKbps=up_k,
                cpuTemp=round(num(CPU_TEMP) / 1000) if CPU_TEMP else 0, gpu=get_gpu(), fans=get_fans(), disks=get_disks())

if __name__ == "__main__":
    # "stream": one line per second while the island is open; otherwise a single sample
    base = static_info()
    get_cpu_mem(), get_net()
    time.sleep(0.12)
    while True:
        try:
            print(json.dumps(sample(base), ensure_ascii=False), flush=True)
        except BrokenPipeError:
            os._exit(0)
        if "stream" not in sys.argv:
            break
        time.sleep(1.0 - time.time() % 1.0)
