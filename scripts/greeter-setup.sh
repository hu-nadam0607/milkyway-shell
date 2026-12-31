#!/bin/sh
# Makes our login screen the one the computer starts with, or puts the earlier one back.
#   on [language]     run by "milkyway greeter on", the installer and Settings
#   off [language]    also there as "sudo milkyway-greeter-off", which needs neither the shell nor a desktop
#   ready [language]  says why it can't be switched on here, or nothing; the only one that doesn't need root
# Nothing is stopped or started here: the change counts from the next start of the computer.
# Every file it makes is its own; the ones of greetd and of the earlier login screen stay as they are.
set -eu
CODE=/usr/local/share/milkyway-greeter         # a copy of its own: before logging in nobody's home folder can be read
SHARED=/var/lib/milkyway-greeter               # the shell leaves the wallpaper and the colours here
STATE=/var/cache/milkyway-greeter              # belongs to the login screen
CONF=/etc/greetd/milkyway                      # before: the earlier login screen; target: the earlier way to start, if it was without one
UNIT=/etc/systemd/system/greetd.service.d/milkyway.conf
PAM=/etc/pam.d/milkyway-greeter
OFF=/usr/local/bin/milkyway-greeter-off
LINK=/etc/systemd/system/display-manager.service
SPEAK=${2:-$(cat "$CONF/language" 2>/dev/null || true)}
say() { case $SPEAK in hu*) printf '%s\n' "$2" ;; *) printf '%s\n' "$1" ;; esac; }
die() { say "$@" >&2; exit 1; }
unit_there() { [ -n "$1" ] && { [ -e "/usr/lib/systemd/system/$1" ] || [ -e "/etc/systemd/system/$1" ]; }; }
now() { basename "$(readlink "$LINK" 2>/dev/null || true)"; }

