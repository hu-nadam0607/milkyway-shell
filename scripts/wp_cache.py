#!/usr/bin/env python3
"""Copies of the wallpapers at the size of the screen, so they load fast and take little memory."""
import hashlib
import json
import os
import shutil
import subprocess
import sys

import paths

WALLPAPER_DIR = os.path.expanduser("~/Pictures/Wallpapers")
TARGET_W, TARGET_H = paths.screen_size()
CACHE_DIR = os.path.expanduser(f"~/.cache/milkyway_wp_{TARGET_W}x{TARGET_H}")
MAX_PASSTHROUGH_BYTES = 2_500_000
JPEG_QUALITY = 93
IMG_EXTS = (".jpg", ".jpeg", ".png", ".webp")


def atomic_write_text(path: str, content: str):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = f"{path}.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(content)
    os.replace(tmp, path)


def cache_key(real_path: str):
    st = os.stat(real_path)
    raw = f"{real_path}|{st.st_size}|{int(st.st_mtime)}|{TARGET_W}x{TARGET_H}"
    return hashlib.sha1(raw.encode("utf-8")).hexdigest()[:20], st.st_size


def get_image_size(path: str):
    # 1. Pillow (respects EXIF orientation, doesn't decode the pixels)
    try:
        from PIL import Image
        with Image.open(path) as im:
            w, h = im.size
            try:
                orient = im.getexif().get(274, 1)
                if orient in (5, 6, 7, 8):
                    w, h = h, w
            except Exception:
                pass
            return w, h
    except Exception:
        pass

    # 2. ImageMagick identify
    for cmd in (["magick", "identify"], ["identify"]):
        if shutil.which(cmd[0]):
            res = subprocess.run(
                cmd + ["-auto-orient", "-format", "%w %h", path + "[0]"],
                capture_output=True, text=True, check=False
            )
            if res.returncode == 0:
                parts = res.stdout.strip().split()
                if len(parts) == 2 and parts[0].isdigit() and parts[1].isdigit():
                    return int(parts[0]), int(parts[1])

    # 3. ffprobe
    if shutil.which("ffprobe"):
        res = subprocess.run(
            ["ffprobe", "-v", "error", "-select_streams", "v:0",
             "-show_entries", "stream=width,height:stream_side_data=rotation",
             "-of", "json", path],
            capture_output=True, text=True, check=False
        )
        if res.returncode == 0:
            try:
                streams = json.loads(res.stdout).get("streams", [])
                if streams:
                    s = streams[0]
                    w, h = int(s["width"]), int(s["height"])
                    for sd in s.get("side_data_list", []):
                        rot = abs(int(round(float(sd.get("rotation", 0)))))
                        if rot in (90, 270):
                            w, h = h, w
                    return w, h
            except Exception:
                pass

    return None, None


def render_cached(real_path: str, tmp_jpg: str) -> bool:
    # 1. Pillow
    try:
        from PIL import Image, ImageOps
        with Image.open(real_path) as im:
            im = ImageOps.exif_transpose(im)
            if im.mode in ("RGBA", "LA") or (im.mode == "P" and "transparency" in im.info):
                rgba = im.convert("RGBA")
                bg = Image.new("RGB", rgba.size, (0, 0, 0))
                bg.paste(rgba, mask=rgba.split()[3])
                im = bg
            elif im.mode != "RGB":
                im = im.convert("RGB")
            resample = getattr(Image, "Resampling", Image).LANCZOS
            out = ImageOps.fit(im, (TARGET_W, TARGET_H), method=resample, centering=(0.5, 0.5))
            out.save(tmp_jpg, format="JPEG", quality=JPEG_QUALITY)
        return os.path.isfile(tmp_jpg) and os.path.getsize(tmp_jpg) > 0
    except Exception:
        pass

    # 2. ImageMagick
    for tool in ("magick", "convert"):
        if shutil.which(tool):
            res = subprocess.run(
                [tool, real_path + "[0]", "-auto-orient",
                 "-background", "black", "-alpha", "remove", "-alpha", "off",
                 "-resize", f"{TARGET_W}x{TARGET_H}^",
                 "-gravity", "center",
                 "-extent", f"{TARGET_W}x{TARGET_H}",
                 "-quality", str(JPEG_QUALITY), tmp_jpg],
                capture_output=True, check=False
            )
            if res.returncode == 0 and os.path.isfile(tmp_jpg) and os.path.getsize(tmp_jpg) > 0:
                return True

    # 3. ffmpeg
    if shutil.which("ffmpeg"):
        vf = f"scale={TARGET_W}:{TARGET_H}:force_original_aspect_ratio=increase,crop={TARGET_W}:{TARGET_H}"
        res = subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", real_path,
             "-vf", vf, "-frames:v", "1", "-q:v", "2", tmp_jpg],
            capture_output=True, check=False
        )
        if res.returncode == 0 and os.path.isfile(tmp_jpg) and os.path.getsize(tmp_jpg) > 0:
            return True

    return False


