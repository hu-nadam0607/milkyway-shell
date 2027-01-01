#!/usr/bin/env python3
"""Wallpaper helper for milkyway-shell.
  list              all wallpapers as JSON (right away, with whatever is cached)
  warm              fills in missing previews and colours, one JSON line each
  prep <path>       gets a wallpaper ready to be applied, one JSON line
  random [path] [folder]
                    path of a random wallpaper other than the given one
  folders           names of the folders the wallpapers are sorted into
  sweep <path> <ms> updates style.json, then fades the colour of Niri's borders
  accent auto <ms> | accent <#c1> <#c2> <ms>
                    accent from the wallpaper, or a fixed pair
"""
import glob
import hashlib
import json
import math
import os
import random
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import paths
import style as ms

sys.dont_write_bytecode = True
HOME = os.path.expanduser("~")
WP_DIR = os.path.join(HOME, "Pictures/Wallpapers")
THUMBS = os.path.join(HOME, ".cache/milkyway_thumbs")
IMG = (".jpg", ".jpeg", ".png", ".webp")
VID = (".mp4", ".webm", ".mkv")


def is_video(p):
    return p.lower().endswith(VID)


def key(p):
    st = os.stat(p)
    return hashlib.sha1(f"{os.path.realpath(p)}|{st.st_size}|{int(st.st_mtime)}".encode()).hexdigest()[:20]


def files():
    out = []
    for root, dirs, names in os.walk(WP_DIR):
        dirs.sort()
        if root != WP_DIR:
            dirs[:] = []
        out += [os.path.join(root, n) for n in names if n.lower().endswith(IMG + VID)]
    return sorted(out, key=lambda p: os.path.basename(p).lower())


def thumb_path(p):
    return os.path.join(THUMBS, key(p) + ".jpg")


def poster_path(p):
    return os.path.join(THUMBS, key(p) + ".poster.jpg")


def poster(p):
    """Still of a video: the first frame, or the one at two seconds if that is almost black."""
    dst = poster_path(p)
    if os.path.isfile(dst):
        return dst
    from PIL import Image, ImageStat
    os.makedirs(THUMBS, exist_ok=True)
    tmp = f"{dst}.{os.getpid()}.tmp.jpg"
    for at in ("0", "2"):
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-ss", at, "-i", p, "-frames:v", "1", "-vf",
                        "scale={0}:{1}:force_original_aspect_ratio=increase,crop={0}:{1}".format(*paths.screen_size()), "-q:v", "2", tmp],
                       check=False, stdin=subprocess.DEVNULL)
        if os.path.isfile(tmp) and os.path.getsize(tmp):
            os.replace(tmp, dst)
            with Image.open(dst) as im:
                if ImageStat.Stat(im.convert("L").resize((64, 27))).mean[0] > 14:
                    break
    return dst


def entry(p, colors):
    still = poster_path(p) if is_video(p) else p
    t = thumb_path(p)
    c = colors.get(ms.color_key(still)) if os.path.isfile(still) else None
    return {"path": p, "name": os.path.splitext(os.path.basename(p))[0], "video": is_video(p),
            "thumb": t if os.path.isfile(t) else "", "c1": c[0] if c else None, "c2": c[1] if c else None}


def full_of(p, wc):
    return wc.ensure_cached(poster(p) if is_video(p) else p)[0]


def make_thumb(p, wc):
    dst = thumb_path(p)
    if os.path.isfile(dst):
        return
    from PIL import Image, ImageOps
    os.makedirs(THUMBS, exist_ok=True)
    tmp = f"{dst}.{os.getpid()}.tmp.jpg"
    with Image.open(full_of(p, wc)) as im:
        im.draft("RGB", (1024, 432))
        ImageOps.fit(ImageOps.exif_transpose(im).convert("RGB"), (1024, 432)).save(tmp, quality=88)
    os.replace(tmp, dst)


def cmd_list():
    colors = ms.load_json(ms.COLOR_CACHE)
    print(json.dumps([entry(p, colors) for p in files()]))


def cmd_warm():
    os.nice(12)
    import wp_cache as wc
    have = ms.load_json(ms.COLOR_CACHE)
    todo = [e["path"] for e in (entry(p, have) for p in files()) if not e["thumb"] or not e["c1"]]

    def work(p):
        try:
            make_thumb(p, wc)
            return p
        except Exception:
            return None
    with ThreadPoolExecutor(3) as ex:
        for p in ex.map(work, todo):
            if p:   # only one thread writes the colour cache
                try:
                    ms.extract_dominant_pair(poster(p) if is_video(p) else p)
                except Exception:
                    pass
                print(json.dumps(entry(p, ms.load_json(ms.COLOR_CACHE))), flush=True)


