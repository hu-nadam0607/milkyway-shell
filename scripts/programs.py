#!/usr/bin/env python3
"""Programs page of Settings: which program opens what, and what starts at login. Works in the user's own folders only.
  get                       both lists as JSON
  default <kind> <id>       id: name of the program's .desktop file
  open <kind>               starts the default program; the shortcuts use this (milkyway open web)
  auto <id> on|off          switches an entry; those of the system are covered by one of our own
  add <id>                  starts a program at login
  remove <id>               takes out one that was added here
"""
import json
import os
import re
import shlex
import shutil
import subprocess
import sys

from gi.repository import Gio, GLib

try:
    from gi.repository.GioUnix import DesktopAppInfo
except ImportError:
    DesktopAppInfo = Gio.DesktopAppInfo

sys.dont_write_bytecode = True
from lang import t

CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
AUTO = os.path.join(CONFIG, "autostart")
SYSTEM = [os.path.join(d, "autostart") for d in (os.environ.get("XDG_CONFIG_DIRS") or "/etc/xdg").split(":") if d]
MARK, GROUP = "X-Milkyway-Added", "Desktop Entry"
KINDS = {
    "web": ["x-scheme-handler/https", "x-scheme-handler/http", "text/html", "application/xhtml+xml"],
    "files": ["inode/directory"],
    "mail": ["x-scheme-handler/mailto", "message/rfc822"],
    "text": ["text/plain", "text/markdown", "text/x-shellscript", "application/x-shellscript", "application/xml", "application/x-zerosize"],
    "image": ["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/x-bmp", "image/tiff"],
    "video": ["video/mp4", "video/x-matroska", "video/matroska", "video/webm", "video/quicktime", "video/x-msvideo", "video/vnd.avi", "video/mpeg"],
    "audio": ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-vorbis+ogg", "audio/x-opus+ogg", "audio/mp4", "audio/x-wav", "audio/aac"],
    "pdf": ["application/pdf"],
}

# Besides those every type of the same sort that the program says it can open
SORTS = {
    "web": r"x-scheme-handler/(https?|chrome|about|unknown)|application/x-extension-(x?html?|shtml|xht)",
    "mail": r"x-scheme-handler/(mailto|mid)|message/.+",
    "text": r"text/(?!html|calendar|x?-?vcard|directory).+|application/(json|.+\+json|toml|yaml|x-yaml|javascript|ecmascript|sql|x-(python|perl|ruby|php|desktop|shellscript|csh|zerosize|subrip))",
    "image": r"image/(?!vnd\.djvu|x-eps).+",
    "video": r"video/.+",
    "audio": r"audio/.+",
    "pdf": r"application/(x-)?(pdf|bzpdf|gzpdf|xzpdf|ext-pdf)",
}
# Terminals, and what comes before the command to run in it
TERMINALS = {"ghostty": ["-e"], "kitty": [], "alacritty": ["-e"], "foot": [], "wezterm": ["start", "--"], "konsole": ["-e"], "ptyxis": ["--"], "gnome-terminal": ["--"], "xfce4-terminal": ["-x"], "xterm": ["-e"]}


def real_names():
    """Some types go by several names; the default counts only under the real one"""
    names = {}
    for d in reversed([GLib.get_user_data_dir(), *GLib.get_system_data_dirs()]):
        try:
            with open(os.path.join(d, "mime/aliases"), encoding="utf-8") as f:
                names.update(line.split() for line in f if len(line.split()) == 2)
        except OSError:
            pass
    return names


def types_of(kind, app):
    more, names = SORTS.get(kind), real_names()
    declared = [m for m in (app.get_supported_types() or []) if more and re.fullmatch(more, m)]
    found = dict.fromkeys(names.get(m, m) for m in KINDS[kind] + declared)
    # audio/3gpp is really video/3gpp: the music player must not take that from the video player
    return [m for m in found if not any(re.fullmatch(p, m) for k, p in SORTS.items() if k != kind)]


def is_default(app, mime):
    now = Gio.AppInfo.get_default_for_type(mime, False)
    return now is not None and now.get_id() == app.get_id()


def defaults():
    out = []
    for kind, mimes in KINDS.items():
        apps = {a.get_id(): a for m in mimes[:2] for a in Gio.AppInfo.get_recommended_for_type(m) if a.should_show()}
        now = Gio.AppInfo.get_default_for_type(mimes[0], False)
        if now:
            # Two entries may carry the same name (Thunderbird makes its own); the one in use is enough
            apps = {i: a for i, a in apps.items() if a.get_name() != now.get_name()} | {now.get_id(): now}
        out.append({"kind": kind, "now": now.get_id() if now else "", "name": now.get_name() if now else "",
                    "mixed": now is not None and not all(is_default(now, m) for m in types_of(kind, now)),
                    "apps": sorted(({"v": i, "t": a.get_name()} for i, a in apps.items()), key=lambda x: x["t"].lower())})
    return out


def set_default(kind, app_id):
    app = DesktopAppInfo.new(app_id)
    for m in types_of(kind, app):
        if not is_default(app, m):
            app.set_as_default_for_type(m)


