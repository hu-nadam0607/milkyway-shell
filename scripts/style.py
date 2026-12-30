#!/usr/bin/env python3
"""Keeps style.json, the Niri rules and Ghostty in step: opacity, blur and the accents of the wallpaper."""
import colorsys
import json
import math
import os
import re
import shlex
import shutil
import subprocess
import sys

import paths

STYLE_PATH = paths.STYLE
RULES_PATH = os.path.expanduser("~/.config/niri/modules/rules.kdl")
GHOSTTY_PATH = os.path.expanduser("~/.config/ghostty/config")
CACHE_WP = os.path.expanduser("~/.cache/milkyway_wallpaper")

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


def strip_kdl_comment(line: str) -> str:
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


def load_style():
    if os.path.isfile(STYLE_PATH):
        try:
            with open(STYLE_PATH, "r", encoding="utf-8") as f:
                data = json.load(f)
            merged = dict(DEFAULT_STYLE)
            merged.update(data)
            return merged
        except Exception:
            pass
    return dict(DEFAULT_STYLE)


def save_style(style):
    os.makedirs(paths.CONFIG, exist_ok=True)
    tmp = STYLE_PATH + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(style, f, indent=2)
    os.replace(tmp, STYLE_PATH)


def detect_opacity_from_kdl():
    if not os.path.isfile(RULES_PATH):
        return None
    vals = []
    with open(RULES_PATH, "r", encoding="utf-8") as f:
        for line in f:
            code = strip_kdl_comment(line)
            m = re.search(r'\bopacity\s+([0-9]+(?:\.[0-9]+)?)', code)
            if m:
                v = float(m.group(1))
                if 0.1 <= v < 1.0:
                    vals.append(v)
    return vals[0] if vals else None


def detect_wallpaper():
    for cmd in (["awww", "query"], ["swww", "query"]):
        if shutil.which(cmd[0]):
            res = subprocess.run(cmd, capture_output=True, text=True, check=False)
            if res.returncode == 0:
                m = re.search(r'image:\s*(.+)$', res.stdout, flags=re.M)
                if m:
                    p = m.group(1).strip()
                    if os.path.isfile(p):
                        return p

    try:
        res = subprocess.run(["pgrep", "-af", "swaybg"], capture_output=True, text=True, check=False)
        for line in res.stdout.splitlines():
            parts = shlex.split(line)
            for i, tok in enumerate(parts):
                if tok == "-i" and i + 1 < len(parts) and os.path.isfile(parts[i + 1]):
                    return parts[i + 1]
    except Exception:
        pass

    if os.path.isfile(CACHE_WP):
        with open(CACHE_WP, "r", encoding="utf-8") as f:
            p = f.read().strip()
        if os.path.isfile(p):
            return p

    return ""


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

    raise RuntimeError("Nincs elérhető képolvasó (Pillow, ffmpeg vagy ImageMagick).")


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


def extract_dominant_pair(path):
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


# The accent in the Niri config: active-color, and the plain color of the window glow. Not inactive-color.
ACCENT = re.compile(r'((?<![-\w])(?:active-)?color\s+"#)[0-9a-fA-F]{6}')


