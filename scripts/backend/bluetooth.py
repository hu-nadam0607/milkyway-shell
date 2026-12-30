"""Bluetooth devices, through BlueZ. Pairing and file transfer live in bt_agent.py."""
import json
import os

from .common import run
from lang import t as tr


def bt_info(do_scan=False):
    empty = {"powered": False, "connected": [], "paired": [], "available": []}
    if do_scan:
        run(["bluetoothctl", "--timeout", "6", "scan", "on"], timeout=9)
    # One query for everything (bluetoothctl would need a process per device and per list)
    bus = "--user" if os.environ.get("MILKYWAY_BT_TEST") else "--system"
    rc, out, err = run(["busctl", bus, "--json=short", "call", "org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"])
    if rc != 0:
        return dict(empty, ok=False, noController=True, error=tr("The Bluetooth service is not running."))
    objs = [{i: {k: v["data"] for k, v in p.items()} for i, p in o.items()} for o in json.loads(out)["data"][0].values()]
    ad = next((o["org.bluez.Adapter1"] for o in objs if "org.bluez.Adapter1" in o), None)
    if ad is None:
        return dict(empty, ok=True, noController=True)
    res = dict(empty, ok=True, powered=ad.get("Powered", False), discoverable=ad.get("Discoverable", False),
               adapterMac=ad.get("Address", ""), adapterAlias=ad.get("Alias", "Bluetooth"), connected=[], paired=[], available=[])
    for d in (o["org.bluez.Device1"] for o in objs if "org.bluez.Device1" in o):
        on, pd = d.get("Connected", False), d.get("Paired", False)
        if not (on or pd or d.get("Name")):      # don't fill the list with nameless beacons
            continue
        res["connected" if on else "paired" if pd else "available"].append({
            "mac": d["Address"].upper(), "name": d.get("Alias") or d["Address"], "connected": on, "paired": pd, "icon": d.get("Icon", ""),
            "canSend": any(u.startswith("00001105") for u in d.get("UUIDs", []))})      # accepts files
    for k in ("connected", "paired", "available"):
        res[k] = sorted(res[k], key=lambda x: x["name"].lower())[:25]
    return res


def bt_connect(mac):
    rc, out, err = run(["bluetoothctl", "connect", mac], timeout=14)
    if rc == 0 or "Connection successful" in (out + err):
        return {"ok": True}
    return {"ok": False, "error": (err or out or tr("Connection error.")).strip()}


def toggle_power():
    on = "Powered: yes" in run(["bluetoothctl", "show"])[1]
    rc, _, err = run(["bluetoothctl", "power", "off" if on else "on"])
    return {"ok": rc == 0, "error": err.strip()}


def handle(cmd, args):
    if cmd in ("bt", "bt-scan"):
        return bt_info(do_scan=cmd == "bt-scan")
    if cmd == "bt-toggle":
        return toggle_power()
    if cmd == "bt-connect" and args:
        return bt_connect(args[0])
    if cmd in ("bt-disconnect", "bt-remove") and args:
        rc, out, err = run(["bluetoothctl", cmd[3:], args[0]], timeout=8)
        return {"ok": rc == 0, "error": (err or out).strip()}
    return None
