"""Wi-Fi, wired and VPN connections, through nmcli."""
import json
import os
import re
import shutil
import sys

from .common import run
from lang import t as tr


def split_nmcli(line):
    return [part.replace(r"\:", ":") for part in re.split(r"(?<!\\):", line)]


def saved_connections():
    """Names of the saved Wi-Fi networks, and the VPNs added by hand (not those another program created on the fly)."""
    ssids, vpns = set(), []
    _, out, _ = run(["nmcli", "-t", "-f", "NAME,UUID,TYPE,ACTIVE,FILENAME", "connection", "show"])
    for line in out.splitlines():
        p = split_nmcli(line)
        if len(p) < 5:
            continue
        if "wireless" in p[2]:
            ssids.add(p[0].strip())
        elif p[2] in ("vpn", "wireguard") and not p[4].startswith("/run/"):
            vpns.append({"name": p[0], "uuid": p[1], "active": p[3] == "yes"})
    return ssids, vpns


def wifi_info(rescan=False):
    if not shutil.which("nmcli"):
        return {"ok": False, "error": tr("nmcli is not installed."), "enabled": False, "networks": [], "ethernet": ""}
    _, radio, _ = run(["nmcli", "radio", "wifi"])
    enabled = radio.strip().lower() == "enabled"

    ethernet = ""
    active_wifi = ""
    active_dev = ""
    active_ip = ""
    _, act_out, _ = run(["nmcli", "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show", "--active"])
    for line in act_out.splitlines():
        parts = split_nmcli(line)
        if len(parts) >= 3:
            name, ctype, dev = parts[0], parts[1], parts[2]
            if "ethernet" in ctype:
                ethernet = f"{name} ({dev})" if dev else name
            elif "wireless" in ctype:
                active_wifi = name
                active_dev = dev

    if active_dev:
        _, ip_out, _ = run(["nmcli", "-t", "-f", "IP4.ADDRESS", "dev", "show", active_dev])
        for line in ip_out.splitlines():
            if ":" in line:
                active_ip = line.split(":", 1)[1].strip().split("/")[0]
                if active_ip:
                    break

    saved_ssids, vpns = saved_connections()
    networks = []
    active_sig = 0
    active_sec = ""
    if enabled:
        cmd = ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY,FREQ", "dev", "wifi", "list", "--rescan", "yes" if rescan else "no"]
        _, out, _ = run(cmd, timeout=14 if rescan else 5)
        best = {}
        for line in out.splitlines():
            parts = split_nmcli(line)
            if len(parts) < 4:
                continue
            in_use = parts[0].strip() == "*"
            ssid = parts[1].strip()
            if not ssid:
                continue
            try:
                sig = int(parts[2].strip())
            except ValueError:
                sig = 0
            sec = parts[3].strip()
            freq_raw = parts[4].strip() if len(parts) >= 5 else ""
            band = ""
            m_f = re.search(r"(\d+)", freq_raw)
            if m_f:
                mhz = int(m_f.group(1))
                band = "6 GHz" if mhz >= 5900 else ("5 GHz" if mhz >= 4900 else "2.4 GHz")
            cur = best.get(ssid)
            if cur is None or in_use or (not cur["inUse"] and sig > cur["signal"]):
                best[ssid] = {
                    "ssid": ssid,
                    "signal": sig,
                    "security": sec,
                    "band": band,
                    "inUse": in_use,
                    "saved": ssid in saved_ssids,
                }
            if in_use:
                active_wifi = ssid
                active_sig = sig
                active_sec = sec
        networks = sorted(best.values(), key=lambda x: (not x["inUse"], not x["saved"], -x["signal"]))[:30]

    return {
        "ok": True,
        "enabled": enabled,
        "ethernet": ethernet,
        "activeSsid": active_wifi,
        "activeDevice": active_dev,
        "activeIp": active_ip,
        "activeSignal": active_sig,
        "activeSecurity": active_sec,
        "networks": networks,
        "vpns": vpns,
    }


def wifi_connect(ssid, password="", hidden=False):
    saved, _ = saved_connections()
    if password:
        rc, out, err = run(["nmcli", "dev", "wifi", "connect", ssid, "password", password] + (["hidden", "yes"] if hidden else []), timeout=40)
    elif ssid in saved:
        rc, out, err = run(["nmcli", "connection", "up", "id", ssid], timeout=18)
    else:
        rc, out, err = run(["nmcli", "dev", "wifi", "connect", ssid] + (["hidden", "yes"] if hidden else []), timeout=18)

    if rc == 0:
        return {"ok": True}
    msg = (err or out or tr("Could not connect.")).strip()
    low = msg.lower()
    if any(k in low for k in ("secrets were required", "password", "authentication", "pre-shared key")):
        return {"ok": False, "needsPassword": True, "ssid": ssid, "hidden": hidden, "error": tr("Password required, or wrong password.")}
    return {"ok": False, "error": msg}


def eap_connect(d):
    """Enterprise (802.1X) network with a user name. A failed attempt leaves no broken profile behind."""
    ssid = d["ssid"]
    cmd = ["nmcli", "-t", "connection", "add", "type", "wifi", "con-name", ssid, "ssid", ssid, "connection.autoconnect", "no",
           "wifi-sec.key-mgmt", "wpa-eap", "802-1x.eap", "ttls" if d.get("ttls") else "peap",
           "802-1x.phase2-auth", "pap" if d.get("ttls") else "mschapv2", "802-1x.identity", d["user"]]
    if d.get("domain"):
        cmd += ["802-1x.system-ca-certs", "yes", "802-1x.domain-suffix-match", d["domain"]]
    rc, out, err = run(cmd, timeout=10)
    m = re.search(r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}", out)
    if rc != 0 or not m:
        return {"ok": False, "error": (err or out).strip()}
    uuid = m.group(0)
    if os.environ.get("MILKYWAY_NET_TEST"):
        return {"ok": True, "uuid": uuid, "rc": set_secret(uuid, d["pw"])}
    ok = set_secret(uuid, d["pw"])
    if ok:
        rc, out, err = run(["nmcli", "--wait", "35", "connection", "up", "uuid", uuid], timeout=40)
        ok = rc == 0
    if ok:
        run(["nmcli", "connection", "modify", "uuid", uuid, "connection.autoconnect", "yes"])
        return {"ok": True}
    run(["nmcli", "connection", "delete", "uuid", uuid])
    return {"ok": False, "needsPassword": True, "mode": "eap", "ssid": ssid, "error": tr("That did not work. Check the name, password and domain.")}