def sync_apps_accent(accent_hex: str, accent2_hex: str = None):
    hex1 = accent_hex.lstrip("#").upper()
    hex2 = (accent2_hex or accent_hex).lstrip("#").upper()
    if len(hex1) != 6:
        return []
    if len(hex2) != 6:
        hex2 = hex1
    niri_dir = os.path.expanduser("~/.config/niri")
    targets = []
    if os.path.isfile(RULES_PATH):
        targets.append(RULES_PATH)
    if os.path.isdir(niri_dir):
        for root, _, files in os.walk(niri_dir):
            for fn in sorted(files):
                if fn.endswith(".kdl"):
                    p = os.path.join(root, fn)
                    if p not in targets:
                        targets.append(p)
    pat_grad_from = re.compile(r'(\bfrom\s*=\s*"#)([0-9a-fA-F]{6})([0-9a-fA-F]{2})?(")')
    pat_grad_to = re.compile(r'(\bto\s*=\s*"#)([0-9a-fA-F]{6})([0-9a-fA-F]{2})?(")')
    updated = []
    for p in targets:
        with open(p, "r", encoding="utf-8") as f:
            orig = f.read()
        changed = False
        new_lines = []
        for ln in orig.splitlines(keepends=True):
            if "milkyway-ignore" in ln:
                new_lines.append(ln)
                continue
            code = strip_kdl_comment(ln)
            comment = ln[len(code):]
            nc = code
            nc, n1 = ACCENT.subn(rf"\g<1>{hex1}", nc)
            n2 = n3 = 0
            if "active-gradient" in nc:
                nc, n2 = pat_grad_from.subn(lambda m: f"{m.group(1)}{hex1}{m.group(3) or ''}{m.group(4)}", nc)
                nc, n3 = pat_grad_to.subn(lambda m: f"{m.group(1)}{hex2}{m.group(3) or ''}{m.group(4)}", nc)
            if n1 or n2 or n3:
                changed = True
            new_lines.append(nc + comment)
        if not changed:
            continue
        bak = p + ".sync.bak"
        shutil.copy2(p, bak)
        with open(p, "w", encoding="utf-8") as f:
            f.writelines(new_lines)
        if shutil.which("niri"):
            val = subprocess.run(["niri", "validate"], capture_output=True, text=True, check=False)
            if val.returncode != 0:
                shutil.copy2(bak, p)
                print(f"HIBA: niri validate elhasalt ({p}), visszaállítva: {val.stderr.strip()}", file=sys.stderr)
                continue
        updated.append(os.path.relpath(p, niri_dir) if p.startswith(niri_dir) else os.path.basename(p))
    if updated and shutil.which("niri"):
        subprocess.run(["niri", "msg", "action", "load-config-file"], capture_output=True, check=False)
    return updated


def sync_apps_opacity(opacity: float):
    updated = []
    if os.path.isfile(RULES_PATH):
        with open(RULES_PATH, "r", encoding="utf-8") as f:
            orig = f.read()
        lines = orig.splitlines(keepends=True)
        changed = False
        new_lines = []
        for ln in lines:
            if "milkyway-ignore" in ln:
                new_lines.append(ln)
                continue
            code = strip_kdl_comment(ln)
            comment = ln[len(code):]
            m = re.search(r'(\bopacity\s+)([0-9]+(?:\.[0-9]+)?)', code)
            if m:
                new_val = f"{opacity:.2f}".rstrip("0").rstrip(".")
                if new_val in ("", "0"):
                    new_val = "0.0"
                code = code[:m.start(2)] + new_val + code[m.end(2):]
                changed = True
            new_lines.append(code + comment)
        if changed:
            bak = RULES_PATH + ".sync.bak"
            shutil.copy2(RULES_PATH, bak)
            with open(RULES_PATH, "w", encoding="utf-8") as f:
                f.writelines(new_lines)
            if shutil.which("niri"):
                val = subprocess.run(["niri", "validate"], capture_output=True, text=True, check=False)
                if val.returncode != 0:
                    shutil.copy2(bak, RULES_PATH)
                    print("HIBA: niri validate elhasalt, rules.kdl visszaállítva:", val.stderr.strip(), file=sys.stderr)
                else:
                    updated.append("rules.kdl")
            else:
                updated.append("rules.kdl")

    if os.path.isfile(GHOSTTY_PATH):
        with open(GHOSTTY_PATH, "r", encoding="utf-8") as f:
            gorig = f.read()
        gnew, cnt = re.subn(
            r'^(\s*background-opacity\s*=\s*)([0-9]+(?:\.[0-9]+)?)',
            rf'\g<1>{opacity:.2f}',
            gorig,
            flags=re.M,
        )
        if cnt:
            shutil.copy2(GHOSTTY_PATH, GHOSTTY_PATH + ".sync.bak")
            with open(GHOSTTY_PATH, "w", encoding="utf-8") as f:
                f.write(gnew)
            updated.append("ghostty")

    return updated


