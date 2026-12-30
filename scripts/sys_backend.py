#!/usr/bin/env python3
"""Wi-Fi, Bluetooth, USB and audio for the shell: one command in, one line of JSON out.

  sys_backend.py wifi | wifi-scan | wifi-toggle | wifi-connect <ssid> | net-join (JSON on stdin) | vpn-up <uuid> ...
  sys_backend.py bt | bt-scan | bt-toggle | bt-connect <mac> ...
  sys_backend.py usb | usb-mount <device> | usb-unmount <device> | usb-eject <id>
  sys_backend.py audio | audio-set-sink <name> | audio-set-sink-vol <name> <percent> ...

The commands themselves are at the bottom of the modules in backend/. Only the one that is needed gets loaded.
"""
import json
import sys
from lang import t as tr


def main():
    cmd, *args = sys.argv[1:] or ["audio"]
    if cmd.startswith("audio"):
        from backend import audio as module
    elif cmd.startswith("bt"):
        from backend import bluetooth as module
    elif cmd.startswith("usb"):
        from backend import usb as module
    else:
        from backend import network as module
    res = module.handle(cmd, args) or {"ok": False, "error": tr("Ismeretlen parancs: ") + cmd}
    print(json.dumps(res, ensure_ascii=False))


if __name__ == "__main__":
    main()
