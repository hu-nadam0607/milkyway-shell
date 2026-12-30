#!/usr/bin/env bash
# screenshot.sh full|region NAME [BORDER]
# Saves to ~/Pictures/Screenshots/NAME_date_time.png and copies it to the clipboard.
# Prints the path; exits with 1 when the selection was cancelled.
set -o pipefail
dir="$HOME/Pictures/Screenshots"
args=()
if [ "$1" = region ]; then
    # Without a terminal slurp first reads boxes from its input until that ends, so it gets an empty one
    geom=$(slurp -d -b 0A0C1288 -c "${3:-7FC8FF}FF" -w 2 </dev/null 2>/dev/null) && [ -n "$geom" ] || exit 1
    sleep 0.05      # the frame of the selection has to be off the screen
    args=(-g "$geom")
fi
if [ "$1" = full ]; then     # with several screens, the one in use
    out=$(niri msg --json focused-output 2>/dev/null | python3 -c 'import json, sys; print(json.load(sys.stdin)["name"])' 2>/dev/null)
    [ -z "$out" ] || args=(-o "$out")
fi
mkdir -p "$dir" || exit 2
base="$dir/$2_$(date +%Y-%m-%d_%H-%M-%S)"
file="$base.png"
for ((i = 2; ; i++)); do [ -e "$file" ] || break; file="$base-$i.png"; done
grim -l 1 "${args[@]}" "$file" || { rm -f "$file"; exit 2; }
wl-copy --type image/png < "$file" >/dev/null 2>&1
printf '%s' "$file"
