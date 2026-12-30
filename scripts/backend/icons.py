"""The milkyway icon theme: folders with an orbit, and every installed program as a planet.

The picture of a program is the one Papirus has, or its own; below 28 pixels it stands alone, as the ring would only take room.
Everything that isn't drawn here comes from Papirus (or whatever theme was in use before).
"""
import base64
import configparser
import glob
import hashlib
import json
import math
import os
import re

HOME = os.path.expanduser("~")
DATA = os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local/share")
STATE = os.path.join(HOME, ".local/state/milkyway-shell")
ICONS = os.path.join(DATA, "icons")
SHARES = [DATA, os.path.join(DATA, "flatpak/exports/share"), "/var/lib/flatpak/exports/share", "/usr/local/share", "/usr/share"]
PAPIRUS = "/usr/share/icons/Papirus"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# sign: names of the folders that carry it. "-open" is added to each; the rest of Papirus' folders get the star.
FOLDERS = {
    "home": "user-home folder-home folder_home folder_home2 gnome-home", "download": "folder-download folder-downloads", "desktop": "user-desktop folder-desktop desktop",
    "document": "folder-documents folder-text folder-txt folder_wordprocessing", "picture": "folder-pictures folder-picture folder-images folder-image folder-photo folder-photos",
    "music": "folder-music folder-sound library-music", "video": "folder-videos folder-video folder-videocamera", "game": "folder-games", "steam": "folder-steam",
    "code": "folder-code folder-development folder-projects folder-html", "script": "folder-script", "git": "folder-git folder-github folder-gitlab repository",
    "network": "folder-network folder-remote network network-workgroup gtk-network knetattach folder-visiting", "share": "folder-publicshare folder-public",
    "cloud": "folder-cloud folder-nextcloud folder-owncloud folder-onedrive folder-dropbox folder-gdrive folder-google-drive folder-mega folder-pcloud folder-meocloud folder-yandex-disk",
    "template": "folder-templates", "lock": "folder-locked folder-encrypted folder-private", "unlock": "folder-unlocked folder-decrypted", "mail": "folder-mail folder-mail-cloud",
    "clock": "folder-recent folder-temp", "book": "folder-books", "bookmark": "folder-bookmark folder-bookmarks user-bookmarks", "star": "folder-favorites", "camera": "folder-camera",
    "linux": "folder-linux folder-root", "android": "folder-android", "apple": "folder-apple", "docker": "folder-docker", "java": "folder-java", "archive": "folder-tar", "sync": "folder-sync folder-syncthing",
    "wifi": "folder-wifi", "disc": "folder-cd", "cog": "folder-systemd", "print": "folder-print", "wine": "folder-wine", "people": "folder-image-people", "app": "folder-applications",
    "note": "folder-notes folder-obsidian", "backup": "folder-backup", "box": "folder-snap folder-vbox folder-vmware folder-torrent", "alert": "folder-important",
    "": "folder inode-directory gtk-directory folder-open folder_open folder-drag-accept stock_folder stock_open folder-activities folder-gnome folder-kde folder-arduino folder_man",
}
TRASH = "user-trash user-trash-full trashcan_empty trashcan_full"
INDEX = """[Icon Theme]
Name={name}
Comment=Made by milkyway-shell (scripts/backend/icons.py) in the colours of the wallpaper
Inherits={parent}hicolor
Example=folder
Directories=big/apps,small/apps,big/places,small/places

[big/apps]
Size=64
MinSize=28
MaxSize=512
Type=Scalable
Context=Applications

[small/apps]
Size=22
MinSize=8
MaxSize=27
Type=Scalable
Context=Applications

[big/places]
Size=64
MinSize=28
MaxSize=512
Type=Scalable
Context=Places

[small/places]
Size=22
MinSize=8
MaxSize=27
Type=Scalable
Context=Places
"""


def on_circle(r, a):
    return f"{32 + r * math.cos(math.radians(a)):.2f} {32 + r * math.sin(math.radians(a)):.2f}"


def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="64" height="64" viewBox="0 0 64 64">{body}</svg>\n'.encode()


def look(p):
    """What the drawings are made of, by day and by night"""
    day = p["light"]
    return {"c1": p["accent"], "c2": p["accent2"], "sign": "#17243F" if day else "#FFFFFF", "moon": "#17243F" if day else "#FFFFFF",
            "body": ("#FFFFFF", "#F1F5FA", "#D9E2EE") if day else ("#253246", "#121A28", "#080D16")}


