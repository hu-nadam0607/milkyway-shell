#!/usr/bin/env python3
"""Looks for updates of the installed programs, and only looks: nothing is installed and nothing asks for a password.

    updates.py [--known] [--skip id,id]    JSON: { sources: [{ id, name, cmd, items: [[name, old, new]], error }], watch: [files] }
    updates.py --list                      the same without looking, to tell what there is on this computer

Every package manager found is asked by its own read-only command. To add one: a function that returns its items, and a line in SOURCES.
"watch" are files that change whenever something was installed; --known asks pacman without fetching its databases again.
"""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from lang import t

CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "milkyway-updates")
KNOWN = "--known" in sys.argv
AUR = next((h for h in ("paru", "yay", "pikaur") if shutil.which(h)), "")


class Failed(Exception):
    pass


def ask(*cmd, ok=(0,), env=None, trouble=None):
    """What the command says. "ok" lists the exit codes that don't mean trouble, "trouble" is a word on stderr that does."""
    p = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace",
                         env={**os.environ, "LC_ALL": "C.UTF-8", **(env or {})}, start_new_session=True)
    try:
        out, err = p.communicate(timeout=120)
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        p.communicate()
        raise Failed(t("Nem válaszolt időben"))
    if p.returncode not in ok or (trouble and p.returncode and trouble in err.lower()):
        print(cmd[0], p.returncode, err.strip()[-300:], file=sys.stderr)
        raise Failed(t("Nem sikerült ellenőrizni"))
    return out


def arrows(text):
    """name old -> new, the way pacman and its relatives write it"""
    return [list(m) for m in re.findall(r"^(\S+) (\S+) -> (\S+)$", re.sub(r"\x1b\[[\d;]*m", "", text), re.M)]


def pacman():
    # checkupdates works on a copy of the databases, so the system's own are left alone (a bare "pacman -Sy" would invite a partial upgrade)
    if not shutil.which("checkupdates"):
        raise Failed(t("Ehhez a pacman-contrib csomag kell"))
    env = {"CHECKUPDATES_DB": os.path.join(CACHE, "pacman")}
    if KNOWN and os.path.isdir(os.path.join(CACHE, "pacman/sync")):
        return arrows(ask("checkupdates", "--nocolor", "--nosync", ok=(0, 2), env=env))
    return arrows(ask("checkupdates", "--nocolor", ok=(0, 2), env=env))


def aur():
    # Exit code 1 is "nothing to do", and trouble as well; only the latter has something to say about it
    return arrows(ask(AUR, "-Qua", ok=(0, 1), trouble="error"))


def flatpak():
    lines = [x.split("\t") for x in ask("flatpak", "remote-ls", "--updates", "--columns=name,application,version").splitlines() if x.strip()]
    return [[x[0] or x[1], "", x[2] if len(x) > 2 else ""] for x in lines if len(x) > 1]


def apt():
    return [[n, old, new] for n, new, old in re.findall(r"^([^/\s]+)/\S+ (\S+) \S+ \[upgradable from: ([^\]]+)\]", ask("apt", "list", "--upgradable"), re.M)]


def dnf():
    text = ask("dnf", "-q", "check-update", ok=(0, 100)).split("Obsoleting")[0]
    return [[n, "", v] for n, v in re.findall(r"^(\S+)\.(?:x86_64|i686|noarch|aarch64|armv7hl|ppc64le|s390x)\s+(\S+)\s+\S+\s*$", text, re.M)]


def zypper():
    rows = [[c.strip() for c in x.split("|")] for x in ask("zypper", "-q", "--non-interactive", "list-updates").splitlines() if x.count("|") >= 5]
    return [[r[2], r[3], r[4]] for r in rows if r[2] != "Name"]


def xbps():
    return [[n, "", v] for n, v in re.findall(r"^(\S+)-([^-\s]+) update ", ask("xbps-install", "-nuM"), re.M)]


def snap():
    return [[r[0], "", r[1]] for r in (x.split() for x in ask("snap", "refresh", "--list").splitlines()[1:]) if len(r) > 1]


# id, name, the command that installs them, is it here, how to ask, files that tell of an installation
SOURCES = [
    ("pacman", "Pacman", "sudo pacman -Syu", os.path.isdir("/var/lib/pacman/local"), pacman, ["/var/log/pacman.log"]),
    ("aur", "AUR", AUR + " -Sua", bool(AUR), aur, []),
    ("apt", "APT", "sudo apt upgrade", os.path.exists("/var/lib/dpkg/status") and shutil.which("apt"), apt, ["/var/log/dpkg.log"]),
    ("dnf", "DNF", "sudo dnf upgrade", shutil.which("dnf"), dnf, ["/var/log/dnf5.log", "/var/log/dnf.log"]),
    ("zypper", "Zypper", "sudo zypper update", shutil.which("zypper"), zypper, ["/var/log/zypp/history"]),
    ("xbps", "XBPS", "sudo xbps-install -Su", shutil.which("xbps-install"), xbps, []),
    ("flatpak", "Flatpak", "flatpak update", shutil.which("flatpak"), flatpak, ["/var/lib/flatpak/.changed", os.path.expanduser("~/.local/share/flatpak/.changed")]),
    ("snap", "Snap", "sudo snap refresh", shutil.which("snap"), snap, []),
]


def look(source):
    sid, name, cmd, _, items, _ = source
    d = {"id": sid, "name": name, "cmd": cmd, "items": [], "error": ""}
    try:
        d["items"] = sorted(items(), key=lambda i: i[0].lower())
    except Failed as e:
        d["error"] = str(e)
    except OSError as e:
        print(sid, e, file=sys.stderr)
        d["error"] = t("Nem sikerült ellenőrizni")
    return d


if __name__ == "__main__":
    here = [s for s in SOURCES if s[3]]
    if "--list" in sys.argv:
        found = [{"id": s[0], "name": s[1], "cmd": s[2], "items": [], "error": ""} for s in here]
    else:
        os.nice(15)
        os.makedirs(CACHE, exist_ok=True)
        skip = sys.argv[sys.argv.index("--skip") + 1].split(",") if "--skip" in sys.argv else []
        with ThreadPoolExecutor(8) as pool:
            found = list(pool.map(look, [s for s in here if s[0] not in skip]))
    print(json.dumps({"sources": found, "watch": [f for s in here for f in s[5] if os.path.exists(f)]}, ensure_ascii=False))