ready() {
    [ -x /usr/bin/greetd ] || die "greetd is missing: sudo pacman -S greetd greetd-agreety" "Hiányzik a greetd: sudo pacman -S greetd greetd-agreety"
    for p in niri quickshell python3; do command -v $p >/dev/null || die "$p is missing." "Hiányzik: $p."; done
    id greeter >/dev/null 2>&1 || die "The user \"greeter\" is missing; the package greetd should have made it." "Hiányzik a \"greeter\" felhasználó; a greetd csomagnak kellett volna létrehoznia."
    # These start without being the display manager of the system, so there would be two
    other=$(ls /etc/systemd/system/*.wants 2>/dev/null | grep -E '^(ly(@.*)?|lemurs|emptty|kmscon.*|cdm)\.service$' | head -n 1 || true)
    [ -z "$other" ] || die "$other looks after logging in here, and that one can't be swapped by us." "Itt a(z) $other intézi a bejelentkezést, és azt nem tudjuk lecserélni."
    # Run at every login, so also at ours: a second desktop would start inside the first
    for f in .bash_profile .bash_login .profile .zprofile .zlogin .config/fish/config.fish; do
        if grep -qE '^([^#]*(&&|;|then|exec))?[[:space:]]*(exec[[:space:]]+)?(niri-session|niri|start-?hyprland|Hyprland|sway|river|labwc|wayfire|startx|startplasma-[a-z0-9]+|start-cosmic|gnome-session|uwsm[[:space:]]+start)([[:space:];]|$)' "$home/$f" 2>/dev/null; then
            die "~/$f starts a desktop by itself. Take that line out first, or the two get in each other's way." "A ~/$f magától indít egy asztalt. Előbb vedd ki belőle azt a sort, különben a kettő összeakad."
        fi
    done
}

off() {
    before=$(cat "$CONF/before" 2>/dev/null || true)
    target=$(cat "$CONF/target" 2>/dev/null || true)
    if [ "$(now)" = greetd.service ] && [ -e "$UNIT" ] && [ "$before" != greetd.service ]; then
        if [ -n "$before" ] && ! unit_there "$before"; then
            say "$before isn't installed any more." "A(z) $before már nincs telepítve."
            before=
            for u in gdm sddm plasmalogin lightdm lxdm cosmic-greeter; do unit_there "$u.service" && before=$u.service && break; done
        fi
        if [ -n "$before" ]; then
            systemctl enable --force "$before"
            say "From the next start: $before" "A következő indítástól: $before"
        else
            systemctl disable greetd.service
            say "From the next start: logging in as text" "A következő indítástól: szöveges bejelentkezés"
        fi
    fi
    [ -z "$target" ] || systemctl set-default "$target"
    rm -rf "$CODE" "$SHARED" "$STATE" "$CONF"
    rm -f "$UNIT" "$PAM" "$OFF"
    rmdir "$(dirname "$UNIT")" 2>/dev/null || true
    systemctl daemon-reload || true
    say "The login screen of the shell is gone, the earlier one is back. greetd itself is still installed." "A shell bejelentkező képernyője lekerült, a korábbi visszaállt. Maga a greetd még telepítve van."
}

on() {
    [ -n "$user" ] && [ "$user" != root ] || die "Run it as yourself, with: milkyway greeter on" "A saját felhasználóddal futtasd így: milkyway greeter on"
    from=$(dirname "$(dirname "$(readlink -f "$0")")")
    ready

    # What starts now; when run again it is ours already, and the first answer counts
    if [ -e "$CONF/before" ]; then before=$(cat "$CONF/before"); else before=$(now); fi
    fallback=$before
    [ -n "$fallback" ] && [ "$fallback" != greetd.service ] || fallback=getty@tty1.service
    target=$(cat "$CONF/target" 2>/dev/null || systemctl get-default)

    # All that can go wrong comes first
    as_user() { runuser -u "$user" -- env HOME="$home" XDG_RUNTIME_DIR="/run/user/$(id -u "$user")" "$@"; }
    new=$(mktemp -d)
    trap 'rm -rf "$new"' EXIT
    as_user python3 -B "$from/scripts/greeter.py" niri > "$new/niri.kdl"
    niri validate -c "$new/niri.kdl" >/dev/null 2>&1 || die "Niri doesn't accept the settings of the login screen; nothing was changed." "A Niri nem fogadja el a bejelentkező képernyő beállításait; nem változott semmi."
    mkdir "$new/code"
    for p in greeter.qml greeter lock core components services scripts lang shaders assets; do cp -r "$from/$p" "$new/code/"; done
    find "$new/code" -name __pycache__ -prune -exec rm -rf {} +
    chown -R root:root "$new/code"
    chmod -R u=rwX,go=rX "$new/code"

    # From here on something is written. Cut short at the first time, all of it goes again; when renewing, the next try completes it.
    [ -e "$CONF/before" ] || trap 'code=$?; rm -rf "$new"; [ $code = 0 ] || off >/dev/null 2>&1; exit $code' EXIT
    mkdir -p "$CONF" "$(dirname "$CODE")" "$(dirname "$UNIT")" "$(dirname "$OFF")"
    printf '%s\n' "$before" > "$CONF/before"
    printf '%s\n' "$SPEAK" > "$CONF/language"
    [ "$target" = graphical.target ] || printf '%s\n' "$target" > "$CONF/target"
    install -m 755 "$from/scripts/greeter-setup.sh" "$OFF"
    rm -rf "$CODE"
    cp -a "$new/code" "$CODE"
    install -m 644 "$new/niri.kdl" "$CONF/niri.kdl"
    install -d -m 755 -o "$user" -g "$(id -g "$user")" "$SHARED"
    install -d -m 700 -o greeter -g greeter "$STATE"
    as_user touch "$SHARED/on"
    as_user python3 -B "$CODE/scripts/greeter.py" sync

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
OnFailure=$fallback
StartLimitIntervalSec=180
StartLimitBurst=3

[Service]
RestartMode=direct
ExecStart=
ExecStart=/usr/bin/greetd --config $CONF/greetd.toml
END
    chmod 644 "$CONF"/* "$PAM" "$UNIT"
    systemctl daemon-reload || true
    systemctl enable --force greetd.service
    [ "$target" = graphical.target ] || systemctl set-default graphical.target
    say "Ready. The login screen of the shell greets you from the next start of the computer; until then nothing changes." "Kész. A számítógép következő indításától a shell bejelentkező képernyője fogad; addig nem változik semmi."
    say "To get the earlier one back, also from the text console (Ctrl+Alt+F3):  sudo milkyway-greeter-off" "A korábbi így jön vissza, szöveges bejelentkezésből (Ctrl+Alt+F3) is:  sudo milkyway-greeter-off"
}

command=${1:-}
case $0 in */milkyway-greeter-off) command=off ;; esac
user=${SUDO_USER:-}
[ -n "$user" ] || [ -z "${PKEXEC_UID:-}" ] || user=$(id -nu "$PKEXEC_UID")
[ "$command" != ready ] || user=$(id -nu)
home=$(getent passwd "$user" | cut -d: -f6 || true)
[ "$command" = ready ] || [ "$(id -u)" = 0 ] || die "This needs sudo." "Ehhez sudo kell."
case $command in
on | off | ready) $command ;;
*) die "on, off or ready?" "on, off vagy ready?" ;;
esac