def ensure_cached(path: str):
    if not path or not os.path.isfile(path):
        return path, "missing"
    real_path = os.path.realpath(path)
    if real_path.startswith(os.path.realpath(CACHE_DIR) + os.sep):
        return real_path, "self"
    if not real_path.lower().endswith(IMG_EXTS):
        return real_path, "nonimg"

    os.makedirs(CACHE_DIR, exist_ok=True)
    key, size = cache_key(real_path)
    dst = os.path.join(CACHE_DIR, f"{key}.jpg")
    src_file = dst + ".src"
    orig_marker = os.path.join(CACHE_DIR, f"{key}.orig")

    if os.path.isfile(dst) and os.path.getsize(dst) > 0:
        if not os.path.isfile(src_file):
            atomic_write_text(src_file, real_path + "\n")
        return dst, "hit"

    if os.path.isfile(orig_marker):
        return real_path, "skip"

    w, h = get_image_size(real_path)
    if w is not None and h is not None:
        if w <= TARGET_W and h <= TARGET_H and size <= MAX_PASSTHROUGH_BYTES:
            atomic_write_text(orig_marker, real_path + "\n")
            return real_path, "skip"
    elif size <= MAX_PASSTHROUGH_BYTES:
        atomic_write_text(orig_marker, real_path + "\n")
        return real_path, "skip"

    tmp_jpg = f"{dst}.{os.getpid()}.tmp.jpg"
    try:
        if render_cached(real_path, tmp_jpg):
            os.replace(tmp_jpg, dst)
            atomic_write_text(src_file, real_path + "\n")
            return dst, "created"
    finally:
        if os.path.exists(tmp_jpg):
            try:
                os.remove(tmp_jpg)
            except OSError:
                pass

    return real_path, "fail"


def list_wallpapers(base_dir: str):
    found = []
    base = os.path.abspath(base_dir)
    if not os.path.isdir(base):
        return found
    for root, dirs, files in os.walk(base):
        rel = os.path.relpath(root, base)
        depth = 0 if rel == "." else rel.count(os.sep) + 1
        if depth >= 1:
            dirs[:] = []
        else:
            dirs.sort()
        for fn in sorted(files):
            if fn.lower().endswith(IMG_EXTS):
                found.append(os.path.join(root, fn))
    return found


def main():
    args = sys.argv[1:]
    cmd = args[0] if args else "warm"

    if cmd == "get" and len(args) > 1:
        out_path, _ = ensure_cached(args[1])
        print(out_path)
        return

    if cmd == "warm":
        base = args[1] if len(args) > 1 else WALLPAPER_DIR
        files = list_wallpapers(base)
        stats = {"created": 0, "hit": 0, "skip": 0, "fail": 0}
        for p in files:
            out, status = ensure_cached(p)
            if status in stats:
                stats[status] += 1
            if status == "created":
                orig_mb = os.path.getsize(p) / (1024 * 1024)
                new_mb = os.path.getsize(out) / (1024 * 1024)
                print(f"  CACHE: {orig_mb:5.2f} MB -> {new_mb:4.2f} MB | {os.path.basename(p)}")
            elif status == "fail":
                print(f"  HIBA:  nem sikerült átméretezni: {p}", file=sys.stderr)
        print(f"Kész ({len(files)} kép): új={stats['created']}, meglévő={stats['hit']}, kihagyva={stats['skip']}, hiba={stats['fail']}")
        return

    print("Használat: wp_cache.py {get <kep>|warm [mappa]}", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
