#!/usr/bin/env bash
# record.sh folder                                     prints where the recordings go
# record.sh full|region NAME SOUND [BORDER] [WAIT]     records the screen into it until SIGINT
# Prints the path once it is about to start and becomes the recorder; exits with 1 when the selection was cancelled.
# SOUND: what gpu-screen-recorder calls it, such as default_output|default_input; empty for none.
XDG_VIDEOS_DIR=
. "${XDG_CONFIG_HOME:-$HOME/.config}/user-dirs.dirs" 2>/dev/null      # the system's own name for Videos, in its language
[ -n "$XDG_VIDEOS_DIR" ] && [ "${XDG_VIDEOS_DIR%/}" != "$HOME" ] || XDG_VIDEOS_DIR="$HOME/Videos"
dir="${XDG_VIDEOS_DIR%/}/Milkyway-shell_ScreenRecords"
if [ "$1" = folder ]; then printf '%s' "$dir"; exit; fi

sleep "${5:-0}"      # for a panel to get out of the picture
if [ "$1" = region ]; then
    # Without a terminal slurp first reads boxes from its input until that ends, so it gets an empty one
    geom=$(slurp -d -b 0A0C1288 -c "${4:-7FC8FF}FF" -w 2 -f '%wx%h+%x+%y' </dev/null 2>/dev/null) || exit 1
    IFS=x+ read -r w h _ <<< "$geom"
    [ "${w:-0}" -ge 16 ] && [ "${h:-0}" -ge 16 ] || exit 1      # a click is no area
    sleep 0.1        # the frame of the selection has to be off the screen
    args=(-w region -region "$geom")
else                 # with several screens, the one in use
    out=$(niri msg --json focused-output 2>/dev/null | python3 -c 'import json, sys; print(json.load(sys.stdin)["name"])' 2>/dev/null)
    args=(-w "${out:-screen}")
fi
[ -z "$3" ] || args+=(-a "$3" -ac aac)
mkdir -p "$dir" || exit 2
base="$dir/$2_$(date +%Y-%m-%d_%H-%M-%S)"
file="$base.mp4"
for ((i = 2; ; i++)); do [ -e "$file" ] || break; file="$base-$i.mp4"; done
printf '%s\n' "$file"
# Should the shell go away, the recording ends properly instead of going on unseen
exec setpriv --pdeathsig INT gpu-screen-recorder "${args[@]}" -f 60 -k auto -fallback-cpu-encoding yes -v no -o "$file" >/dev/null
