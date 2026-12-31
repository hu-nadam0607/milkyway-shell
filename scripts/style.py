#!/usr/bin/env python3
"""Keeps style.json, the Niri rules and Ghostty in step: opacity, blur and the accents of the wallpaper.
  sync <picture>        its colours become the accents, unless a pair was chosen by hand
  set <opacity> <blur>  opacity 0.15 to 1, blur a radius or "off"
Of Niri's files only those of the shell are touched; a line with "milkyway-ignore" in it stays as it is.
"""
import colorsys
import json
import math
import os
import re
import shutil
import subprocess
import sys

import paths

RULES = os.path.join(paths.MODULES, "rules.kdl")
GHOSTTY = os.path.expanduser("~/.config/ghostty/config")
COLOR_CACHE = os.path.expanduser("~/.cache/milkyway_colors.json")

DEFAULT_STYLE = {
    "opacity": 0.80,
    "blur": True,
    "accent": "#C07BFF",
    "accent2": "#7BA8FF",
    "accentRgb": [192, 123, 255],
    "accent2Rgb": [123, 168, 255],
    "wallpaper": "",
}


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def hsv_to_rgb255(h, s, v):
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, clamp(s, 0.0, 1.0), clamp(v, 0.0, 1.0))
    return [int(round(r * 255)), int(round(g * 255)), int(round(b * 255))]


def rgb_to_hex(rgb):
    return f"#{rgb[0]:02X}{rgb[1]:02X}{rgb[2]:02X}"


def strip_kdl_comment(line):
    out, in_str, i = [], False, 0
    while i < len(line):
        c = line[i]
        if c == '"' and (i == 0 or line[i - 1] != '\\'):
            in_str = not in_str
        if not in_str and c == '/' and i + 1 < len(line) and line[i + 1] == '/':
            break
        out.append(c)
        i += 1
    return "".join(out)


def load_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def save_json(path, data, indent=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=indent)
    os.replace(tmp, path)


def load_style():
    return {**DEFAULT_STYLE, **load_json(paths.STYLE)}


def save_style(style):
    save_json(paths.STYLE, style, indent=2)


