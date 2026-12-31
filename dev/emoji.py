#!/usr/bin/env python3
"""Makes emoji/emoji.tsv, the list behind the emoji picker, from the one that comes with GTK 4 (it is the emojibase one).
Only needed when there are new emoji. A line: the emoji, its group, the Hungarian name, the English name, words to find it by.
"""
import os
import unicodedata

from gi.repository import Gio, GLib

SOURCE = "/usr/share/gtk-4.0/emoji/hu.gresource"
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(__file__))), "emoji/emoji.tsv")
TONE = 0x1F3FB                  # stands where a skin tone may go; we take the yellow ones
TEXTUAL = {0x261D, 0x26F9, 0x270C, 0x270D, 0x1F3CB, 0x1F3CC, 0x1F574, 0x1F575, 0x1F590}     # without a tone these need to be told to be emoji


def fold(s):
    """Small letters without accents, so that "sziv" finds "szív"; EmojiCard.qml does the same to what is typed"""
    return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if not unicodedata.combining(c))


def main():
    data = Gio.Resource.load(SOURCE).lookup_data("/org/gtk/libgtk/emoji/hu.data", 0)
    seen, lines = set(), []
    for codes, en, hu, words_en, words_hu, group in GLib.Variant.new_from_bytes(GLib.VariantType.new("a(aussasasu)"), data, False).unpack():
        # Hair on its own, and pairs that only exist with a skin tone (👯 and 🤼 cover them)
        if group == 2 or len(codes) > 1 and {0x1F430, 0x1FAEF} & set(codes):
            continue
        out = []
        for c in codes:
            if c != TONE:
                out.append(c)
            elif out[-1] in TEXTUAL:
                out.append(0xFE0F)
        emoji = "".join(map(chr, out))
        if emoji in seen:
            continue
        seen.add(emoji)
        words = dict.fromkeys(w.strip("(),.:;!?\"„”“’'") for w in fold(" ".join([hu, en, *words_hu, *words_en])).split())
        lines.append("\t".join([emoji, str(group), hu, en, " ".join(w for w in words if w)]))
    with open(OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print(len(lines), "emoji")


main()