def set_secret(uuid, pw):
    """The password goes through stdin, so it never shows in the process list."""
    rc, _, _ = run(["nmcli", "connection", "edit", "uuid", uuid], text="set 802-1x.password %s\nsave persistent\nquit\n" % pw, timeout=10)
    return rc == 0


def vpn_up(uuid, pw=""):
    name = run(["nmcli", "-g", "connection.id", "connection", "show", "uuid", uuid])[1].strip()
    cmd = ["nmcli", "--wait", "35", "connection", "up", "uuid", uuid]
    rc, out, err = run(cmd + (["passwd-file", "/dev/stdin"] if pw else []), timeout=40, text="vpn.secrets.password:%s\n" % pw if pw else None)
    if rc == 0:
        return {"ok": True}
    msg = (err or out).strip()
    if "secret" in msg.lower() or "password" in msg.lower():
        return {"ok": False, "needsPassword": True, "mode": "vpn", "ssid": name, "uuid": uuid, "error": tr("Wrong password.") if pw else tr("Password required: ") + name}
    return {"ok": False, "error": msg}


def net_join(d):
    if any(c in str(v) for v in d.values() for c in "\r\n"):
        return {"ok": False, "error": tr("Invalid character.")}
    if d["mode"] == "eap":
        return eap_connect(d)
    if d["mode"] == "vpn":
        return vpn_up(d["uuid"], d["pw"])
    return wifi_connect(d["ssid"], d["pw"], bool(d.get("hidden")))


def wifi_share(device):
    """The network in use as the squares of a QR code. The password goes to qrencode through stdin and nowhere else."""
    if not shutil.which("qrencode"):
        return {"ok": False, "error": tr("It needs the package %1.").replace("%1", "qrencode")}
    uuid = run(["nmcli", "-g", "GENERAL.CON-UUID", "device", "show", device])[1].strip()
    fields = ["802-11-wireless.ssid", "802-11-wireless.hidden", "802-11-wireless-security.key-mgmt", "802-11-wireless-security.psk",
              "802-11-wireless-security.wep-key0"]
    rc, out, err = run(["nmcli", "-s", "-e", "no", "-g", ",".join(fields), "connection", "show", "uuid", uuid], timeout=60) if uuid else (1, "", "")
    if rc != 0:
        return {"ok": False, "error": err.strip() or tr("The code could not be made.")}
    ssid, hidden, kind, psk, wep = (out.split("\n") + [""] * 5)[:5]
    if kind in ("wpa-eap", "wpa-eap-suite-b-192", "ieee8021x"):
        return {"ok": False, "error": tr("Everybody has a name and password of their own there, so there is no code for it.")}
    secret = psk or wep
    if kind and kind != "owe" and not secret:
        return {"ok": False, "error": tr("The password isn't saved, so it can't be put in the code.")}

    def safe(s):
        return re.sub(r'([\\;,:"])', r"\\\1", s)
    text = "WIFI:T:%s;S:%s;%s%s;" % ("nopass" if not secret else "WPA" if psk else "WEP", safe(ssid), "P:%s;" % safe(secret) if secret else "", "H:true;" if hidden == "yes" else "")
    rc, out, err = run(["qrencode", "-t", "ASCII", "-m", "0", "-o", "-"], text=text)
    rows = ["".join("1" if line[i] == "#" else "0" for i in range(0, len(line), 2)) for line in out.splitlines()]
    return {"ok": True, "rows": rows} if rc == 0 and rows else {"ok": False, "error": tr("The code could not be made.")}


def result(rc, out, err):
    return {"ok": rc == 0, "error": (err or out).strip()}


def toggle_radio():
    on = run(["nmcli", "radio", "wifi"])[1].strip().lower() == "enabled"
    return result(*run(["nmcli", "radio", "wifi", "off" if on else "on"]))


def disconnect(name):
    """Accepts a device or a connection name."""
    res = run(["nmcli", "device", "disconnect", name], timeout=8)
    if res[0] != 0:
        res = run(["nmcli", "connection", "down", "id", name], timeout=8)
    return result(*res)


def handle(cmd, args):
    if cmd in ("wifi", "wifi-scan"):
        return wifi_info(rescan=cmd == "wifi-scan")
    if cmd == "wifi-toggle":
        return toggle_radio()
    if cmd == "net-join":
        return net_join(json.loads(sys.stdin.readline()))
    if not args:
        return None
    if cmd == "wifi-connect":
        return wifi_connect(args[0])
    if cmd == "wifi-share":
        return wifi_share(args[0])
    if cmd == "wifi-disconnect":
        return disconnect(args[0])
    if cmd == "wifi-forget":
        return result(*run(["nmcli", "connection", "delete", "id", args[0]], timeout=8))
    if cmd == "vpn-up":
        return vpn_up(args[0])
    if cmd == "vpn-down":
        return result(*run(["nmcli", "connection", "down", "uuid", args[0]], timeout=12))
    return None
