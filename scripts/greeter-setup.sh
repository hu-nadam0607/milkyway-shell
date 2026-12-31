#!/bin/sh
# Makes our login screen the one the computer starts with, or puts the earlier one back. Run through "milkyway greeter on" and
# "off"; the second is also there as "sudo milkyway-greeter-off", which needs neither the shell nor a desktop.
# Nothing is stopped or started here: the change counts from the next start of the computer.
# Every file it makes is its own; the ones of greetd and of the earlier login screen stay as they are.
set -eu
CODE=/usr/local/share/milkyway-greeter         # a copy of its own: before logging in nobody's home folder can be read
SHARED=/var/lib/milkyway-greeter               # the shell leaves the wallpaper and the colours here
STATE=/var/cache/milkyway-greeter              # belongs to the login screen
CONF=/etc/greetd/milkyway
UNIT=/etc/systemd/system/greetd.service.d/milkyway.conf
PAM=/etc/pam.d/milkyway-greeter
OFF=/usr/local/bin/milkyway-greeter-off
LINK=/etc/systemd/system/display-manager.service
say() { printf '%s\n' "$*"; }
die() { printf '%s\n' "$*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die "This needs sudo."

off() {
    before=$(cat "$CONF/before" 2>/dev/null || true)
    if [ "$(basename "$(readlink "$LINK" 2>/dev/null || true)")" = greetd.service ]; then
        if [ -n "$before" ]; then
            systemctl enable --force "$before"
            say "From the next start: $before"
        else
            systemctl disable greetd.service
            say "From the next start: logging in as text"
        fi
    fi
    rm -rf "$CODE" "$SHARED" "$STATE" "$CONF"
    rm -f "$UNIT" "$PAM" "$OFF"
    rmdir "$(dirname "$UNIT")" 2>/dev/null || true
    systemctl daemon-reload || true
    say "Our login screen is gone. greetd itself is still installed, but does nothing."
}

on() {
    user=${SUDO_USER:-}
    [ -n "$user" ] && [ "$user" != root ] || die "Run it as yourself, with: milkyway greeter on"
    from=$(dirname "$(dirname "$(readlink -f "$0")")")
    [ -x /usr/bin/greetd ] || die "greetd is missing: sudo pacman -S greetd"
    for p in niri quickshell python3; do command -v $p >/dev/null || die "$p is missing"; done
    id greeter >/dev/null 2>&1 || die "The user \"greeter\" is missing; greetd should have made it"

    # What starts now; when run again it is greetd already, and the first answer counts
    now=$(basename "$(readlink "$LINK" 2>/dev/null || true)")
    [ "$now" != greetd.service ] || now=$(cat "$CONF/before" 2>/dev/null || true)

    # All that can go wrong comes first
    new=$(mktemp -d)
    trap 'rm -rf "$new"' EXIT
    runuser -u "$user" -- python3 -B "$from/scripts/greeter.py" niri > "$new/niri.kdl"
    niri validate -c "$new/niri.kdl" >/dev/null 2>&1 || die "Niri doesn't accept the settings of the login screen; nothing was changed"
    mkdir "$new/code"
    for p in greeter.qml greeter lock core components services scripts lang shaders assets; do cp -r "$from/$p" "$new/code/"; done
    find "$new/code" -name __pycache__ -prune -exec rm -rf {} +
    chown -R root:root "$new/code"
    chmod -R u=rwX,go=rX "$new/code"

    mkdir -p "$CONF" "$(dirname "$CODE")" "$(dirname "$UNIT")" "$(dirname "$OFF")"
    rm -rf "$CODE"
    cp -a "$new/code" "$CODE"
    install -m 755 "$from/scripts/greeter-setup.sh" "$OFF"
    install -m 644 "$new/niri.kdl" "$CONF/niri.kdl"
    printf '%s\n' "$now" > "$CONF/before"
    install -d -m 755 -o "$user" -g "$(id -g "$user")" "$SHARED"
    install -d -m 700 -o greeter -g greeter "$STATE"
    runuser -u "$user" -- touch "$SHARED/on"
    runuser -u "$user" -- python3 -B "$CODE/scripts/greeter.py" sync

    cat > "$CONF/greetd.toml" <<END
[terminal]
vt = 1

[general]
service = "milkyway-greeter"

[default_session]
command = "$CODE/scripts/greeter-start.sh"
user = "greeter"
service = "greetd"
END
    # The password opens the keyring too, as it does with GDM
    cat > "$PAM" <<END
#%PAM-1.0
auth       include     system-local-login
-auth      optional    pam_gnome_keyring.so
account    include     system-local-login
password   include     system-local-login
session    include     system-local-login
-session   optional    pam_gnome_keyring.so auto_start
END
    # If the login screen fails three times, the earlier one comes up by itself
    cat > "$UNIT" <<END
[Unit]
OnFailure=${now:-getty@tty1.service}
StartLimitIntervalSec=180
StartLimitBurst=3

[Service]
RestartMode=direct
ExecStart=
ExecStart=/usr/bin/greetd --config $CONF/greetd.toml
END
    chmod 644 "$CONF/greetd.toml" "$CONF/before" "$PAM" "$UNIT"
    systemctl daemon-reload || true
    systemctl enable --force greetd.service
    say "" "Ready. From the next start our login screen greets you; until then nothing changes."
    say "Back to ${now:-logging in as text}:  sudo milkyway-greeter-off"
}

case ${1:-} in
on) on ;;
off) off ;;
"") case $0 in */milkyway-greeter-off) off ;; *) die "on or off?" ;; esac ;;
*) die "on or off?" ;;
esac
