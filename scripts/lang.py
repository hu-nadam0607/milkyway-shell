"""t() gives a text in the language chosen in Settings; the dictionary is the shell's own lang/hu.json."""
import json
import os

import paths


def _load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def english():
    return _load(paths.PREFS).get("lang") != "hu"


def t(s):
    return s if english() else _load(os.path.join(paths.ROOT, "lang/hu.json")).get(s, s)
