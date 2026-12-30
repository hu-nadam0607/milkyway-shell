"""USB devices: what is plugged in (sysfs), and the partitions of USB drives (UDisks2 over D-Bus)."""
import glob
import os

from gi.repository import Gio, GLib
from lang import english, t as tr

SYSFS = "/sys/bus/usb/devices"
UD = "org.freedesktop.UDisks2"
KEEP_OUT = {"/", "/boot", "/efi", "/home", "/usr", "/var"}      # a system running from USB is not ours to unplug
FOREVER = GLib.MAXINT32                                         # unmounting waits until everything is written


def call(path, iface, method, args=None, reply=None):
    bus = Gio.bus_get_sync(Gio.BusType.SYSTEM)
    return bus.call_sync(UD, path, iface, method, args, reply, Gio.DBusCallFlags.NONE, FOREVER)


def options(**kw):
    return GLib.Variant("(a{sv})", ({k: GLib.Variant("b", v) for k, v in kw.items()},))


def human(n):
    for unit in ("B", "kB", "MB", "GB", "TB"):
        if n < 1000 or unit == "TB":
            s = f"{n:.1f}" if n < 10 and unit in ("GB", "TB") else f"{n:.0f}"
            return (s if english() else s.replace(".", ",")).removesuffix(".0").removesuffix(",0") + " " + unit
        n /= 1000


def read(*path):
    try:
        with open(os.path.join(*path), encoding="utf-8", errors="replace") as f:
            return f.read().strip()
    except OSError:
        return ""


# --- Everything that isn't a drive: keyboards, headsets, phones ... ---
def db_name(d):
    """The name from udev's hardware database, for devices that don't introduce themselves"""
    info = dict(ln[2:].split("=", 1) for ln in read("/run/udev/data", "c" + read(d, "dev")).splitlines() if ln.startswith("E:") and "=" in ln)
    return info.get("ID_MODEL_FROM_DATABASE") or info.get("ID_VENDOR_FROM_DATABASE") or ""


def glyph(classes):
    for code, icon in (("06", "󰄜"), ("07", "󰐪"), ("0e", "󰄀"), ("01", "󰋋"), ("e0", "󰂯")):
        if code in classes:
            return icon
    return "󰕓"


def devices():
    out = []
    for d in sorted(glob.glob(SYSFS + "/*")):
        base = os.path.basename(d)
        if ":" in base or base.startswith("usb") or read(d, "bDeviceClass") == "09":      # interfaces, root hubs, hubs
            continue
        classes = {read(i, "bInterfaceClass") for i in glob.glob(f"{d}/{base}:*")}
        if "08" in classes:      # storage is announced as a drive
            continue
        icon = glyph(classes)
        if icon == "󰕓" and "03" in classes:
            icon = "󰍽" if read(f"{d}/{base}:1.0", "bInterfaceProtocol") == "02" else "󰌌"
        maker, product = read(d, "manufacturer"), read(d, "product")
        name = product if not maker or maker.lower() in product.lower() else (maker + " " + product).strip()
        out.append({"id": "|".join((base, read(d, "idVendor"), read(d, "idProduct"), read(d, "serial"))),
                    "name": name if product else db_name(d) or name or tr("Ismeretlen eszköz"), "icon": icon})
    return out


# --- Drives ---
def objects():
    return call("/org/freedesktop/UDisks2", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects",
                None, GLib.VariantType("(a{oa{sa{sv}}})")).unpack()[0]


def path_of(b):
    return bytes(b).split(b"\0")[0].decode("utf-8", "replace")


