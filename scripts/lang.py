"""t("magyar szöveg") in the language chosen in Settings; the dictionary is the shell's own lang/en.json."""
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
    return _load(paths.PREFS).get("lang") == "en"


def t(s):
    return _load(os.path.join(paths.ROOT, "lang/en.json")).get(s, s) if english() else s
