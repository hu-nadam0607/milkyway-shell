#!/bin/sh
# greetd runs this as the user "greeter": Niri with nothing in it but the login screen.
export HOME=/var/cache/milkyway-greeter MILKYWAY_GREETER=/var/lib/milkyway-greeter
export XDG_CACHE_HOME="$HOME/cache" XDG_STATE_HOME="$HOME/state" XDG_DATA_HOME="$HOME/data" XDG_CONFIG_HOME="$MILKYWAY_GREETER/config"
export MILKYWAY_GREETER_STATE="$HOME/session" MILKYWAY_GREETER_MARK="$HOME/ready"
cd "$HOME" || exit 1
rm -f "$MILKYWAY_GREETER_MARK"
# It says when one can log in. If that doesn't come, greetd has to notice, and brings back the earlier login screen in the end.
(sleep 25; [ -e "$MILKYWAY_GREETER_MARK" ] || kill $$) &
exec niri -c /etc/greetd/milkyway/niri.kdl