def planet(k, name):
    """The disc with its orbit; components/AppIcon.qml draws the same one"""
    a = sum(map(ord, name)) * 47 % 360
    return (f'<defs><radialGradient id="mwDisc" cx=".38" cy=".3" r=".85"><stop offset="0" stop-color="{k["body"][0]}"/><stop offset=".6" stop-color="{k["body"][1]}"/>'
            f'<stop offset="1" stop-color="{k["body"][2]}"/></radialGradient></defs><circle cx="32" cy="32" r="29" fill="url(#mwDisc)"/>'
            f'<circle cx="32" cy="32" r="29" fill="none" stroke="{k["c1"]}" stroke-opacity=".3" stroke-width="1.5"/>'
            f'<path d="M{on_circle(29, a - 230)}A29 29 0 1 1 {on_circle(29, a)}" fill="none" stroke="{k["c1"]}" stroke-width="2.1" stroke-linecap="round"/>'
            f'<circle cx="{on_circle(29, a).split()[0]}" cy="{on_circle(29, a).split()[1]}" r="2.6" fill="{k["moon"]}"/>')


def sign(path, x, y, r, colour):
    return f'<path transform="translate({x} {y}) scale({r})" fill="{colour}" d="{path}"/>'


def folder(k, path):
    front = k["body"][0], k["body"][1]
    return svg(
        f'<defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{k["c1"]}"/><stop offset="1" stop-color="{k["c2"]}"/></linearGradient>'
        f'<linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{front[0]}"/><stop offset="1" stop-color="{front[1]}"/></linearGradient></defs>'
        '<path fill="url(#a)" d="M4 14.5Q4 9 9.5 9H22Q25 9 27 11.4L29.4 14H54.5Q60 14 60 19.5V40H4Z"/>'
        '<rect x="3.7" y="20.7" width="56.6" height="34.6" rx="5.9" fill="url(#b)" stroke="url(#a)" stroke-width="1.6"/>'
        f'<circle cx="32" cy="38" r="12.4" fill="none" stroke="{k["c1"]}" stroke-opacity=".3" stroke-width="1.2"/>'
        f'<path d="M21.6 44.7A12.4 12.4 0 1 1 42.7 31.8" fill="none" stroke="{k["c1"]}" stroke-width="1.7" stroke-linecap="round"/>'
        f'<circle cx="42.7" cy="31.8" r="2" fill="{k["moon"]}"/>' + sign(path, 32, 38, 6.2, k["sign"]))


def small_folder(k, path, ink):
    return svg(
        f'<defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{k["c1"]}"/><stop offset="1" stop-color="{k["c2"]}"/></linearGradient></defs>'
        '<path fill="url(#a)" fill-opacity=".7" d="M3 14Q3 8 9 8H22Q25 8 27 10.6L29.4 14H55Q61 14 61 20V40H3Z"/>'
        '<rect x="3" y="19" width="58" height="38" rx="6" fill="url(#a)"/>' + (sign(path, 32, 38, 13, ink) if path else ""))


STAR = "M0 -1Q.13 -.13 1 0Q.13 .13 0 1Q-.13 .13 -1 0Q-.13 -.13 0 -1Z"


def picture(path):
    """The picture of a program, scaled into the middle of the disc"""
    with open(path, "rb") as f:
        raw = f.read()
    kind = "svg+xml" if path.endswith(".svg") else "png"
    if kind != "png":
        text = raw.decode("utf-8", "replace")
        m = re.search(r"<svg\b([^>]*)>(.*)</svg>", text, re.S)
        box = m and (re.search(r'\bviewBox\s*=\s*["\']([^"\']+)', m[1]))
        num = m and [re.search(rf'\b{n}\s*=\s*["\']([\d.]+)(?:px)?["\']', m[1]) for n in ("width", "height")]
        size = [float(x) for x in re.split(r"[\s,]+", box[1].strip())] if box else [0, 0, float(num[0][1]), float(num[1][1])] if m and all(num) else None
        if size and len(size) == 4 and min(size[2:]) > 0 and "<!ENTITY" not in text and "<style" not in text:
            # Put in as it is, for not every program can show a drawing within a drawing
            k = 38 / max(size[2:])
            rest = re.sub(r'\s(?:width|height|viewBox|version|id|x|y|preserveAspectRatio|xmlns|enable-background|xml:space)\s*=\s*("[^"]*"|\'[^\']*\')', "", " " + m[1]).rstrip("/ ")
            return (f'<g transform="translate({32 - size[2] * k / 2:.3f} {32 - size[3] * k / 2:.3f}) scale({k:.5f}) translate({-size[0]:g} {-size[1]:g})">'
                    f"<g{rest}>{m[2]}</g></g>")
    data = base64.b64encode(raw).decode()
    return f'<image x="13" y="13" width="38" height="38" xlink:href="data:image/{kind};base64,{data}"/>'


