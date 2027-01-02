#!/bin/bash
# Checks to run before a commit: nothing personal, every script parses, the Niri configuration is valid, translations are complete.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
bad=0
fail() { echo "FAIL  $1"; [ -n "$2" ] && echo "$2" | head -10; bad=1; }

hits=$(grep -rInE "/home/[a-z]|$(id -un)" . --exclude-dir=.git --exclude-dir=__pycache__ --exclude=check.sh)
[ -z "$hits" ] || fail "paths or names of this machine" "$hits"
for f in prefs.json style.json last_wallpaper; do [ ! -e "$f" ] || fail "$f belongs in ~/.config/milkyway-shell"; done

[ "$(cat VERSION)" = "$(sed -n 's/^## \([^ ]*\).*/\1/p' CHANGELOG.md | head -1)" ] || fail "VERSION and the newest entry in CHANGELOG.md differ"
hits=$(python3 - 2>&1 <<'P'
import ast, glob, json, re
for f in glob.glob("**/*.py", recursive=True) + ["fastfetch/milkyway-fetch"]:
    try:
        ast.parse(open(f, encoding="utf-8").read())
    except SyntaxError as e:
        print(f, e)
known = json.load(open("lang/hu.json", encoding="utf-8"))
used = set()
for f in glob.glob("**/*.qml", recursive=True):
    for s in re.findall(r'Tr\.[tf]\("((?:[^"\\]|\\.)*)"', open(f, encoding="utf-8").read()):
        used.add(s := s.replace('\\"', '"').replace("\\n", "\n"))
        if s not in known:
            print(f"{f}: no Hungarian for: {s}")
python = "".join(open(f, encoding="utf-8").read() for f in glob.glob("scripts/**/*.py", recursive=True) if not f.endswith("setup.py"))
for s in re.findall(r'\b(?:t|tr)\("((?:[^"\\]|\\.)*)"', python):
    if s.replace("\\n", "\n") not in known:
        print(f"scripts: no Hungarian for: {s}")
# The installer has a dictionary of its own; every text has to take as many values as the English one
words, seen = json.load(open("lang/hu-setup.json", encoding="utf-8")), set()
code = ast.parse(open("scripts/setup.py", encoding="utf-8").read())
for n in ast.walk(code):
    if isinstance(n, ast.Call) and getattr(n.func, "id", "") in ("say", "stop", "ask", "tr") and n.args and isinstance(n.args[0], ast.Constant):
        seen.add(n.args[0].value)
    elif isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "NICE":
        seen |= {t.elts[3].value for t in n.value.elts}
for s in seen ^ set(words):
    print("installer, only on one side:", repr(s))
for s, h in words.items():
    if s.count("%s") != h.count("%s"):
        print("installer, %s missing:", repr(s))
for s in known:
    if s not in used and f'"{s}"' not in python and f"'{s}'" not in python:
        print(f"lang/hu.json: nobody says: {s}")
P
)
[ -z "$hits" ] || fail "Python or translations" "$hits"
for f in $(grep -rlE '^#!/bin/(ba)?sh' . --exclude-dir=.git); do bash -n "$f" || fail "$f"; done
niri validate -c niri/config.kdl >/dev/null 2>&1 || fail "niri/config.kdl"
# The user's file, as it is and with all of its examples switched on
[ ! -e niri/user.kdl ] || fail "niri/user.kdl belongs in niri-user/, where updates don't look"
try=$(mktemp -d)
for f in niri-user/*.kdl; do
    cp -r niri/. "$try"
    cp "$f" "$try/user.kdl"; niri validate -c "$try/config.kdl" >/dev/null 2>&1 || fail "$f"
    sed -E 's#^( *)//([^ /]|    |$)#\1\2#' "$f" > "$try/user.kdl"; hits=$(niri validate -c "$try/config.kdl" 2>&1) || fail "$f, examples" "$hits"
done
# The part that goes next to somebody else's configuration
rm -r "$try"; mkdir -p "$try/milkyway"
python3 -c 'import sys; sys.dont_write_bytecode = True; sys.path.insert(0, "scripts"); import setup; setup.tree(True, sys.argv[1])' "$try/milkyway"
printf 'include "milkyway/top.kdl"\nbinds { Mod+Space { spawn "x"; }\n}\ninclude "milkyway/bottom.kdl"\n' > "$try/config.kdl"
hits=$(niri validate -c "$try/config.kdl" 2>&1) || fail "niri-beside/" "$hits"
rm -r "$try"
[ $bad = 0 ] && echo "All good."
exit $bad