def start(kind):
    """Becomes the default program of this kind, without a file to open"""
    app = Gio.AppInfo.get_default_for_type(KINDS[kind][0], False)
    if not app:
        subprocess.run(["notify-send", "-a", "milkyway-shell", t("Nincs hozzá alapértelmezett program"), t("A Beállításokban, a Programok alatt választhatsz.")], check=False)
        return
    # %u and the like stand for the file, @@ is Flatpak's bracket around it
    cmd = [w.replace("%%", "%") for w in shlex.split(app.get_commandline()) if not (len(w) == 2 and w[0] == "%" and w != "%%") and not w.startswith("@@")]
    if app.get_boolean("Terminal"):
        own = next((x for x in TERMINALS if shutil.which(x)), None)
        if own:
            cmd = [own, *TERMINALS[own], *cmd]
    os.execvp(cmd[0], cmd)


def load(path):
    kf = GLib.KeyFile()
    try:
        kf.load_from_file(path, GLib.KeyFileFlags.KEEP_COMMENTS | GLib.KeyFileFlags.KEEP_TRANSLATIONS)
        return kf if kf.has_group(GROUP) else None
    except GLib.Error:
        return None


def value(kf, key, default=""):
    try:
        return kf.get_locale_string(GROUP, key, None) if key in ("Name", "Comment", "Icon") else kf.get_string(GROUP, key)
    except GLib.Error:
        return default


def flag(kf, key):
    return value(kf, key).strip().lower() == "true"


def for_us(kf):
    here = [d.lower() for d in (os.environ.get("XDG_CURRENT_DESKTOP") or "niri").split(":")]
    only, never = ([d.lower() for d in value(kf, k).split(";") if d] for k in ("OnlyShowIn", "NotShowIn"))
    return not (only and not set(only) & set(here)) and not set(never) & set(here)


def system_file(name):
    return next((p for d in SYSTEM if os.path.isfile(p := os.path.join(d, name))), None)


def autostart():
    names = set()
    for d in [AUTO, *SYSTEM]:
        if os.path.isdir(d):
            names |= {n for n in os.listdir(d) if n.endswith(".desktop")}
    out = []
    for n in names:
        own, sys_path = load(os.path.join(AUTO, n)), system_file(n)
        base = load(sys_path) if sys_path else None
        if not own and (not base or flag(base, "NoDisplay") or flag(base, "Hidden") or not for_us(base)):
            continue                 # parts of the system, or of another desktop
        full = own if own and value(own, "Exec") else base
        if not full:
            continue
        on = not flag(own or base, "Hidden") and value(own or base, "X-GNOME-Autostart-enabled").lower() != "false" and for_us(full)
        out.append({"id": n, "name": value(full, "Name", n), "note": value(full, "Comment"), "on": on, "ours": own is not None and flag(own, MARK)})
    return sorted(out, key=lambda x: x["name"].lower())


def write(kf, name):
    os.makedirs(AUTO, exist_ok=True)
    kf.save_to_file(os.path.join(AUTO, name))


def switch(name, on):
    name = os.path.basename(name)
    path = os.path.join(AUTO, name)
    own, base = load(path), system_file(name)
    if own and not value(own, "Exec"):
        if on and base:
            os.remove(path)          # it did nothing but cover the one of the system
        return
    kf = own or GLib.KeyFile()
    if not own:
        if on:
            return
        kf.set_string(GROUP, "Type", "Application")
        kf.set_string(GROUP, "Name", value(load(base), "Name", name))
    kf.set_boolean(GROUP, "Hidden", not on)
    if on and value(kf, "X-GNOME-Autostart-enabled"):
        kf.set_boolean(GROUP, "X-GNOME-Autostart-enabled", True)
    write(kf, name)


def add(app_id):
    path = DesktopAppInfo.new(app_id).get_filename()
    name = os.path.basename(path)
    if os.path.exists(os.path.join(AUTO, name)):
        switch(name, True)
        return
    kf = load(path)
    if not kf or not value(kf, "Exec"):
        raise ValueError(path)
    for k in ("NoDisplay", "Hidden", "OnlyShowIn", "NotShowIn"):      # those are about menus
        try:
            kf.remove_key(GROUP, k)
        except GLib.Error:
            pass
    kf.set_boolean(GROUP, MARK, True)
    write(kf, name)


def remove(name):
    path = os.path.join(AUTO, os.path.basename(name))
    kf = load(path)
    if kf and flag(kf, MARK):
        os.remove(path)


if __name__ == "__main__":
    a = sys.argv[1:]
    try:
        if a == ["get"]:
            print(json.dumps({"defaults": defaults(), "auto": autostart()}))
        elif a[:1] == ["default"] and len(a) == 3:
            set_default(a[1], a[2])
        elif a[:1] == ["open"] and len(a) == 2:
            start(a[1])
        elif a[:1] == ["auto"] and len(a) == 3:
            switch(a[1], a[2] == "on")
        elif a[:1] == ["add"] and len(a) == 2:
            add(a[1])
        elif a[:1] == ["remove"] and len(a) == 2:
            remove(a[1])
        else:
            sys.exit(__doc__)
    except (GLib.Error, OSError, ValueError, TypeError, KeyError) as e:
        sys.exit(str(e))
