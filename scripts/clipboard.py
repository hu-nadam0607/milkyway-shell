#!/usr/bin/env python3
"""Clipboard history, kept by cliphist in a database of the shell's own (~/.cache/milkyway-shell/clipboard).
  store <n>     takes a new entry from stdin and keeps the last n; run by wl-paste --watch
  list          {"items": [...]} on the first line (an emoji comes with its name and the words that find it), then {"thumb": {id: file}} for every picture
  copy <id>     back onto the clipboard
  delete <id>
  wipe
"""
import os
import sys

DIR = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "milkyway-shell/clipboard")
CLIPHIST = ["cliphist", "-db-path", os.path.join(DIR, "db")]


def store(keep):
    # Runs at every copy, hence no imports: this process simply becomes cliphist
    os.umask(0o077)
    os.makedirs(DIR, exist_ok=True)
    os.execvp("cliphist", [*CLIPHIST, "-max-items", str(int(keep)), "store"])


def name_emoji(items):
    """An emoji can't be typed into the search, its name can"""
    some = [i for i in items if not i["image"] and len(i["text"]) < 12 and not i["text"].isascii()]
    if not some:
        return
    from lang import english
    name = 3 if english() else 2
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "emoji/emoji.tsv"), encoding="utf-8") as f:
        known = {line[:line.index("\t")]: line for line in f}
    for i in some:
        if line := known.get(i["text"].strip()):
            parts = line.rstrip("\n").split("\t")
            i["name"], i["find"] = parts[name], parts[4]


def main(args):
    import json
    import re
    import subprocess

    def cliphist(*words, text=b""):
        return subprocess.run([*CLIPHIST, *words], input=text, capture_output=True, check=False).stdout

    if args == ["list"]:
        os.umask(0o077)
        sys.dont_write_bytecode = True
        from lang import t
        items, pictures = [], []
        for line in cliphist("-preview-width", "300", "list").decode("utf-8", "replace").splitlines():
            n, _, text = line.partition("\t")
            m = re.fullmatch(r"\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]", text)
            if m:
                pictures.append(n)
                text = f"{t('Picture')}, {m[3]} × {m[4]}  •  {m[2].upper()}, {m[1]}"
            items.append({"id": n, "text": text, "image": m is not None})
        # Browsers hand over a picture together with a bit of HTML pointing at it
        near = {str(int(n) + d) for n in pictures for d in (-1, 1)}
        items = [i for i in items if not (i["id"] in near and re.match(r"\s*(<meta [^>]*>)?\s*<img ", i["text"]))]
        name_emoji(items)
        print(json.dumps({"items": items}), flush=True)
        thumbs = os.path.join(DIR, "thumbs")
        os.makedirs(thumbs, exist_ok=True)
        for f in set(os.listdir(thumbs)) - {n + ".png" for n in pictures}:
            os.unlink(os.path.join(thumbs, f))
        for n in pictures:
            path = os.path.join(thumbs, n + ".png")
            if not os.path.exists(path):
                import io
                from PIL import Image
                try:
                    im = Image.open(io.BytesIO(cliphist("decode", text=f"{n}\t".encode())))
                    im.thumbnail((132, 76))
                    im.convert("RGBA").save(path)
                except (OSError, ValueError):
                    continue
            print(json.dumps({"thumb": {n: path}}), flush=True)
    elif args[:1] == ["copy"] and len(args) == 2:
        data = cliphist("decode", text=f"{args[1]}\t".encode())
        if data:
            subprocess.run(["wl-copy"], input=data, check=False)
    elif args[:1] == ["delete"] and len(args) == 2:
        cliphist("delete", text=f"{args[1]}\t".encode())
    elif args == ["wipe"]:
        import shutil
        shutil.rmtree(DIR, ignore_errors=True)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    if sys.argv[1:2] == ["store"] and len(sys.argv) == 3:
        store(sys.argv[2])
    main(sys.argv[1:])