def sync_apps_blur(raw_blur):
    # Only touch rules.kdl and the Ghostty config if they already have a blur setting
    updated = []
    if isinstance(raw_blur, bool):
        b_bool = raw_blur
        b_num = None
    else:
        b_num = int(raw_blur)
        b_bool = b_num > 0

    if os.path.isfile(RULES_PATH):
        with open(RULES_PATH, "r", encoding="utf-8") as f:
            orig = f.read()
        changed = False
        new_lines = []
        for ln in orig.splitlines(keepends=True):
            if "milkyway-ignore" in ln:
                new_lines.append(ln)
                continue
            code = strip_kdl_comment(ln)
            comment = ln[len(code):]
            if re.search(r'\bblur\s+(true|false)\b', code):
                code = re.sub(r'(\bblur\s+)(true|false)\b', rf'\g<1>{"true" if b_bool else "false"}', code)
                changed = True
            elif b_num is not None and re.search(r'(?<![-\w])radius\s+[0-9]+', code):
                code = re.sub(r'((?<![-\w])radius\s+)[0-9]+', rf'\g<1>{b_num}', code)
                changed = True
            new_lines.append(code + comment)
        if changed:
            bak = RULES_PATH + ".sync.bak"
            shutil.copy2(RULES_PATH, bak)
            with open(RULES_PATH, "w", encoding="utf-8") as f:
                f.writelines(new_lines)
            if shutil.which("niri"):
                val = subprocess.run(["niri", "validate"], capture_output=True, text=True, check=False)
                if val.returncode != 0:
                    shutil.copy2(bak, RULES_PATH)
                    print("HIBA: niri validate elhasalt blur frissítésnél, visszaállítva.", file=sys.stderr)
                else:
                    updated.append("rules.kdl")

    if os.path.isfile(GHOSTTY_PATH):
        with open(GHOSTTY_PATH, "r", encoding="utf-8") as f:
            gorig = f.read()
        gnew = gorig
        if re.search(r'^\s*background-blur\s*=\s*(true|false)', gorig, flags=re.M):
            gnew = re.sub(
                r'^(\s*background-blur\s*=\s*)(true|false)',
                rf'\g<1>{"true" if b_bool else "false"}',
                gorig,
                flags=re.M,
            )
        elif b_num is not None and re.search(r'^\s*background-blur\s*=\s*[0-9]+', gorig, flags=re.M):
            gnew = re.sub(
                r'^(\s*background-blur\s*=\s*)[0-9]+',
                rf'\g<1>{b_num}',
                gorig,
                flags=re.M,
            )
        if gnew != gorig:
            shutil.copy2(GHOSTTY_PATH, GHOSTTY_PATH + ".sync.bak")
            with open(GHOSTTY_PATH, "w", encoding="utf-8") as f:
                f.write(gnew)
            updated.append("ghostty")

    return updated


COLOR_CACHE_PATH = os.path.expanduser("~/.cache/milkyway_colors.json")
_orig_extract_dominant_pair = extract_dominant_pair


def extract_dominant_pair(path):
    try:
        ap = os.path.abspath(path)
        st = os.stat(ap)
        key = f"{ap}|{st.st_mtime_ns}|{st.st_size}"
    except OSError:
        return _orig_extract_dominant_pair(path)
    cache = {}
    if os.path.isfile(COLOR_CACHE_PATH):
        try:
            with open(COLOR_CACHE_PATH, "r", encoding="utf-8") as f:
                cache = json.load(f)
        except Exception:
            cache = {}
    hit = cache.get(key)
    if isinstance(hit, list) and len(hit) == 2 and all(isinstance(c, list) and len(c) == 3 for c in hit):
        return hit[0], hit[1]
    c1, c2 = _orig_extract_dominant_pair(ap)
    cache[key] = [list(c1), list(c2)]
    try:
        os.makedirs(os.path.dirname(COLOR_CACHE_PATH), exist_ok=True)
        tmp = COLOR_CACHE_PATH + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(cache, f)
        os.replace(tmp, COLOR_CACHE_PATH)
    except Exception:
        pass
    return c1, c2


WP_CACHE = os.path.expanduser("~/.cache/milkyway_wp_")          # wp_cache.py; the size of the screen follows
_orig_detect_wallpaper = detect_wallpaper