# --- Colours of a picture ---
def read_rgb64(path):
    # 1. Pillow
    try:
        from PIL import Image
        im = Image.open(path).convert("RGB").resize((64, 64))
        return im.tobytes()
    except Exception:
        pass

    # 2. ffmpeg
    if shutil.which("ffmpeg"):
        res = subprocess.run(
            ["ffmpeg", "-v", "error", "-i", path, "-vf", "scale=64:64", "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
            capture_output=True,
            check=False,
        )
        if res.returncode == 0 and len(res.stdout) >= 64 * 64 * 3:
            return res.stdout[:64 * 64 * 3]

    # 3. ImageMagick
    for tool in ("magick", "convert"):
        if shutil.which(tool):
            args = [tool, path, "-resize", "64x64!", "-depth", "8", "rgb:-"]
            res = subprocess.run(args, capture_output=True, check=False)
            if res.returncode == 0 and len(res.stdout) >= 64 * 64 * 3:
                return res.stdout[:64 * 64 * 3]

    raise RuntimeError("nothing here can read pictures (Pillow, ffmpeg or ImageMagick)")


def bin_average_hsv(pixels_in_bins):
    w_sum = 0.0
    sin_sum = 0.0
    cos_sum = 0.0
    s_sum = 0.0
    v_sum = 0.0
    for h, s, v, w in pixels_in_bins:
        w_sum += w
        ang = h * 2.0 * math.pi
        sin_sum += w * math.sin(ang)
        cos_sum += w * math.cos(ang)
        s_sum += w * s
        v_sum += w * v
    if w_sum <= 0:
        return None
    hue = (math.atan2(sin_sum, cos_sum) / (2.0 * math.pi)) % 1.0
    return hue, s_sum / w_sum, v_sum / w_sum


def dominant_pair(path):
    raw = read_rgb64(path)
    n_bins = 36
    bin_weights = [0.0] * n_bins
    bin_pixels = [[] for _ in range(n_bins)]

    for idx in range(0, len(raw) - 2, 3):
        r, g, b = raw[idx] / 255.0, raw[idx + 1] / 255.0, raw[idx + 2] / 255.0
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        # Skip dark sky, grey haze and blown-out whites
        if v < 0.14 or s < 0.18 or (v > 0.96 and s < 0.15):
            continue
        w = (s * s) * (0.4 + 0.6 * v)
        bi = int(h * n_bins) % n_bins
        bin_weights[bi] += w
        bin_pixels[bi].append((h, s, v, w))

    best_b = max(range(n_bins), key=lambda i: bin_weights[i])
    best_w = bin_weights[best_b]

    if best_w <= 0.01:
        # Black and white wallpaper: plain silver
        return [200, 210, 224], [145, 160, 184]

    def gather(center):
        pts = []
        for d in (-1, 0, 1):
            pts.extend(bin_pixels[(center + d) % n_bins])
        return pts

    h1, s1, v1 = bin_average_hsv(gather(best_b))
    c1 = hsv_to_rgb255(h1, clamp(s1, 0.50, 0.85), clamp(v1, 0.80, 0.96))

    # Second dominant colour, at least 40 degrees away
    sec_candidates = [
        i for i in range(n_bins)
        if min(abs(i - best_b), n_bins - abs(i - best_b)) >= 4
    ]
    sec_b = max(sec_candidates, key=lambda i: bin_weights[i])
    if bin_weights[sec_b] >= best_w * 0.28:
        h2, s2, v2 = bin_average_hsv(gather(sec_b))
        c2 = hsv_to_rgb255(h2, clamp(s2, 0.48, 0.85), clamp(v2, 0.78, 0.96))
    else:
        c2 = hsv_to_rgb255((h1 + 32.0 / 360.0) % 1.0, clamp(s1 * 0.95, 0.45, 0.82), clamp(v1, 0.78, 0.94))

    return c1, c2


def color_key(path):
    st = os.stat(path)
    return f"{os.path.abspath(path)}|{st.st_mtime_ns}|{st.st_size}"


def is_pair(c):
    return isinstance(c, list) and len(c) == 2 and all(isinstance(x, list) and len(x) == 3 for x in c)


def extract_dominant_pair(path):
    """The two main colours; remembered, because counting them takes a moment"""
    key, cache = color_key(path), load_json(COLOR_CACHE)
    if not is_pair(cache.get(key)):
        cache[key] = [list(c) for c in dominant_pair(path)]
        save_json(COLOR_CACHE, cache)
    return tuple(cache[key])


def accents_for(style, path):
    """The pair chosen by hand (fixedAccent), otherwise the colours of the wallpaper."""
    fixed = style.get("fixedAccent")
    return tuple(fixed) if is_pair(fixed) else extract_dominant_pair(path)


def set_accents(style, wallpaper):
    c1, c2 = accents_for(style, wallpaper)
    style.update({"wallpaper": wallpaper, "accentRgb": list(c1), "accent2Rgb": list(c2), "accent": rgb_to_hex(c1), "accent2": rgb_to_hex(c2)})
    save_style(style)


# --- Handing them on ---
# The accent in the Niri config: active-color, and the plain color of the window glow. Not inactive-color.
ACCENT = re.compile(r'((?<![-\w])(?:active-)?color\s+"#)[0-9a-fA-F]{6}')
FROM = re.compile(r'(\bfrom\s*=\s*"#)[0-9a-fA-F]{6}')
TO = re.compile(r'(\bto\s*=\s*"#)[0-9a-fA-F]{6}')


def recolor(code, hex1, hex2):
    code = ACCENT.sub(rf"\g<1>{hex1}", code)
    if "active-gradient" in code:
        code = TO.sub(rf"\g<1>{hex2}", FROM.sub(rf"\g<1>{hex1}", code))
    return code


def map_kdl(text, change):
    """The text with change() applied to every line, but not to comments"""
    out = []
    for line in text.splitlines(keepends=True):
        code = strip_kdl_comment(line)
        out.append(line if "milkyway-ignore" in line else change(code) + line[len(code):])
    return "".join(out)


def rewrite(path, change, check=()):
    """Saves what change() makes of the file if it differs; if the command "check" refuses it, the earlier one comes back"""
    try:
        with open(path, encoding="utf-8") as f:
            old = f.read()
    except FileNotFoundError:
        return False
    new = change(old)
    if new == old:
        return False
    backup = path + ".sync.bak"
    shutil.copy2(path, backup)
    with open(path, "w", encoding="utf-8") as f:
        f.write(new)
    if check and shutil.which(check[0]):
        res = subprocess.run(check, capture_output=True, text=True, check=False)
        if res.returncode:
            shutil.copy2(backup, path)
            print(f"{' '.join(check)} refused {path}, put back: {res.stderr.strip()}", file=sys.stderr)
            return False
    return True


def rewrite_kdl(path, change):
    return rewrite(path, lambda text: map_kdl(text, change), ["niri", "validate"])


def sync_accent(style):
    hex1, hex2 = style["accent"].lstrip("#"), style["accent2"].lstrip("#")
    names = sorted(n for n in os.listdir(paths.MODULES) if n.endswith(".kdl")) if os.path.isdir(paths.MODULES) else []
    changed = [rewrite_kdl(os.path.join(paths.MODULES, n), lambda code: recolor(code, hex1, hex2)) for n in names]
    if any(changed):
        subprocess.run(["niri", "msg", "action", "load-config-file"], capture_output=True, check=False)


def sync_glass(opacity, blur):
    """Changes the settings that are there already, and adds none"""
    on = "true" if blur else "false"

    def rules(code):
        code = re.sub(r"(\bopacity\s+)[0-9]+(?:\.[0-9]+)?", rf"\g<1>{opacity}", code)
        code = re.sub(r"(\bblur\s+)(?:true|false)\b", rf"\g<1>{on}", code)
        return re.sub(r"((?<![-\w])radius\s+)[0-9]+", rf"\g<1>{blur:d}", code) if blur else code

    def ghostty(text):
        text = re.sub(r"(?m)^(\s*background-opacity\s*=\s*)[0-9]+(?:\.[0-9]+)?", rf"\g<1>{opacity:.2f}", text)
        text = re.sub(r"(?m)^(\s*background-blur\s*=\s*)(?:true|false)", rf"\g<1>{on}", text)
        return re.sub(r"(?m)^(\s*background-blur\s*=\s*)[0-9]+", rf"\g<1>{blur:d}", text)

    rewrite_kdl(RULES, rules)
    rewrite(GHOSTTY, ghostty)


def main(args):
    style = load_style()
    if args[:1] == ["sync"] and len(args) == 2:
        if os.path.isfile(args[1]):
            set_accents(style, args[1])
            sync_accent(style)
        elif not os.path.exists(paths.STYLE):
            save_style(style)
    elif args[:1] == ["set"] and len(args) == 3:
        opacity = round(clamp(float(args[1]), 0.15, 1.0), 2)
        blur = 0 if args[2] == "off" else max(0, int(args[2]))
        style.update({"opacity": opacity, "blur": blur or False})
        save_style(style)
        sync_glass(opacity, blur)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