def programs():
    """name of the icon: where its picture is"""
    names = set()
    for d in SHARES:
        for f in glob.glob(os.path.join(d, "applications/**/*.desktop"), recursive=True):
            ini = configparser.RawConfigParser(strict=False, delimiters=("=",))
            try:
                ini.read(f, encoding="utf-8")
                name = ini.get("Desktop Entry", "Icon", fallback="").strip()
            except (configparser.Error, UnicodeDecodeError, OSError):
                continue
            if name and "/" not in name and not name.endswith("-symbolic"):
                names.add(re.sub(r"\.(png|svg|xpm)$", "", name))
    found = {}
    for n in sorted(names):
        tries = [f"{PAPIRUS}/64x64/{c}/{n}.svg" for c in ("apps", "devices", "categories", "places")]
        for d in SHARES:
            tries += [os.path.join(d, f"icons/hicolor/{s}/apps/{n}.{e}") for s, e in (("scalable", "svg"), ("128x128", "png"), ("256x256", "png"), ("512x512", "png"), ("96x96", "png"), ("64x64", "png"), ("48x48", "png"), ("32x32", "png"))]
            tries += [os.path.join(d, f"pixmaps/{n}.{e}") for e in ("svg", "png")]
        path = next((os.path.realpath(t) for t in tries if os.path.exists(t)), None)
        if path:
            found[n] = path
    return found


def stamp(p, apps):
    """Changes when the theme has to be drawn again"""
    with open(__file__, "rb") as f:
        return hashlib.sha1(f.read() + repr((p["light"], p["accent"], p["accent2"], sorted(apps.items()))).encode()).hexdigest()


def build(p, name, parent, apps, write):
    """Draws the theme into a folder of this name"""
    base = os.path.join(ICONS, name)
    with open(os.path.join(ROOT, "themes/icons/glyphs.json"), encoding="utf-8") as f:
        signs = json.load(f)
    k, files, links = look(p), {}, {}
    for s, names in FOLDERS.items():
        big, small = folder(k, signs.get(s, STAR)), small_folder(k, signs.get(s), p["ink"])
        first = names.split()[0]
        files[f"big/places/{first}.svg"], files[f"small/places/{first}.svg"] = big, small
        for n in [x for n in names.split() for x in (n, n + "-open")]:
            for d in ("big", "small"):
                if f"{d}/places/{n}.svg" not in files:
                    links[f"{d}/places/{n}.svg"] = first + ".svg"
    bin_ = planet(k, "user-trash") + sign(signs["trash"], 32, 32, 14, k["sign"])
    for n in TRASH.split():
        files[f"big/places/{n}.svg"] = svg(bin_)
        files[f"small/places/{n}.svg"] = svg(sign(signs["trash"], 32, 32, 28, k["c1"]))
    for n, path in apps.items():
        try:
            files[f"big/apps/{n}.svg"] = svg(planet(k, n) + picture(path))
        except (OSError, ValueError):
            continue
        links[f"small/apps/{n}{os.path.splitext(path)[1]}"] = path
    files["index.theme"] = INDEX.format(name=name, parent=parent + "," if parent else "").encode()
    for rel, data in files.items():
        full = os.path.join(base, rel)
        if os.path.islink(full):
            os.unlink(full)
        write(full, data)
    for rel, to in links.items():
        full = os.path.join(base, rel)
        if not (os.path.islink(full) and os.readlink(full) == to):
            os.makedirs(os.path.dirname(full), exist_ok=True)
            if os.path.lexists(full):
                os.unlink(full)
            os.symlink(to, full)
    # Programs that are gone
    for d in ("big/apps", "small/apps"):
        for f in os.listdir(os.path.join(base, d)):
            if f"{d}/{f}" not in files and f"{d}/{f}" not in links:
                os.unlink(os.path.join(base, d, f))
    write(os.path.join(base, "stamp"), stamp(p, apps).encode())
