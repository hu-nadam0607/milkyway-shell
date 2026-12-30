#!/bin/bash
# Checks to run before a commit: nothing personal, every script parses, the Niri configuration is valid, translations are complete.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 1
bad=0
fail() { echo "FAIL  $1"; [ -n "$2" ] && echo "$2" | head -10; bad=1; }

hits=$(grep -rInE "/home/[a-z]|$(id -un)" . --exclude-dir=.git --exclude-dir=__pycache__ --exclude=check.sh)
[ -z "$hits" ] || fail "paths or names of this machine" "$hits"
for f in prefs.json style.json last_wallpaper; do [ ! -e "$f" ] || fail "$f belongs in ~/.config/milkyway-shell"; done

hits=$(python3 - 2>&1 <<'P'
import ast, glob, json, re
for f in glob.glob("**/*.py", recursive=True) + ["fastfetch/milkyway-fetch"]:
    try:
        ast.parse(open(f, encoding="utf-8").read())
    except SyntaxError as e:
        print(f, e)
en = json.load(open("lang/en.json", encoding="utf-8"))
for f in glob.glob("**/*.qml", recursive=True):
    for s in re.findall(r'Tr\.[tf]\("((?:[^"\\]|\\.)*)"', open(f, encoding="utf-8").read()):
        if s.replace('\\"', '"').replace("\\n", "\n") not in en:
            print(f"{f}: no English for: {s}")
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
rm -r "$try"
[ $bad = 0 ] && echo "All good."
exit $bad
