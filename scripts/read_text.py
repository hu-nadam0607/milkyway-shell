#!/usr/bin/env python3
"""read_text.py LANG COLOUR: an area of the screen is selected, and the text in it goes to the clipboard.
Prints {"text": ..., "lines": n, "missing": package or ""}. Ends with 1 if the selection was cancelled, 3 without tesseract.
The picture stays in memory, and nothing leaves the computer."""
import json
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

MODELS = {"hu": "hun", "en": "eng", "de": "deu", "fr": "fra", "es": "spa", "it": "ita", "pt": "por", "pl": "pol", "cs": "ces", "sk": "slk", "ro": "ron",
          "hr": "hrv", "sl": "slv", "sr": "srp", "nl": "nld", "sv": "swe", "da": "dan", "nb": "nor", "fi": "fin", "uk": "ukr", "ru": "rus", "tr": "tur"}
CLEARLY = 8     # percent


def sure_enough(word, sure):
    """Icons and lines get taken for characters, so the shorter and odder a word is, the surer it has to be"""
    return sure >= (75 if not any(c.isalnum() for c in word) else 60 if len(word) < 3 else 35)


def models(first):
    """The language of the shell, that of the system, and English: what there is of them"""
    have = subprocess.run(["tesseract", "--list-langs"], capture_output=True, text=True, check=False).stdout.split("\n")[1:]
    system = (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "")[:2]
    want = list(dict.fromkeys(MODELS[c] for c in (first, system, "en") if c in MODELS))
    return [m for m in want if m in have] or [m for m in have if m and m != "osd"][:1], "" if want[0] in have else "tesseract-data-" + want[0]


def read(model, picture, layout):
    """{(block, paragraph, line): [(where it starts, where it ends, how sure it is, the word)]}
    Layout 6: one block, as somebody selected it; 11: whatever there is, anywhere."""
    table = subprocess.run(["tesseract", "-", "-", "-l", model, "--psm", layout, "tsv"], input=picture, capture_output=True, check=False,
                           env={**os.environ, "OMP_THREAD_LIMIT": "1"}).stdout.decode(errors="replace")
    lines = {}
    for row in table.split("\n")[1:]:
        cell = row.split("\t")
        if len(cell) == 12 and cell[0] == "5" and cell[11].strip():
            lines.setdefault(tuple(map(int, cell[2:5])), []).append((int(cell[6]), int(cell[6]) + int(cell[8]), float(cell[10]), cell[11]))
    return lines


def best(use, picture, layout):
    """Every language reads the whole. The first one counts, except for words that another one is clearly surer of: languages mix on a screen."""
    with ThreadPoolExecutor() as pool:
        found = list(pool.map(lambda m: read(m, picture, layout), use))
    text, last = [], None
    for at in sorted(set().union(*found)):
        first, *others = [f[at] for f in found if at in f]
        words = []
        for word in first:
            same = [w for line in others for w in line if abs(w[0] - word[0]) < 15 and abs(w[1] - word[1]) < 15 and w[2] > word[2] + CLEARLY]
            word = max(same, key=lambda w: w[2], default=word)
            if sure_enough(word[3], word[2]):
                words.append(word[3])
        if not words:
            continue
        if last is not None and at[:2] != last:
            text.append("")
        last = at[:2]
        text.append(" ".join(words))
    return "\n".join(text)


def main():
    if shutil.which("tesseract") is None:
        sys.exit(3)
    # Without a terminal slurp first reads boxes from its input until that ends, so it gets an empty one
    area = subprocess.run(["slurp", "-d", "-b", "0A0C1288", "-c", sys.argv[2] + "FF", "-w", "2"], stdin=subprocess.DEVNULL, capture_output=True, text=True, check=False).stdout.strip()
    if not area:
        sys.exit(1)
    time.sleep(0.05)        # the frame of the selection has to be off the screen
    w, h = map(int, area.split()[1].split("x"))
    # Letters on a screen are small for it: three times the size reads best, twice is enough where there is a lot
    picture = subprocess.run(["grim", "-s", "3" if w * h < 1_000_000 else "2", "-t", "ppm", "-g", area, "-"], capture_output=True, check=False).stdout
    use, missing = models(sys.argv[1])
    if not picture or not use:
        sys.exit(2)
    text = best(use, picture, "6") or best(use, picture, "11")
    if text:
        subprocess.run(["wl-copy"], input=text.encode(), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
    print(json.dumps({"text": text[:200], "lines": len([l for l in text.split("\n") if l]), "missing": missing}))


if __name__ == "__main__":
    main()
