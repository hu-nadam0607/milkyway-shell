#!/usr/bin/env python3
"""Prints a JSON list of the programs that have a camera open, whenever that changes. The kernel tells when one is opened or closed,
so in between it only sleeps. Ends by itself if there is no camera. Opening is all it sees: no picture is ever read."""
import ctypes
import glob
import json
import os
import select

OPENED, CLOSED, CREATED, DELETED = 0x20, 0x08 | 0x10, 0x100, 0x200
SERVERS = {"pipewire", "wireplumber"}       # they pass the picture on; for whom is seen in PipeWire itself


def users():
    """Looks through the open files of the user's programs"""
    found = set()
    for folder in glob.iglob("/proc/[0-9]*/fd"):
        try:
            if any(os.readlink(f.path).startswith("/dev/video") for f in os.scandir(folder)):
                found.add(os.path.basename(os.readlink(folder[:-2] + "exe")).removesuffix(" (deleted)"))
        except OSError:
            pass            # gone meanwhile, or somebody else's
    return sorted(found - SERVERS)


def main():
    libc = ctypes.CDLL(None)
    watch = libc.inotify_init1(0)
    libc.inotify_add_watch(watch, b"/dev", CREATED | DELETED)
    seen, told = set(), None
    while True:
        cameras = set(glob.glob("/dev/video*"))
        for c in cameras - seen:
            libc.inotify_add_watch(watch, c.encode(), OPENED | CLOSED)
        seen = cameras
        now = users() if cameras else []
        if now != told:
            print(json.dumps(now), flush=True)
            told = now
        if not cameras:
            return
        os.read(watch, 65536)
        # Looking for cameras opens them for a moment, and our own look may wake us: wait until it is quiet
        while select.select([watch], [], [], 0.4)[0]:
            os.read(watch, 65536)


if __name__ == "__main__":
    main()
