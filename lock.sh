#!/bin/sh
# milkyway lock screen. A process of its own, so reloading the shell can't affect it.
# If it ever ends without a proper unlock, hyprlock takes over.
DIR=$(dirname "$(readlink -f "$0")")
RT=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
exec 9>"$RT/milkyway-lock-${WAYLAND_DISPLAY:-0}.lock"
flock -n 9 || exit 0

export MILKYWAY_LOCK_MARK="$RT/milkyway-lock-${WAYLAND_DISPLAY:-0}.ok"
# Picture of the desktop for the entrance. Stays in our own directory in memory and is deleted once loaded.
export MILKYWAY_LOCK_SHOT="$RT/milkyway-lock-${WAYLAND_DISPLAY:-0}.ppm"
rm -f "$MILKYWAY_LOCK_MARK" "$MILKYWAY_LOCK_SHOT"
trap 'rm -f "$MILKYWAY_LOCK_SHOT"' EXIT
(umask 077; timeout 0.7 grim -t ppm "$MILKYWAY_LOCK_SHOT" 2>/dev/null) || rm -f "$MILKYWAY_LOCK_SHOT"
unset QT_QPA_PLATFORMTHEME        # that one is for apps
export MILKYWAY_SHELL="$DIR/shell.qml"
quickshell -p "$DIR/lock.qml"
rm -f "$MILKYWAY_LOCK_SHOT"
if [ -s "$MILKYWAY_LOCK_MARK" ]; then
    rm -f "$MILKYWAY_LOCK_MARK"
    exit 0
fi
CONF=${XDG_CONFIG_HOME:-$HOME/.config}/niri
[ ! -e "$CONF/milkyway/hyprlock.conf" ] || CONF=$CONF/milkyway
hyprlock -c "$CONF/hyprlock.conf"