def scan():
    """Drives by id; the slots of one card reader count as one device, because they can only be powered off together."""
    objs = objects()
    get = lambda p, i: objs.get(p, {}).get(UD + "." + i)
    found = {}
    for path in sorted(objs):
        d = get(path, "Drive")
        if not d or d["ConnectionBus"] != "usb":
            continue
        key = (d.get("SiblingId") or path) + "|" + d.get("Serial", "")
        g = found.setdefault(key, {"id": key, "name": " ".join((d["Vendor"] + " " + d["Model"]).split()) or tr("USB-meghajtó"),
                                   "bytes": 0, "paths": [], "powerOff": False, "parts": []})
        g["paths"].append(path)
        g["bytes"] += d["Size"]
        g["powerOff"] = g["powerOff"] or bool(d.get("CanPowerOff"))
        for bp in sorted(objs):
            b, part = get(bp, "Block"), get(bp, "Partition")
            if not b or b["Drive"] != path or b.get("HintIgnore") or get(bp, "PartitionTable") or (part and part.get("IsContainer")):
                continue
            if not part and not b["IdUsage"]:
                continue
            # What's inside an unlocked LUKS partition is a block device of its own
            inner = next((p for p in objs if (get(p, "Block") or {}).get("CryptoBackingDevice", "/") == bp), None)
            fp = inner or bp
            fs, fb = get(fp, "Filesystem"), get(fp, "Block")
            mounts = [path_of(m) for m in fs["MountPoints"]] if fs else []
            g["parts"].append({"dev": path_of(b["Device"]), "path": fp, "crypt": bp if inner else "", "mounts": mounts, "bytes": b["Size"],
                               "name": fb["IdLabel"] or (part or {}).get("Name") or "", "fs": fb["IdType"], "canMount": fs is not None,
                               "locked": b["IdUsage"] == "crypto" and not inner})
    return {k: g for k, g in found.items() if not any(m in KEEP_OUT for p in g["parts"] for m in p["mounts"])}


def drives():
    out = []
    for g in scan().values():
        parts = []
        for i, p in enumerate(g["parts"]):
            mount, free = p["mounts"][0] if p["mounts"] else "", ""
            if mount:
                try:
                    s = os.statvfs(mount)
                    free = human(s.f_bavail * s.f_frsize)
                except OSError:
                    pass
            parts.append({"dev": p["dev"], "label": p["name"], "name": p["name"] or f"{i + 1}. " + tr("partíció"), "fs": p["fs"], "size": human(p["bytes"]),
                          "free": free, "mount": mount, "canMount": p["canMount"], "locked": p["locked"]})
        out.append({"id": g["id"], "name": g["name"], "size": human(g["bytes"]) if g["bytes"] else "", "parts": parts})
    return out


def info():
    try:
        return {"ok": True, "devices": devices(), "drives": drives()}
    except GLib.Error as e:      # no UDisks: still tell about the rest
        return {"ok": False, "devices": devices(), "drives": [], "error": e.message}


# --- Actions ---
def users_of(mounts):
    """Names of the user's own programs that keep something open there"""
    names = set()
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            links = [f"/proc/{pid}/cwd"] + [f"/proc/{pid}/fd/{f}" for f in os.listdir(f"/proc/{pid}/fd")]
        except OSError:
            continue
        for ln in links:
            try:
                target = os.readlink(ln)
            except OSError:
                continue
            if any(target == m or target.startswith(m + "/") for m in mounts):
                names.add(read("/proc", pid, "comm"))
                break
    return sorted(names)


def failure(e, mounts=()):
    code = Gio.DBusError.get_remote_error(e) or ""
    if code.endswith("DeviceBusy"):
        who = users_of(mounts)
        return {"ok": False, "error": tr("Használja: ") + ", ".join(who[:3]) if who else tr("Egy program még használja.")}
    if "NotAuthorized" in code:
        return {"ok": False, "error": tr("Nincs hozzá jogosultság.")}
    Gio.DBusError.strip_remote_error(e)
    return {"ok": False, "error": e.message}


def find(dev):
    return next((p for g in scan().values() for p in g["parts"] if p["dev"] == dev), None)


def unmount(p):
    for _ in p["mounts"]:
        call(p["path"], UD + ".Filesystem", "Unmount", options())


def handle(cmd, args):
    if cmd == "usb":
        return info()
    if not args:
        return None
    if cmd in ("usb-mount", "usb-unmount"):
        p = find(args[0])
        if p is None:
            return {"ok": False, "error": tr("Az eszköz már nincs csatlakoztatva.")}
        try:
            if cmd == "usb-unmount":
                unmount(p)
            elif not p["mounts"]:
                call(p["path"], UD + ".Filesystem", "Mount", options())
            return {"ok": True}
        except GLib.Error as e:
            return failure(e, p["mounts"])
    if cmd == "usb-eject":
        g = scan().get(args[0])
        if g is None:
            return {"ok": False, "error": tr("Az eszköz már nincs csatlakoztatva.")}
        try:
            for p in g["parts"]:
                unmount(p)
                if p["crypt"]:
                    call(p["crypt"], UD + ".Encrypted", "Lock", options())
            if g["powerOff"]:
                call(g["paths"][0], UD + ".Drive", "PowerOff", options())
            return {"ok": True}
        except GLib.Error as e:
            return failure(e, [m for p in g["parts"] for m in p["mounts"]])
    return None
