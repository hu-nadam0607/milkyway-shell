#!/bin/sh
# Locks the screen before the computer goes to sleep. logind waits for whoever holds a "delay" on sleeping, up to five seconds;
# ours is let go of once Niri says that the lock screen covers everything. Nothing runs in between but the wait for one signal.
# Everything here ends together with what started it, so nothing stays behind when the shell does.
M="org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager"
DIR=$(dirname "$(dirname "$(readlink -f "$0")")")
going() { [ "$(busctl get-property $M PreparingForSleep 2>/dev/null)" = "b true" ]; }

if [ "${1:-}" = hold ]; then
    setpriv --pdeathsig TERM busctl --quiet wait $M PrepareForSleep &
    w=$!
    sleep 0.3                       # a signal that came before we listened shows up here
    going || wait $w || exit 1
    at=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/milkyway-lock-${WAYLAND_DISPLAY:-0}
    # Left over from a lock screen that isn't there any more
    flock -n "$at.lock" true && rm -f "$at.up"
    MILKYWAY_LOCK_NOW=1 setsid -f "$DIR/lock.sh" >/dev/null 2>&1
    n=0
    while [ ! -e "$at.up" ] && [ $n -lt 90 ]; do sleep 0.05; n=$((n + 1)); done
    exit 0
fi

while :; do
    setpriv --pdeathsig TERM systemd-inhibit --what=sleep --mode=delay --who=milkyway-shell --why="Locks the screen first" \
        setpriv --pdeathsig TERM "$0" hold 2>/dev/null || sleep 30
    while going; do sleep 1; done
done