def detect_wallpaper():
    p = _orig_detect_wallpaper()
    if p and p.startswith(WP_CACHE) and os.path.isfile(p + ".src"):
        try:
            with open(p + ".src", "r", encoding="utf-8") as f:
                orig = f.read().strip()
            if orig and os.path.isfile(orig):
                return orig
        except Exception:
            pass
    return p


def accents_for(style, path):
    """The pair pinned by hand (fixedAccent), otherwise the colours of the wallpaper."""
    f = style.get("fixedAccent")
    if isinstance(f, list) and len(f) == 2 and all(isinstance(c, list) and len(c) == 3 for c in f):
        return list(f[0]), list(f[1])
    return extract_dominant_pair(path)


def main():
    args = sys.argv[1:]
    cmd = args[0] if args else "status"
    style = load_style()

    if cmd == "init":
        det_op = detect_opacity_from_kdl()
        if det_op is not None:
            style["opacity"] = round(det_op, 2)
        wp = args[1] if len(args) > 1 and args[1] else detect_wallpaper()
        if wp and os.path.isfile(wp):
            c1, c2 = accents_for(style, wp)
            style.update({
                "wallpaper": wp,
                "accentRgb": c1,
                "accent2Rgb": c2,
                "accent": rgb_to_hex(c1),
                "accent2": rgb_to_hex(c2),
            })
            sync_apps_accent(style["accent"], style["accent2"])
        save_style(style)
        print(json.dumps(style, indent=2))
        return

    if cmd == "sync":
        wp = args[1] if len(args) > 1 and args[1] else detect_wallpaper()
        if wp and os.path.isfile(wp):
            c1, c2 = accents_for(style, wp)
            style.update({
                "wallpaper": wp,
                "accentRgb": c1,
                "accent2Rgb": c2,
                "accent": rgb_to_hex(c1),
                "accent2": rgb_to_hex(c2),
            })
            sync_apps_accent(style["accent"], style["accent2"])
            save_style(style)
            print(f"OK: {wp} -> {style['accent']} / {style['accent2']}")
        else:
            save_style(style)
            print("Infó: nem találtam aktív háttérkép fájlt (add meg paraméterként: style.py sync /ut/kep.jpg).")
        return

    if cmd == "set-opacity" and len(args) > 1:
        op = clamp(float(args[1]), 0.15, 1.0)
        style["opacity"] = round(op, 2)
        save_style(style)
        touched = sync_apps_opacity(style["opacity"])
        print(f"OK: opacity={style['opacity']:.2f} (frissítve: style.json" + (", " + ", ".join(touched) if touched else "") + ")")
        return

    if cmd == "set-blur" and len(args) > 1:
        raw = args[1].lower()
        if raw in ("true", "on", "1"):
            val = True
        elif raw in ("false", "off", "0"):
            val = False
        else:
            val = max(0, int(raw))
        style["blur"] = val
        save_style(style)
        touched = sync_apps_blur(val)
        print(f"OK: blur={val} (frissítve: style.json" + (", " + ", ".join(touched) if touched else "") + ")")
        return

    if cmd == "set" and len(args) > 2:
        op = clamp(float(args[1]), 0.15, 1.0)
        raw = args[2].lower()
        val = True if raw in ("true", "on") else (False if raw in ("false", "off") else max(0, int(raw)))
        style["opacity"] = round(op, 2)
        style["blur"] = val
        save_style(style)
        t1 = sync_apps_opacity(style["opacity"])
        t2 = sync_apps_blur(val)
        all_t = sorted(set(t1 + t2))
        print(f"OK: opacity={style['opacity']:.2f}, blur={val} (frissítve: style.json" + (", " + ", ".join(all_t) if all_t else "") + ")")
        return

    if cmd == "apply-accent":
        touched = sync_apps_accent(style["accent"], style["accent2"])
        print(f"OK: active-color={style['accent']} / {style['accent2']} (frissítve: " + (", ".join(touched) if touched else "már aktuális / nincs találat") + ")")
        return

    print(json.dumps(style, indent=2))


if __name__ == "__main__":
    main()