def is_light(p, still):
    """Is more than half of the picture light? Counted on a tiny copy, so it takes a few milliseconds."""
    from PIL import Image
    t = thumb_path(p)
    with Image.open(t if os.path.isfile(t) else still) as im:
        im.draft("L", (128, 54))
        h = im.convert("RGB").resize((128, 54)).convert("L").histogram()
    return sum(h[119:]) > sum(h) / 2      # 119 looks halfway between black and white


def cmd_prep(p):
    import wp_cache as wc
    still = poster(p) if is_video(p) else p
    c1, c2 = ms.accents_for(ms.load_style(), still)
    full = full_of(p, wc)
    print(json.dumps({"path": p, "full": full, "video": is_video(p), "c1": c1, "c2": c2, "light": is_light(p, full)}))


def cmd_folders():
    print(json.dumps(sorted({os.path.basename(os.path.dirname(p)) for p in files() if os.path.dirname(p) != WP_DIR})))


def cmd_random(skip="", folder=""):
    every = files()
    # A folder that is gone or empty leaves all of them
    every = [p for p in every if folder and os.path.dirname(p) == os.path.join(WP_DIR, folder)] or every
    pool = [p for p in every if p != skip]
    if pool:
        print(random.SystemRandom().choice(pool))


def cmd_sweep(p, ms_total, fixed=False):
    """fixed: False = leave as is, None = take it from the wallpaper, [c1, c2] = chosen by hand"""
    still = poster(p) if is_video(p) else p
    style = ms.load_style()
    a1, a2 = list(style["accentRgb"]), list(style["accent2Rgb"])
    if fixed is not False:
        style.pop("fixedAccent", None)
        if fixed:
            style["fixedAccent"] = fixed
    ms.set_accents(style, still)
    b1, b2 = style["accentRgb"], style["accent2Rgb"]

    # Only the modules that really have a border colour in them; files are replaced atomically.
    targets = []
    for f in glob.glob(os.path.join(paths.MODULES, "*.kdl")):       # not the user's own files, so neither user.kdl
        with open(f, encoding="utf-8") as h:
            txt = h.read()
        if ms.ACCENT.search(txt) and not os.path.islink(f):
            targets.append((f, txt, os.stat(f).st_mode))

    def paint(h1, h2):
        for f, txt, mode in targets:
            tmp = f + ".sweep.tmp"
            with open(tmp, "w", encoding="utf-8") as h:
                h.write(ms.map_kdl(txt, lambda code: ms.recolor(code, h1, h2)))
            os.chmod(tmp, mode)
            os.replace(tmp, f)
        subprocess.run(["niri", "msg", "action", "load-config-file"], capture_output=True, check=False)

    dur = max(0.05, ms_total / 1000.0)
    t0 = time.monotonic()
    while targets:
        t = (time.monotonic() - t0) / dur
        if t >= 1:
            break
        e = 0.5 - 0.5 * math.cos(math.pi * t)
        paint(*("".join(f"{round(x + (y - x) * e):02X}" for x, y in zip(a, b)) for a, b in ((a1, b1), (a2, b2))))
        time.sleep(0.045)
    ms.sync_accent(style)   # final value, with backup and validation


def cmd_accent(args):
    fixed = None if args[0] == "auto" else [[int(h.lstrip("#")[-6:][i:i + 2], 16) for i in (0, 2, 4)] for h in args[:2]]
    try:   # what is really on screen; style.json may lag behind
        with open(paths.LAST_WALLPAPER, encoding="utf-8") as f:
            p = f.read().strip()
    except OSError:
        p = ""
    cmd_sweep(p if os.path.isfile(p) else ms.load_style()["wallpaper"], float(args[-1]), fixed)


if __name__ == "__main__":
    a = sys.argv[1:] or ["list"]
    if a[0] == "list":
        cmd_list()
    elif a[0] == "warm":
        cmd_warm()
    elif a[0] == "prep":
        cmd_prep(a[1])
    elif a[0] == "random":
        cmd_random(*a[1:3])
    elif a[0] == "folders":
        cmd_folders()
    elif a[0] == "sweep":
        cmd_sweep(a[1], float(a[2]))
    elif a[0] == "accent":
        cmd_accent(a[1:])
