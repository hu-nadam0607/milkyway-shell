#!/bin/sh
# Mod+F: fill the screen up to the shell's frame, press again to go back.
# Niri can't maximize a floating window, so it visits the tiling layout for that
# and returns to its old place and size afterwards. Tiled windows are simply toggled.
STATE="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/milkyway-maximized-$(basename "${NIRI_SOCKET:-0}")"   # one per session
info=$(niri msg --json focused-window) || exit 1
id=$(printf %s "$info" | sed -n 's/^{"id":\([0-9]*\),.*/\1/p')
[ -n "$id" ] || exit 0

case $info in
*'"is_floating":true'*)
    niri msg action move-window-to-tiling --id "$id"
    niri msg action maximize-column
    grep -qx "$id" "$STATE" 2>/dev/null || echo "$id" >> "$STATE"
    ;;
*)
    niri msg action maximize-column
    if grep -qx "$id" "$STATE" 2>/dev/null; then
        niri msg action move-window-to-floating --id "$id"
        sed -i "/^$id\$/d" "$STATE"
    fi
    ;;
esac
