#!/bin/sh
# Notices a wallpaper set outside the shell and takes over its colours; prints style.json
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/milkyway-shell"
S="$CONF/style.json"
LW="$CONF/last_wallpaper"
CUR=""
if command -v awww >/dev/null 2>&1; then
    CUR=$(awww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1)
fi
if [ -z "$CUR" ] && command -v swww >/dev/null 2>&1; then
    CUR=$(swww query 2>/dev/null | sed -n 's/.*image: //p' | head -n1)
fi
if [ -z "$CUR" ]; then
    CUR=$(ps -eo args | awk '/[s]waybg/ {for(i=1;i<=NF;i++) if($i=="-i") {print $(i+1); exit}}')
fi
if [ -z "$CUR" ] && [ -f "$HOME/.cache/milkyway_wallpaper" ]; then
    CUR=$(head -n1 "$HOME/.cache/milkyway_wallpaper")
fi
case "$CUR" in
    "$HOME/.cache/milkyway_wp_"*)
        if [ -f "$CUR.src" ]; then
            SRC=$(head -n1 "$CUR.src")
            [ -f "$SRC" ] && CUR="$SRC"
        fi
        ;;
esac
OLD=$(sed -n 's/.*"wallpaper"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$S" 2>/dev/null | head -n1)
SKIP_SYNC=0
if [ -f "$S" ] && [ -f "$LW" ]; then
    NOW=$(date +%s)
    LW_MTIME=$(stat -c %Y "$LW" 2>/dev/null || echo 0)
    if [ $((NOW - LW_MTIME)) -lt 4 ]; then
        SKIP_SYNC=1
    fi
fi
if [ "$SKIP_SYNC" -eq 0 ] && { [ ! -f "$S" ] || { [ -n "$CUR" ] && [ "$CUR" != "$OLD" ]; }; }; then
    python3 "$(dirname "$0")/style.py" sync "$CUR" >/dev/null 2>&1
fi
cat "$S" 2>/dev/null
