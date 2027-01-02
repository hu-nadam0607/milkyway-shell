#!/usr/bin/env python3
"""Installs, updates and removes milkyway-shell for the current user. For Arch Linux and systems based on it.
  install [--dry-run] [--yes] [--beside | --replace] [--no-themes] [--anyway] [--greeter]
          Makes a backup first (see below). Installs the missing packages with pacman, Niri among them, after asking. Everything else happens in the home folder.
          --beside    keep the Niri configuration there is and put the shell next to it (what --yes does if there is one)
          --replace   put it aside and use the one of the shell
          --anyway    even if a package that is needed is missing
          --greeter   switch the login screen of the shell on (--yes alone leaves the one there is)
  update [--no-pull]     fetches the new version and merges it with what was changed in the shell's part of ~/.config/niri
  remove [--dry-run] [--yes] [--all] [--niri] [--greetd] [--packages]
          Puts everything back the way it was, and asks what else should go. With --yes nothing else does, unless told to:
          --all       the settings and the folder of the shell
          --niri      Niri itself
          --greetd    greetd, which the login screen of the shell runs on
          --packages  the packages the installer brought along
  --lang=hu, --lang=en   goes with any of these. Otherwise the installation asks, and the rest speaks the language chosen in Settings
  backup                 a copy of the settings and of how one logs in, to ~/milkyway-backup, with a restore.sh that needs nothing but a shell
  check                  only says which packages are missing
What gets replaced is kept in ~/.local/state/milkyway-shell/setup/originals; journal.json there says where it belongs.
"""
import configparser
import glob
import json
import os
import re
import shutil
import shlex
import signal
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
import brightness
import kdl

HOME = os.path.expanduser("~")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(HOME, ".config")
NIRI = os.path.join(CONFIG, "niri")
OURS = os.path.join(NIRI, "milkyway")          # the shell's own folder in there, if it lives next to another configuration
STATE = os.path.join(HOME, ".local/state/milkyway-shell")
SETUP = os.path.join(STATE, "setup")
JOURNAL, ORIGINALS, PLACED, BASE = (os.path.join(SETUP, n) for n in ("journal.json", "originals", "placed", "niri-base"))
BROUGHT = os.path.join(STATE, "packages.json")          # what the installer had pacman install
HU, WORDS = False, {}


def speak(hungarian):
    global HU, WORDS
    HU, WORDS = hungarian, {}
    if HU:
        with open(os.path.join(ROOT, "lang/hu-setup.json"), encoding="utf-8") as f:
            WORDS = json.load(f)


def language():
    """Told on the command line, else as chosen in Settings, else as the system"""
    told = [a.removeprefix("--lang=") for a in sys.argv if a.startswith("--lang=")]
    try:
        with open(os.path.join(CONFIG, "milkyway-shell/prefs.json"), encoding="utf-8") as f:
            told.append(json.load(f).get("lang"))
    except (OSError, ValueError, AttributeError):
        pass
    system = os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or ""
    speak(next((t for t in told if t), system).startswith("hu"))


def choose_language():
    """The first question of the installation, in both languages; the shell starts in this one as well"""
    if "--yes" in sys.argv or any(a.startswith("--lang=") for a in sys.argv) or not sys.stdin.isatty():
        return
    print("\n  1  Magyar\n  2  English\n")
    answer = input(f"Nyelv / Language [{1 if HU else 2}] ").strip().lower()
    if answer:
        speak(answer[0] in "1mh")
INTERFACE = "org.gnome.desktop.interface"


def tr(text, *args):
    text = WORDS.get(text, text)
    return text % args if args else text


def say(text, *args):
    print(tr(text, *args))


def stop(text, *args):
    sys.exit(tr(text, *args))


def ask(text, default=False, *args):
    if "--yes" in sys.argv:
        return default
    if not sys.stdin.isatty():
        stop("Nobody to ask; run it with --yes to go without questions.")
    yes, no = ("i", "n") if HU else ("y", "n")
    hint = f"[{yes.upper()}/{no}]" if default else f"[{yes}/{no.upper()}]"
    answer = input(f"{tr(text, *args)} {hint} ").strip().lower()
    return answer[:1] in ("i", "y") if answer else default


def out(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=20, check=False).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def short(path):
    return path.replace(HOME, "~", 1)


def write(path, text):
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def rewrite(path, text):
    """In one step and with the rights it had; where the path is a link, the file it leads to"""
    path = os.path.realpath(path)
    write(path + ".milkyway-tmp", text)
    shutil.copymode(path, path + ".milkyway-tmp")
    os.replace(path + ".milkyway-tmp", path)


# --- What it takes ---

def unfit():
    """What makes this the wrong computer, or None. It takes pacman with the packages of Arch, and systemd."""
    release = dict(re.findall(r"""(?m)^(ID|ID_LIKE)=["']?([^"'\n]*)""", kdl.read("/etc/os-release")))
    if release.get("ID") == "steamos":
        return tr("SteamOS keeps its system read-only, so packages can't be installed there for good. Nothing was changed.")
    if "arch" not in " ".join(release.values()).split() or not shutil.which("pacman"):
        return tr("milkyway-shell can only be installed on Arch Linux and systems based on it. Nothing was changed.")
    if not shutil.which("systemctl"):
        return tr("milkyway-shell needs systemd, which this system doesn't have. Nothing was changed.")
    return None


def desktops():
    """The other desktops one can log in to here, whichever they are"""
    found = []
    for path in sorted(glob.glob("/usr/share/wayland-sessions/*.desktop") + glob.glob("/usr/share/xsessions/*.desktop")
                       + glob.glob("/usr/local/share/wayland-sessions/*.desktop")):
        text = kdl.read(path)
        name, start = (re.search(rf"(?m)^{k}=(.*)$", text) for k in ("Name", "(?:Try)?Exec"))
        words = start[1].split() if start else []
        if not name or not words or not shutil.which(words[0]) or os.path.basename(words[0]).startswith("niri") or re.search(r"(?mi)^(Hidden|NoDisplay)=true", text):
            continue
        if name[1] not in found:
            found.append(name[1])
    return found


def font(name):
    return lambda: name in out("fc-list", ":", "family")


def module(name):
    return lambda: subprocess.run([sys.executable, "-c", f"import {name}"], capture_output=True, check=False).returncode == 0


def quickshell():
    m = re.search(r"(\d+)\.(\d+)", out("quickshell", "--version"))
    return m is not None and (int(m[1]), int(m[2])) >= (0, 3)


def tessdata(name):
    return lambda: os.path.exists(f"/usr/share/tessdata/{name}.traineddata")


def plugin(kind, name):
    return lambda: bool(glob.glob(f"/usr/lib/qt6/plugins/{kind}/*{name}*"))


# package, how to tell that it's there (a command, or a function)
NEEDED = [
    ("niri", "niri"), ("quickshell", quickshell), ("python-pillow", module("PIL")), ("python-gobject", module("gi")), ("python-dbus", module("dbus")),
    ("gsettings-desktop-schemas", lambda: os.path.exists("/usr/share/glib-2.0/schemas/org.gnome.desktop.interface.gschema.xml")),
    ("networkmanager", "nmcli"), ("bluez", lambda: os.path.exists("/usr/lib/bluetooth/bluetoothd")), ("bluez-utils", "bluetoothctl"), ("pipewire", "pipewire"), ("wireplumber", "wpctl"), ("libpulse", "pactl"),
    ("awww", "awww"), ("polkit", "pkexec"), ("grim", "grim"), ("slurp", "slurp"), ("wl-clipboard", "wl-copy"),
    ("cliphist", "cliphist"), ("ffmpeg", "ffmpeg"), ("libnotify", "notify-send"), ("curl", "curl"), ("playerctl", "playerctl"),
    ("inter-font", font("Inter")), ("noto-fonts-emoji", font("Noto Color Emoji")), ("ttf-jetbrains-mono-nerd", font("JetBrainsMono Nerd Font")),
    # What talks to PulseAudio, the sound page of the shell among it, needs one of the two servers
    ("pipewire-pulse", lambda: os.path.exists("/usr/lib/systemd/user/pipewire-pulse.service") or shutil.which("pulseaudio") is not None),
    # Niri wants a portal and ffmpeg a JACK, no matter which. Left to choose, pacman offers the portal of COSMIC and a second sound server first.
    ("pipewire-jack", lambda: os.path.exists("/usr/lib/libjack.so.0")),
    # The login screen. Which of the two is in use is asked at the end; without agreety pacman would offer the greeters of other desktops.
    ("greetd", "greetd"), ("greetd-agreety", "agreety"),
    ("xdg-desktop-portal-gtk", lambda: bool(glob.glob("/usr/share/xdg-desktop-portal/portals/*.portal"))),
]


def monitors():
    """External monitors that ddcutil could talk to, as long as it isn't installed. Whether they answer can only be asked with it."""
    return [s["name"] for s in brightness.screens() if s["why"] == "package"]


# the same, is it in the AUR, and what it is good for
NICE = [
    ("xdg-desktop-portal-gnome", lambda: os.path.exists("/usr/lib/xdg-desktop-portal-gnome"), False, "screen sharing"),
    ("xwayland-satellite", "xwayland-satellite", False, "X11 programs"),
    ("udisks2", "udisksctl", False, "USB drives"),
    # TLP and the like do the same job and don't get along with it
    ("power-profiles-daemon", lambda: any(shutil.which(c) for c in ("powerprofilesctl", "tuned", "tlp", "auto-cpufreq")), False, "power modes: saver, balanced, performance"),
    ("upower", lambda: os.path.exists("/usr/lib/upowerd") or not glob.glob("/sys/class/power_supply/BAT*"), False, "battery of a laptop"),
    # Only wanted where there is a monitor to talk to
    ("ddcutil", lambda: shutil.which("ddcutil") is not None or not monitors(), False, "brightness of an external monitor"),
    ("bluez-obex", "obexctl", False, "sending files over Bluetooth"),
    ("zenity", "zenity", False, "choosing the files to send"),
    ("hyprlock", "hyprlock", False, "stand-in for the lock screen"),
    ("git", "git", False, "updates"),
    ("pacman-contrib", "checkupdates", False, "looking for updates"),
    ("fastfetch", "fastfetch", False, "milkyway-fetch"),
    ("adw-gtk-theme", lambda: os.path.isdir("/usr/share/themes/adw-gtk3"), False, "colours of GTK programs"),
    ("qtengine", plugin("platformthemes", "engine"), True, "colours of Qt programs"),
    ("darkly-bin", plugin("styles", "arkly"), True, "colours of Qt programs"),
    ("gpu-screen-recorder", "gpu-screen-recorder", False, "recording the screen"),
    ("tesseract", "tesseract", False, "reading text off the screen"),
    ("tesseract-data-eng", tessdata("eng"), False, "reading text off the screen"),
    ("tesseract-data-hun", lambda: not HU or tessdata("hun")(), False, "reading Hungarian text off the screen"),
    ("qrencode", "qrencode", False, "Wi-Fi as a code for phones"),
    ("mpvpaper", "mpvpaper", True, "live wallpapers"),
    ("sawari-git", "sawari", True, "visualiser"),
    ("papirus-icon-theme", lambda: os.path.isdir("/usr/share/icons/Papirus"), False, "pictures of the programs"),
    ("python-cairo", module("cairo"), False, "mouse cursor of its own"),
    ("librsvg", lambda: bool(glob.glob("/usr/lib/girepository-1.0/Rsvg-2.0.typelib")), False, "icons and mouse cursor of its own"),
]


def there(test):
    return test() if callable(test) else shutil.which(test) is not None


TERMINALS = ["ghostty", "kitty", "alacritty", "foot", "wezterm", "konsole", "ptyxis", "gnome-terminal", "xfce4-terminal", "xterm"]


def missing():
    """(needed, optional ones that pacman has, optional ones from the AUR)"""
    needed = [p for p, test in NEEDED if not there(test)]
    if not any(shutil.which(t) for t in TERMINALS):
        needed.append("ghostty")
    nice = [(p, aur, tr(why)) for p, test, aur, why in NICE if not there(test)]
    return needed, [(p, why) for p, aur, why in nice if not aur], [(p, why) for p, aur, why in nice if aur]


def installed(packages):
    """Which of these pacman has on this computer"""
    return set(out("pacman", "-Qq", *packages).split()) & set(packages) if packages else set()


def brought():
    try:
        with open(BROUGHT, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return []


def pacman(*args):
    """Its own question comes on top of ours, unless --yes was given. True if it went well."""
    command = [shutil.which("sudo") or "sudo", "pacman", *args] + (["--noconfirm"] if "--yes" in sys.argv else [])
    print("  " + " ".join(["sudo"] + command[1:]))
    try:
        return subprocess.run(command, check=False).returncode == 0
    except OSError:
        return False


def fetch(packages):
    """Installs packages, and writes down which of them weren't there"""
    before = installed(packages)
    good = pacman("-S", "--needed", *packages)
    new = sorted(installed(packages) - before)
    if new:
        os.makedirs(STATE, exist_ok=True)
        write(BROUGHT, json.dumps(sorted(set(brought()) | set(new))))
    return good


def provide(dry):
    """What is missing gets installed, Niri in the first place"""
    needed, nice, aur = missing()
    # Comes along with what is needed if there is a monitor for it, but the shell does without
    ddc = [p for p, _ in nice if p == "ddcutil"]
    nice = [(p, why) for p, why in nice if p != "ddcutil"]
    if "niri" in needed:
        say("\nThe shell runs on Niri, which isn't here yet. It is installed as an ordinary package, next to the desktop you have.")
    if ddc:
        say("\nExternal monitor found: %s. Its brightness can be set with ddcutil, so that is installed too, and then the monitor is asked.", ", ".join(monitors()))
    if needed or ddc:
        say("\nMissing, and needed:")
        print("  " + " ".join(needed + ddc))
        if dry:
            say("  These would be installed with pacman, after a question.")
        elif ask("Install them with pacman? It asks for your password.", True):
            if not fetch(needed + ddc):
                say("\npacman could not install them. If it didn't find some of them, bring the system up to date first: sudo pacman -Syu")
    if nice:
        say("\nOptional, but something is left out without them:")
        for p, why in nice:
            print(f"  {p}: {why}")
        if not dry and not [p for p, _ in NEEDED if p in needed and not there(dict(NEEDED)[p])] and ask("Install these as well?", True):
            fetch([p for p, _ in nice])
    if aur:
        say("\nThese are in the AUR, so they are left to you; the shell works without them:")
        for p, why in aur:
            print(f"  {p}: {why}")
    if ddc and there("ddcutil"):
        out("udevadm", "settle", "--timeout=5")          # until the user may use the lines
    if not light() and ddc and not dry and there("ddcutil"):
        if ask("\nNo monitor answers, so ddcutil does nothing here. Remove it again? (Not if you are going to switch DDC/CI on.)", True) and pacman("-Rns", "ddcutil"):
            write(BROUGHT, json.dumps(sorted(installed(brought()))))
    left = missing()[0]
    if left and not dry and "--anyway" not in sys.argv:
        stop("\nStill missing: %s. Run this again once they are there. Nothing else was changed.", " ".join(left))


def has(package):
    return there(next(n[1] for n in NICE if n[0] == package))


def light():
    """Says of every screen whether its brightness can be set from the shell. False if ddcutil is of no use, as every monitor is silent."""
    found = brightness.screens()
    if found:
        say("\nBrightness from the shell (Mod+I, Monitor):")
    for s in found:
        if s["why"] == "":
            say("  %s: works", s["name"])
        elif s["why"] == "package":
            say("  %s: needs the package ddcutil, and DDC/CI switched on in the monitor's own menu", s["name"])
        elif s["why"] in ("module", "access"):
            say("  %s: will be known after the computer was restarted", s["name"])
        elif s["why"] == "silent":
            say("  %s: the monitor doesn't answer. Look for DDC/CI in its own menu; some monitors can't do it.", s["name"])
        else:
            say("  %s: can't be set from the computer", s["name"])
    asked = [s["why"] for s in found if s["how"] == "ddc"]
    return any(why not in ("silent", "none") for why in asked)


def check():
    """Prints what is missing; True if all that is needed is there"""
    needed, nice, aur = missing()
    if needed:
        say("\nMissing, and needed:")
        print("  sudo pacman -S --needed " + " ".join(needed))
    if nice or aur:
        say("\nOptional, but something is left out without them:")
        for p, why in nice:
            print(f"  {p}: {why}")
        for p, why in aur:
            print(f"  {p} (AUR): {why}")
    if not needed and not nice and not aur:
        say("All packages are there.")
    light()
    return not needed


# --- A backup of everything one needs to go on using the computer ---
# The journal below undoes what the installer did. This is for when that isn't enough, so it works without the shell and without Python.

BACKUPS = os.path.join(HOME, "milkyway-backup")
KEEP = [".profile", ".bash_profile", ".bash_login", ".bashrc", ".zprofile", ".zshenv", ".zshrc", ".zlogin", ".xinitrc", ".xprofile", ".Xresources", ".pam_environment",
        ".gtkrc-2.0", ".face", ".local/share/applications/mimeapps.list"] + [".config/" + n for n in (
            "niri", "hypr", "sway", "i3", "river", "labwc", "wayfire.ini", "uwsm", "waybar", "mako", "dunst", "swaync", "rofi", "wofi", "fuzzel", "quickshell", "noctalia", "milkyway-shell",
            "gtk-3.0", "gtk-4.0", "xsettingsd", "qt5ct", "qt6ct", "Kvantum", "qtengine", "kdeglobals", "kwinrc", "kwinoutputconfig.json", "plasmarc", "plasmashellrc",
            "plasma-org.kde.plasma.desktop-appletsrc", "ksmserverrc", "kscreenlockerrc", "kglobalshortcutsrc", "kcminputrc", "xfce4", "cinnamon", "cosmic", "monitors.xml",
            "autostart", "environment.d", "systemd/user", "xdg-desktop-portal", "mimeapps.list", "user-dirs.dirs", "ghostty", "kitty", "alacritty", "foot", "wezterm", "yazi",
            "starship.toml", "fish", "qutebrowser/config.py", "nvim", "luciole", "QtProject/QtCreator.ini", "Meltytech/Shotcut.conf")]
KEEP_SYSTEM = ["/etc/" + n for n in (
    "gdm", "sddm.conf", "sddm.conf.d", "lightdm", "lxdm", "ly", "greetd", "plasmalogin.conf", "pam.d", "systemd/system", "X11/xorg.conf.d", "X11/xinit", "locale.conf", "vconsole.conf",
    "environment", "environment.d", "pacman.conf", "mkinitcpio.conf", "default/grub")]
LARGE = 20 << 20                 # videos and the like in between settings
MANAGER = "/etc/systemd/system/display-manager.service"

RESTORE = r"""#!/bin/sh
# @TITLE@
#   sh restore.sh login      @LOGIN@
#   sh restore.sh settings   @SETTINGS@
here=$(dirname "$(readlink -f "$0")")
case ${1:-} in
login)
    [ ! -x /usr/local/bin/milkyway-greeter-off ] || sudo /usr/local/bin/milkyway-greeter-off
    sudo systemctl set-default @TARGET@
    @MANAGER@
    echo "@REBOOT@"
    ;;
settings)
    aside=$here/replaced-$(date +%Y%m%d-%H%M%S)
    while IFS= read -r item; do
        if [ -e "$HOME/$item" ] || [ -L "$HOME/$item" ]; then
            mkdir -p "$aside/$(dirname "$item")" && mv "$HOME/$item" "$aside/$item" || { echo "@FAILED@: $item"; continue; }
        fi
        mkdir -p "$(dirname "$HOME/$item")" && cp -a "$here/home/$item" "$HOME/$item" || echo "@FAILED@: $item"
    done < "$here/items.txt"
    # The shell itself isn't in the backup, so it stays where it is
    [ ! -e "$aside/.config/quickshell/milkyway-shell" ] || mv "$aside/.config/quickshell/milkyway-shell" "$HOME/.config/quickshell/"
    [ ! -s "$here/dconf.ini" ] || dconf load / < "$here/dconf.ini" || echo "@FAILED@: dconf"
    echo "@ASIDE@: $aside"
    ;;
*) sed -n '2,4s/^# \{0,1\}//p' "$0" ;;
esac
"""


def manager():
    """The unit of the login screen the computer starts with, or ''"""
    return os.path.basename(os.readlink(MANAGER)) if os.path.islink(MANAGER) else ""


def backup():
    """Copies, nothing is moved. Returns the folder."""
    folder = os.path.join(BACKUPS, time.strftime("%Y-%m-%d_%H%M%S"))
    left_out, items = [], []

    def skip(where, names):
        out_ = []
        for n in names:
            path = os.path.join(where, n)
            # The shell itself comes back from GitHub; sockets and pipes can't be copied
            if n in ("milkyway-shell", "node_modules") and os.path.isdir(path) and where != CONFIG:
                out_.append(n)
            elif not os.path.islink(path) and not os.path.isdir(path) and (not os.path.isfile(path) or os.path.getsize(path) > LARGE or not os.access(path, os.R_OK)):
                out_.append(n)
                left_out.append(path)
            elif os.path.isdir(path) and not os.path.islink(path) and not os.access(path, os.R_OK | os.X_OK):
                out_.append(n)
                left_out.append(path)
        return out_

    def copy(path, target):
        if not os.path.exists(path):
            return False
        if skip(os.path.dirname(path), [os.path.basename(path)]):
            return False
        os.makedirs(os.path.dirname(target), exist_ok=True)
        if os.path.isdir(path):
            shutil.copytree(path, target, symlinks=True, ignore=skip)
        else:
            shutil.copy2(path, target)
        return True

    os.makedirs(BACKUPS, mode=0o700, exist_ok=True)
    os.mkdir(folder, 0o700)              # settings may hold passwords
    for rel in KEEP:
        if copy(os.path.join(HOME, rel), os.path.join(folder, "home", rel)):
            items.append(rel)
    for path in KEEP_SYSTEM:
        copy(path, os.path.join(folder, "system", path.lstrip("/")))
    write(os.path.join(folder, "items.txt"), "".join(i + "\n" for i in items))
    if settings := out("dconf", "dump", "/"):
        write(os.path.join(folder, "dconf.ini"), settings + "\n")
    write(os.path.join(folder, "packages.txt"), out("pacman", "-Qqe") + "\n")
    unit, target = manager(), out("systemctl", "get-default") or "graphical.target"
    text = RESTORE
    for key, value in {
        "TITLE": tr("Backup made by milkyway-shell. It needs neither the shell nor a desktop: log in as text (Ctrl+Alt+F3), go to this folder, then:"),
        "LOGIN": tr("the login screen of that time starts again"),
        "SETTINGS": tr("the settings of that time come back; what is there now is put aside, not deleted"),
        "REBOOT": tr("Done. Restart the computer: reboot"), "FAILED": tr("This could not be put back"), "ASIDE": tr("What was there is now in"),
        "TARGET": shlex.quote(target), "MANAGER": "sudo systemctl enable --force " + shlex.quote(unit) if unit else f'[ ! -L {MANAGER} ] || sudo systemctl disable "$(basename "$(readlink {MANAGER})")"',
    }.items():
        text = text.replace(f"@{key}@", value)
    write(os.path.join(folder, "restore.sh"), text)
    os.chmod(os.path.join(folder, "restore.sh"), 0o755)
    write(os.path.join(folder, "README.txt"), "\n".join([
        tr("Backup made by milkyway-shell. It needs neither the shell nor a desktop: log in as text (Ctrl+Alt+F3), go to this folder, then:"), "",
        "  sh restore.sh login      " + tr("the login screen of that time starts again"),
        "  sh restore.sh settings   " + tr("the settings of that time come back; what is there now is put aside, not deleted"), "",
        tr("Login screen of that time: %s", unit or tr("none, logging in as text")), tr("Desktops of that time: %s", ", ".join(desktops()) or "-"), "",
        tr("home/: your settings. system/: settings of the system, to look things up; the shell doesn't change those. packages.txt: what was installed."),
        tr("It may hold passwords from your settings, so don't pass it on."),
        *([tr("Left out, because too large or not readable:")] + ["  " + p for p in left_out] if left_out else [])]) + "\n")
    return folder


def backup_now():
    say("Backup: %s", short(backup()))
    say("  How to get things back is in the README.txt in there.")


# --- The login screen ---

GREETER, GREETER_OFF = "/usr/local/share/milkyway-greeter", "/usr/local/bin/milkyway-greeter-off"


def greeter_setup(what, root=True):
    script = os.path.join(ROOT, "scripts/greeter-setup.sh")
    return subprocess.run((["sudo"] if root else []) + [script, what, "hu" if HU else "en"], check=False).returncode == 0


def offer_greeter():
    """The last question of the installation; whatever the answer, it can be changed later"""
    say("\nThe shell has a login screen of its own, in the look of its lock screen and with your wallpaper. Now yours is: %s", manager() or tr("none, logging in as text"))
    if not manager():
        say("  Should ours fail three times, the text console is there. To go back to that: sudo milkyway-greeter-off")
    else:
        say("  That one stays installed. It comes back by itself should ours fail three times, and with: sudo milkyway-greeter-off")
    say("  To try ours first in a window: milkyway greeter. To change your mind later: Mod+I, System, Login screen.")
    if not greeter_setup("ready", False):
        say("  So it can't be used here for now; everything else works without it.")
        return
    if "--greeter" in sys.argv or ask("Use the login screen of the shell? (no: the one you have stays)"):
        if not greeter_setup("on"):
            say("  That didn't work, so the login screen you have stays.")


def drop_greeter(dry):
    """Ours goes in any case, and first: the earlier login screen has to be back before anything else is taken away"""
    if not os.path.exists(GREETER_OFF):
        return
    say("\nThe login screen of the shell is deleted too, and the earlier one comes back: %s", kdl.read("/etc/greetd/milkyway/before").strip() or tr("none, logging in as text"))
    if not dry and subprocess.run(["sudo", GREETER_OFF, "hu" if HU else "en"], check=False).returncode:
        stop("The earlier login screen could not be put back, so nothing was removed.")


def drop_greetd(dry):
    here = sorted(installed(["greetd", "greetd-agreety"]))
    if "greetd" not in here:
        return
    if manager() == "greetd.service" and not os.path.exists(GREETER_OFF):
        say("\ngreetd stays: your own login screen runs on it.")
        return
    say("\ngreetd, which the login screen of the shell runs on, isn't needed by the shell any more. It does nothing by itself.")
    if "greetd" not in brought():
        say("  It was here before the shell.")
    if dry:
        say("  There would be a question whether it should go as well.")
    elif "--greetd" in sys.argv or ask("Remove greetd too?"):
        if not pacman("-Rs", *here):
            say("greetd stays: pacman didn't remove it.")


# --- The journal: what was there before ---

def read_journal():
    try:
        with open(JOURNAL, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def write_journal(j):
    os.makedirs(SETUP, exist_ok=True)
    write(JOURNAL + ".tmp", json.dumps(j, indent=1))
    os.replace(JOURNAL + ".tmp", JOURNAL)


def make_folder(j, path):
    """Folders that weren't there are remembered, so that they can go again"""
    if not os.path.isdir(path):
        make_folder(j, os.path.dirname(path))
        j["folders"].append(os.path.relpath(path, HOME))
        write_journal(j)
        os.mkdir(path)


def sweep():
    """Half-made configurations of an installation that was cut short"""
    for folder in {CONFIG, os.path.dirname(os.path.realpath(NIRI))}:
        for left in glob.glob(os.path.join(folder, ".milkyway-niri-*")):
            shutil.rmtree(left, ignore_errors=True)


def claim(j, path):
    """Puts away what is at the path. It is written down first, so that an interrupted installation can be undone too."""
    rel = os.path.relpath(path, HOME)
    if any(e["path"] == rel for e in j["files"]):
        return
    had = os.path.lexists(path)
    j["files"].append({"path": rel, "had": had})
    write_journal(j)
    if had:
        os.makedirs(os.path.dirname(os.path.join(ORIGINALS, rel)), exist_ok=True)
        shutil.move(path, os.path.join(ORIGINALS, rel))
    make_folder(j, os.path.dirname(path))


def place(j, path, text):
    claim(j, path)
    write(path, text)
    copy = os.path.join(PLACED, os.path.relpath(path, HOME))         # to tell later what was changed since
    os.makedirs(os.path.dirname(copy), exist_ok=True)
    write(copy, text)


def note(folder, path):
    """The same for a whole folder that goes, or is, at the path"""
    copy = os.path.join(PLACED, os.path.relpath(path, HOME))
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(folder, copy)


def link(j, path, target):
    if os.path.realpath(path) != os.path.realpath(target):
        claim(j, path)
        os.symlink(target, path)


# --- Niri ---

def valid(folder):
    """'' if Niri takes the configuration, else its complaint"""
    if not shutil.which("niri"):
        return ""
    res = subprocess.run(["niri", "validate", "-c", os.path.join(folder, "config.kdl")], capture_output=True, text=True, check=False)
    return "" if res.returncode == 0 else re.sub(r"\x1b\[[0-9;]*m", "", res.stderr).strip()[-1500:]


def walk(path, seen=None):
    """(file, its text, statement) for a configuration and everything it includes"""
    seen = set() if seen is None else seen
    path = os.path.realpath(path)
    if path in seen:
        return
    seen.add(path)
    text = kdl.read(path)
    for n in kdl.nodes(text):
        if name := kdl.included(text, n):
            yield from walk(os.path.join(os.path.dirname(path), name), seen)
        else:
            yield path, text, n


# Which program a shortcut starts depends on what is installed; the first one found is taken
CHOICES = {
    "ghostty": TERMINALS,
}


def own_programs(text):
    span = kdl.follow(text, ["binds"])
    for n in reversed(list(kdl.nodes(text, *span))):
        action = next(kdl.nodes(text, n.a, n.b), None) if n.a is not None else None
        if not action or action.word != "spawn" or os.path.basename(action.arg) == "milkyway" or shutil.which(action.arg):
            continue
        other = next((c for c in CHOICES.get(action.arg, []) if shutil.which(c)), None)
        if other:
            text = text[:n.start] + text[n.start:n.end].replace(f'"{action.arg}"', f'"{other}"') + text[n.end:]
        else:
            text = kdl.put(text, ["binds"], {n.word: None})
    return text


def own_keyboard(text):
    """The layout the system is set to"""
    status = out("localectl", "status")
    found = {k: m[1] for k in ("Layout", "Variant") if (m := re.search(rf"X11 {k}: ([\w,-]+)", status))}
    return kdl.put(text, ["input", "keyboard", "xkb"], {w.lower(): f'{w.lower()} "{found[w]}"' if w in found else None for w in ("Layout", "Variant")})


def give_user_file(folder):
    """The file for the user's own changes. Written once; from then on it is theirs. It isn't among the files of niri/,
    so that merging an update cannot get at it even by mistake."""
    path = os.path.join(folder, "user.kdl")
    if os.path.lexists(path):
        return False
    write(path, kdl.read(os.path.join(ROOT, "niri-user", "hu.kdl" if HU else "en.kdl")))
    return True


def tree(beside, folder):
    """The files of the shell as they come with it: a whole configuration, or the part that goes next to another one"""
    if not beside:
        shutil.copytree(os.path.join(ROOT, "niri"), folder, dirs_exist_ok=True)
        return
    shutil.copytree(os.path.join(ROOT, "niri-beside"), folder, dirs_exist_ok=True)
    for name in ("hyprlock.conf", "modules/rules.kdl", "modules/rules-true-colour.kdl", "modules/qt.kdl", "modules/binds/shell.kdl"):
        os.makedirs(os.path.dirname(os.path.join(folder, name)), exist_ok=True)
        shutil.copy(os.path.join(ROOT, "niri", name), os.path.join(folder, name))


def build_whole(folder):
    """Our configuration, with the screens, keyboard and mouse of the one that was there"""
    tree(False, folder)
    mod = os.path.join(folder, "modules")
    apps, inputs, outputs = (os.path.join(mod, n) for n in ("binds/apps.kdl", "input.kdl", "outputs.kdl"))
    write(apps, own_programs(kdl.read(apps)))
    old = [(n.word, text[n.start:n.end]) for _, text, n in walk(os.path.join(NIRI, "config.kdl")) if n.word in ("input", "output") and n.a is not None]
    kept = []
    for word, path in (("input", inputs), ("output", outputs)):
        blocks = [text for w, text in old if w == word]
        if not blocks:
            continue
        before = kdl.read(path)
        write(path, "// Taken over from the configuration that was here before\n" + "\n".join(blocks) + "\n")
        if valid(folder):
            write(path, before)
        else:
            kept.append(word)
    if "input" not in kept:
        write(inputs, own_keyboard(kdl.read(inputs)))
    give_user_file(folder)
    return kept


# --- Next to a configuration of the user's own ---
# It gets two lines, and nothing in it is moved or taken out. "optional" keeps Niri going even if somebody deletes the folder by hand.

MARK = "// milkyway-shell"
OFF = "// milkyway-shell keeps this off: "


def weave(text, folder):
    line = f'include optional=true "{folder}/%s.kdl" {MARK}\n'
    return line % "top" + text.rstrip("\n") + "\n" + line % "bottom"


def unweave(text):
    text = re.sub(rf'(?m)^include optional=true "[^"\n]*/(?:top|bottom)\.kdl" {re.escape(MARK)}\n?', "", text)
    return re.sub(rf"(?m)^([ \t]*){re.escape(OFF)}", r"\1", text)


# Bars, notifications and wallpapers: two of a kind get in each other's way
RIVALS = {"waybar", "ironbar", "yambar", "sfwbar", "gbar", "ags", "eww", "hyprpanel", "nwg-panel", "nwg-dock", "mako", "dunst", "swaync", "fnott",
          "swaybg", "hyprpaper", "wpaperd", "swww-daemon", "swww", "dms", "noctalia-shell", "quickshell", "qs"}


def rivals():
    """[(file, start, end, program)] of the startup lines that do what the shell does too; only those with a line to themselves"""
    found = []
    for path, text, n in walk(os.path.join(NIRI, "config.kdl")):
        if n.word not in ("spawn-at-startup", "spawn-sh-at-startup") or not n.arg:
            continue
        program = os.path.basename(n.arg.split()[0]) if n.arg.split() else ""
        first, last = text.rfind("\n", 0, n.start) + 1, (text.find("\n", n.end) + 1 or len(text) + 1) - 1
        if program in RIVALS and "\n" not in text[n.start:n.end] and not text[first:n.start].strip() and re.fullmatch(r"\s*;?\s*(//.*)?", text[n.end:last]):
            found.append((path, n.start, n.end, program))
    return found


def services():
    """The same as services of the user, which start in every desktop"""
    units = [line.split()[0] for line in out("systemctl", "--user", "list-unit-files", "--type=service", "--state=enabled", "--no-legend", "--plain").splitlines() if line.split()]
    return [u for u in units if u.removesuffix(".service") in RIVALS | {"noctalia"}]


def switch_off(text, path, found):
    for p, start, _, _ in reversed(found):
        if p == path:
            text = text[:start] + OFF + text[start:]
    return text


def trial(folder, changes=None):
    """A copy of the user's configuration with the shell in it, for Niri to judge. changes: other texts for some of its files"""
    shutil.copytree(NIRI, folder, symlinks=True, dirs_exist_ok=True, ignore=shutil.ignore_patterns(".git"))
    for path, text in (changes or {}).items():
        rel = os.path.relpath(path, os.path.realpath(NIRI))
        if not rel.startswith(".."):
            target = os.path.join(folder, rel)
            if os.path.lexists(target):
                os.unlink(target)              # never through a link into the real file
            write(target, text.replace(short(OURS), os.path.join(folder, "milkyway")))
    return folder


def taken():
    """Shortcuts of the shell that already do something else here: [(keys, what the shell would do with them)]"""
    import shortcuts
    mine, theirs = {}, {}
    shortcuts.binds(os.path.join(NIRI, "config.kdl"), set(), theirs)
    shortcuts.binds(os.path.join(ROOT, "niri/modules/binds/shell.kdl"), set(), mine)
    return [(b[0], b[3][-1][0]) for k, b in mine.items() if k in theirs and "/milkyway" not in str(theirs[k][3])]


# --- Other programs ---

def themes():
    """name, files it touches: [(path, function giving the new text from the old one)]"""
    def ours(name):
        return lambda _: kdl.read(os.path.join(ROOT, "themes", name))

    def ghostty(old):
        if re.findall(r"(?m)^\s*theme\s*=\s*(.*?)\s*$", old)[-1:] == ["milkyway"]:
            return old
        lines = [x for x in old.splitlines() if not re.match(r"\s*theme\s*=", x)]
        return "\n".join(lines + ["theme = milkyway"]) + "\n"

    def kdeglobals(old):
        if not old:
            return ours("qt/kdeglobals")(old)
        old = re.sub(r"(?m)^ColorScheme=.*\n?", "", old)
        return re.sub(r"(?m)^\[General\]$", "[General]\nColorScheme=milkyway", old, count=1) if re.search(r"(?m)^\[General\]$", old) else old + "\n[General]\nColorScheme=milkyway\n"

    def c(*p):
        return os.path.join(CONFIG, *p)

    found = []
    if has("adw-gtk-theme"):
        found.append(("GTK", [(c("gtk-3.0/gtk.css"), ours("gtk/gtk-3.css")), (c("gtk-3.0/thunar.css"), ours("gtk/thunar.css")), (c("gtk-4.0/gtk.css"), ours("gtk/gtk-4.css"))]))
    if has("qtengine") and has("darkly-bin"):
        found.append(("Qt", [(c("qtengine/config.json"), ours("qt/qtengine.json")), (c("kdeglobals"), kdeglobals)]))
    if shutil.which("ghostty"):
        # It reads both files, and config.ghostty has the last word
        found.append(("Ghostty", [(c("ghostty/config.ghostty" if os.path.exists(c("ghostty/config.ghostty")) else "ghostty/config"), ghostty)]))
    if shutil.which("yazi"):
        found.append(("Yazi", [(c("yazi/theme.toml"), lambda _: '[flavor]\ndark  = "milkyway-a"\nlight = "milkyway-a"\n')]))
    if shutil.which("starship") and shutil.which("ghostty"):
        found.append(("Starship", [(c("starship.toml"), ours("starship.toml"))]))
    if os.path.exists(c("nvim/lazyvim.json")):
        found.append(("LazyVim", [(c("nvim/lua/plugins/milkyway.lua"), ours("nvim/lazyvim.lua"))]))
    if shutil.which("qutebrowser") and os.path.exists(c("qutebrowser/config.py")):
        found.append(("qutebrowser", [(c("qutebrowser/milkyway.py"), ours("qutebrowser/milkyway.py")),
                                      (c("qutebrowser/config.py"), lambda old: old if "milkyway.py" in old else old.rstrip() + '\nconfig.source("milkyway.py")\n')]))
    # Every version of Blender has a folder of its own, there once it has been started
    versions = [v for v in (os.listdir(c("blender")) if os.path.isdir(c("blender")) else []) if re.fullmatch(r"\d+\.\d+", v) and os.path.isdir(c("blender", v, "config"))]
    if shutil.which("blender") and versions:
        newest = max(versions, key=lambda v: [int(n) for n in v.split(".")])
        found.append(("Blender", [(c("blender", newest, "scripts/startup/milkyway.py"), ours("blender/milkyway.py"))]))
    return found


def recordings():
    """Where the shell puts recordings of the screen, in the system's own folder for videos"""
    return out("bash", os.path.join(ROOT, "scripts/record.sh"), "folder")


def recordings_folder():
    if path := recordings():
        try:
            os.makedirs(path, exist_ok=True)
        except OSError:
            pass            # the recorder tries again, and says so if it can't


def wallpaper():
    """Our pictures go beside the user's own. For the first login: a picture there was, or one of ours"""
    folder, chosen = os.path.join(HOME, "Pictures/Wallpapers"), os.path.join(CONFIG, "milkyway-shell/last_wallpaper")
    def pictures():
        return sorted(p for p in glob.glob(glob.escape(folder) + "/*") if p.lower().endswith((".jpg", ".jpeg", ".png", ".webp")))
    before = pictures()
    os.makedirs(folder, exist_ok=True)
    for path in glob.glob(os.path.join(ROOT, "wallpapers/*.jpg")):       # beside the user's own, never over them
        if not os.path.lexists(os.path.join(folder, os.path.basename(path))):
            shutil.copy(path, folder)
    if os.path.exists(chosen):
        return
    nice = os.path.join(folder, "milkyway-galaxy.jpg")
    if found := before or pictures():
        write(chosen, nice if nice in found else found[0])


def neighbours(j, units):
    """What other desktops left in the settings all of them share. Theirs stays as it is; Niri gets files of its own beside it."""
    for unit in units:
        place(j, os.path.join(CONFIG, "systemd/user", unit + ".d/milkyway-shell.conf"),
              "# Written by the installer of milkyway-shell, which does the same. In other desktops this starts as before.\n"
              "[Unit]\nConditionEnvironment=!XDG_CURRENT_DESKTOP=niri\n")
    if units:
        out("systemctl", "--user", "daemon-reload")
    # A portals.conf written for one desktop counts in all of them, and would take screen sharing away from Niri
    theirs, mine = (os.path.join(CONFIG, "xdg-desktop-portal", n) for n in ("portals.conf", "niri-portals.conf"))
    packaged = kdl.read("/usr/share/xdg-desktop-portal/niri-portals.conf")
    if packaged and os.path.exists(theirs) and not os.path.exists(mine):
        place(j, mine, packaged)


def advice(others):
    """What to know before the first login"""
    if not os.path.exists("/etc/systemd/system/display-manager.service"):
        say("  There is no login screen on this computer: log in to the text console and type niri-session.")
    for name in (".bash_profile", ".zprofile", ".zlogin", ".profile", ".config/fish/config.fish"):
        start = re.search(r"(?m)^[^#\n]*\bexec\s+(?!niri)(?:uwsm|Hyprland|start-?hyprland|sway|river|labwc|wayfire|startx|startplasma|start-cosmic|dbus-run-session)\b.*$",
                          kdl.read(os.path.join(HOME, name)), re.I)
        if start:
            say("  ~/%s starts another desktop as soon as you log in: %s", name, start[0].strip())
    for path in glob.glob(os.path.join(CONFIG, "environment.d/*.conf")):
        if re.search(r"(?m)^XDG_(CURRENT|SESSION)_DESKTOP=(?!niri)", kdl.read(path)):
            say("  %s tells every desktop that it is another one. Take XDG_CURRENT_DESKTOP out of it, or programs won't know they are in Niri.", short(path))
    if out("systemctl", "is-active", "NetworkManager") == "inactive":
        busy = [n for n in ("iwd", "systemd-networkd", "connman", "dhcpcd") if out("systemctl", "is-active", n) == "active"]
        if busy:
            say("  The network is looked after by %s here. The network page of the shell needs NetworkManager; everything else works without it.", ", ".join(busy))
        else:
            say("  The network page of the shell needs a service that isn't running. To switch it on: %s", "sudo systemctl enable --now NetworkManager")
    if out("systemctl", "is-active", "bluetooth") == "inactive":
        say("  For Bluetooth its service has to run. To switch it on: %s", "sudo systemctl enable --now bluetooth")


def put_themes(j, chosen):
    for name, files in chosen:
        for path, make in files:
            text = kdl.read(path)
            new = make(text)
            if new != text:
                place(j, path, new)
        if name == "GTK":
            # gtk.css includes the shades. The shell writes them when it starts, but at the first login some programs are faster.
            import app_themes
            write(os.path.join(CONFIG, "gtk-4.0/milkyway.css"), app_themes.gtk4_shades())
            subprocess.run(["gsettings", "set", INTERFACE, "gtk-theme", "milkyway-a"], check=False)


# What the shell writes while it runs. All of it is made by the shell alone, so it can go without asking.
MADE = [
    ".local/share/themes/milkyway-[ab]", ".local/share/icons/milkyway-[ab]", ".local/share/icons/milkyway-cursor-[ab]",
    ".config/gtk-4.0/milkyway.css", ".config/qtengine/milkyway.colors", ".config/ghostty/themes/milkyway", ".config/yazi/flavors/milkyway-[ab].yazi",
    ".config/qutebrowser/startpage/milkyway.css", ".cache/milkyway_colors.json", ".cache/milkyway_wallpaper", ".cache/milkyway_thumbs",
    ".cache/milkyway_wp_*", ".cache/milkyway-updates", ".cache/milkyway-fetch", ".cache/milkyway-shell",
    ".local/state/milkyway-shell/icons.json", ".local/state/milkyway-shell/palette.json*", ".local/state/milkyway-shell/look-before.json",
    ".local/state/milkyway-shell/notifs.json", ".config/systemd/user/*.service.d/milkyway-shell.conf",
    "Pictures/Wallpapers/milkyway-*.jpg", ".config/ghostty/config.sync.bak", ".local/bin/__pycache__/milkyway-*.pyc",
]
LOOK = {"gtk-theme": "Adwaita", "icon-theme": "Adwaita", "cursor-theme": "default", "color-scheme": "default", "accent-color": "blue"}
# One line in the settings of programs with a light and a dark look of their own
LINES = {".config/luciole/config.toml": r"^color_scheme\s*=.*$", ".config/QtProject/QtCreator.ini": r"^CreatorTheme=.*$", ".config/Meltytech/Shotcut.conf": r"^theme=.*$"}


def remember(j):
    """How the desktop looked before"""
    j["gsettings"] = {k: out("gsettings", "get", INTERFACE, k) for k in LOOK}
    j["lines"] = {p: m[0] if (m := re.search(r, kdl.read(os.path.join(HOME, p)), re.M)) else None for p, r in LINES.items() if os.path.exists(os.path.join(HOME, p))}
    # Folders the shell will make when it writes the files above
    homes = set()
    for path in MADE:
        while path := os.path.dirname(path):
            homes.add(path)
    if (path := recordings()).startswith(HOME + "/"):       # removed only while nothing is in it
        rel = os.path.relpath(path, HOME)
        homes |= {rel, os.path.dirname(rel)}
    j["empty"] = sorted((p for p in homes if not os.path.isdir(os.path.join(HOME, p))), key=len, reverse=True)
    write_journal(j)


# Lines the shell has in files that belong to somebody else, for a removal without a journal
GHOSTTY = dict.fromkeys((".config/ghostty/config", ".config/ghostty/config.ghostty"), r"^[ \t]*theme[ \t]*=[ \t]*milkyway[ \t]*(?:\n|\Z)")
STRIP = {**GHOSTTY, ".config/kdeglobals": r"^ColorScheme=milkyway\n?",
         ".config/qutebrowser/config.py": r"^config\.source\([\"']milkyway\.py[\"']\)\n?", ".config/yazi/theme.toml": r"^(?:dark|light)\s*=\s*\"milkyway-[ab]\"\n?"}


# --- The commands ---

def default_config():
    """Has nobody changed the configuration Niri itself writes at its first start?"""
    try:
        with open(os.path.join(NIRI, "config.kdl"), encoding="utf-8") as f, open("/usr/share/doc/niri/default-config.kdl", encoding="utf-8") as g:
            return f.read() == g.read()
    except OSError:
        return False


def install():
    dry = "--dry-run" in sys.argv
    if os.environ.get("XDG_CONFIG_HOME", CONFIG).rstrip("/") != CONFIG:
        stop("XDG_CONFIG_HOME points elsewhere; that isn't supported yet.")
    if read_journal() is not None:
        stop("Already installed. To update: milkyway update, to remove: milkyway remove")
    if os.path.exists(os.path.join(NIRI, "modules/binds/shell.kdl")) or os.path.isdir(OURS):
        stop("~/.config/niri has the files of milkyway-shell already, so it was set up by hand. Nothing was changed.")
    if dry:
        say("A backup of your settings and of how you log in would be made first, in %s", short(BACKUPS))
        set_up(True)
        return
    try:
        folder = backup()
    except (OSError, shutil.Error) as e:
        stop("The backup could not be made (%s), so nothing was changed.", str(e)[:300])
    say("Backup of your settings and of how you log in: %s", short(folder))
    say("  How to get things back is in the README.txt in there; it works from the text console too.")
    had = brought()
    try:
        set_up(False)
    except (SystemExit, KeyboardInterrupt, EOFError):
        if brought() == had and not os.path.exists(JOURNAL) and not BEGUN:       # nothing was changed, so there is nothing to go back from
            shutil.rmtree(folder, ignore_errors=True)
            if not os.listdir(BACKUPS):
                os.rmdir(BACKUPS)
        raise


BEGUN = []


def set_up(dry):
    provide(dry)

    existing = os.path.exists(os.path.join(NIRI, "config.kdl"))
    if existing:
        problem = valid(NIRI)
        if problem:
            stop("There is a mistake in your present Niri configuration; correct it first. Nothing was changed.\n%s", problem)
    if not existing or "--replace" in sys.argv:
        beside = False
    elif "--beside" in sys.argv or "--yes" in sys.argv or (dry and not sys.stdin.isatty()):
        beside = True
    else:
        say("\nYou have a Niri configuration already.")
        beside = not default_config()
        beside = ask("Keep it, and put the shell next to it? (no: it is put aside and the shell brings its own)", beside)

    os.makedirs(CONFIG, exist_ok=True)
    sweep()
    main = os.path.realpath(os.path.join(NIRI, "config.kdl"))
    folder = tempfile.mkdtemp(prefix=".milkyway-niri-", dir=os.path.dirname(os.path.realpath(NIRI)) if beside else CONFIG)
    part = os.path.join(folder, "milkyway") if beside else folder
    j = {"mode": "beside" if beside else "whole", "root": ROOT, "files": [], "folders": [], "edits": []}
    begun = False
    try:
        os.chmod(folder, 0o755)
        kept, off, edits = [], [], {}
        if beside:
            off = rivals()
            for path in {main} | {o[0] for o in off}:
                edits[path] = switch_off(kdl.read(path), path, off)
            edits[main] = weave(edits[main], short(OURS))
            for path in edits:
                if not os.access(path, os.W_OK) or not os.access(os.path.dirname(path), os.W_OK):
                    stop("%s cannot be written, so the shell cannot be put next to it. Nothing was changed.", short(path))
            trial(folder, {**edits, os.path.join(os.path.realpath(NIRI), "config.kdl"): edits[main]})
            tree(True, part)
        else:
            kept = build_whole(folder)
        problem = valid(folder)
        if problem:
            stop("Niri doesn't accept the configuration; it is probably too old (this was made with 26.12). Nothing was changed.\n%s", problem)
        look = themes() if "--no-themes" not in sys.argv else []

        say("\nThis is what will happen:")
        bins = os.path.join(HOME, ".local/bin")
        if beside:
            say("  - the shell's part of the Niri configuration goes to %s", short(OURS))
            say("  - %s gets one line at the top and one at the end that include it; the rest stays as it is", short(main))
            if off:
                say("  - these do what the shell does too, so they are kept from starting until it is removed: %s", ", ".join(dict.fromkeys(o[3] for o in off)))
            busy = taken()
            if busy:
                say("  - these shortcuts are yours already and stay so; the shell would have used them for: %s", ", ".join(f"{k} ({what})" for k, what in busy))
        elif os.path.lexists(NIRI):
            say("  - %s is put aside and replaced by the one of milkyway-shell", short(NIRI))
            if kept:
                say("    (your screen, keyboard and mouse settings are kept; your own shortcuts and window rules aren't)")
        else:
            say("  - %s is created", short(NIRI))
        say("  - the milkyway command goes to %s", short(bins))
        others, units = desktops(), services()
        if units:
            say("  - these services do what the shell does too, so they no longer start in Niri (in other desktops they do): %s", ", ".join(units))
        if look:
            say("  - after another question these take the colours of the shell: %s", ", ".join(n for n, _ in look))
        say("  - what gets replaced is kept in %s; \"milkyway remove\" puts it all back", short(ORIGINALS))
        if dry:
            say("\nThis was a dry run; nothing was changed.")
            return
        if not ask("\nGo ahead?", True):
            stop("All right, nothing was changed.")
        if look and others:
            say("\nThose programs would wear the colours of the shell in %s too, not only in Niri.", ", ".join(others))
        chosen = look if look and ask("Should the shell colour those programs too?", not others) else []
        if not any(n == "Qt" for n, _ in chosen):
            os.unlink(os.path.join(part, "modules/qt.kdl"))

        begun = True
        BEGUN.append(True)
        write_journal(j)
        remember(j)
        tree(beside, BASE)
        note(part if beside else folder, OURS if beside else NIRI)
        if beside:
            claim(j, OURS)
            shutil.move(part, OURS)
            for path, text in edits.items():
                keep = os.path.join(ORIGINALS, "edited", os.path.relpath(path, "/"))
                os.makedirs(os.path.dirname(keep), exist_ok=True)
                shutil.copy2(path, keep)
                j["edits"].append(path)
                write_journal(j)
                rewrite(path, text)
        else:
            claim(j, NIRI)
            os.rename(folder, NIRI)
        spare()
        link(j, os.path.join(CONFIG, "quickshell/milkyway-shell"), ROOT)
        link(j, os.path.join(bins, "milkyway"), os.path.join(ROOT, "bin/milkyway"))
        if shutil.which("fastfetch"):
            link(j, os.path.join(bins, "milkyway-fetch"), os.path.join(ROOT, "fastfetch/milkyway-fetch"))
        prefs = os.path.join(CONFIG, "milkyway-shell/prefs.json")
        if not os.path.exists(prefs):
            os.makedirs(os.path.dirname(prefs), exist_ok=True)
            # Icons and cursor are settings of all desktops together, so where there are others they wait to be switched on
            write(prefs, json.dumps({"lang": "hu" if HU else "en", **({"ownIcons": False, "ownCursor": False} if others and not chosen else {})}))
        wallpaper()
        recordings_folder()
        neighbours(j, units)
        put_themes(j, chosen)
    except (OSError, shutil.Error, KeyboardInterrupt) as e:
        if begun:
            say("\nSomething went wrong (%s), so everything is put back.", str(e) or type(e).__name__)
            failed = undo(j)[0]
            if failed:           # the originals have to stay then
                say("\nThese could not be put back:")
                print("  " + "\n  ".join(failed))
                stop("The originals are still in %s. Run \"milkyway remove\" once that is sorted out.", short(ORIGINALS))
            shutil.rmtree(SETUP, ignore_errors=True)
        sys.exit(1)
    finally:
        shutil.rmtree(folder, ignore_errors=True)

    say("\nThe shell is installed.")
    say("  All shortcuts: Mod+F1, settings: Mod+I. Put your wallpapers in ~/Pictures/Wallpapers.")
    if not beside:
        say("  Shortcuts, startup programs and window rules of your own: ~/.config/niri/user.kdl. Updates never touch it.")
    clash = [p for p in ("waybar", "mako", "dunst", "swaync", "fnott", "hyprpaper", "swww-daemon", "swayidle", "hypridle", "polkit-gnome-au", "gammastep", "wlsunset") if out("pgrep", "-x", p)]
    if clash:
        say("  These are running and may clash with the shell if they start by themselves: %s", ", ".join(clash))
    advice(others)
    if bins not in os.environ.get("PATH", "").split(":"):
        say("  For the milkyway command %s has to be on your PATH.", short(bins))
    offer_greeter()
    say("\nDone. Now restart the computer yourself when it suits you, then choose Niri when logging in. The installer doesn't restart it.")


def spare():
    """A copy of the uninstaller, in case the folder of the shell is deleted by hand"""
    folder = os.path.join(SETUP, "uninstaller")
    for name in ("scripts/setup.py", "scripts/kdl.py", "lang/hu-setup.json", "uninstall.sh"):
        os.makedirs(os.path.dirname(os.path.join(folder, name)), exist_ok=True)
        shutil.copy(os.path.join(ROOT, name), os.path.join(folder, name))


def merge(mine, base, new):
    """Three-way: their changes and ours; None where both changed the same lines"""
    if not shutil.which("git"):
        return None
    with tempfile.TemporaryDirectory() as d:
        names = [os.path.join(d, n) for n in ("mine", "base", "new")]
        for n, text in zip(names, (mine, base, new)):
            write(n, text)
        res = subprocess.run(["git", "merge-file", "-p", *names], capture_output=True, text=True, check=False)
    return res.stdout if res.returncode == 0 else None


def version():
    try:
        with open(os.path.join(ROOT, "VERSION"), encoding="utf-8") as f:
            return f.read().strip()
    except OSError:
        return ""


def update():
    if "--no-pull" not in sys.argv and os.path.isdir(os.path.join(ROOT, ".git")):
        if out("git", "-C", ROOT, "status", "--porcelain"):
            stop("You changed files of the shell itself; commit or stash that first.")
        was = version()
        if subprocess.run(["git", "-C", ROOT, "pull", "--ff-only"], check=False).returncode:
            stop("The new version could not be fetched. Nothing was changed.")
        os.environ["MILKYWAY_WAS"] = was
        os.execv(sys.executable, [sys.executable, os.path.join(ROOT, "scripts/setup.py"), "update", "--no-pull"])
    was, now = os.environ.get("MILKYWAY_WAS"), version()
    say("Version: %s", f"{was} → {now}" if was and was != now else now)
    beside = os.path.isdir(OURS)
    here = OURS if beside else NIRI
    as_it_came = untouched(here)
    with tempfile.TemporaryDirectory() as fresh:
        tree(beside, fresh)
        if not os.path.isdir(BASE):
            # Set up by hand: from here on we know what the files looked like
            os.makedirs(SETUP, exist_ok=True)
            shutil.copytree(fresh, BASE)
            say("The Niri configuration wasn't merged this time: with a manual setup there is no telling which version you started from. From the next update on it will be.")
            check()
            return
        wrong = valid(NIRI)
        if wrong:
            stop("There is a mistake in your present Niri configuration; correct it, then update again. Nothing was overwritten.\n%s", wrong)
        change, clash = {}, []
        for path in sorted(glob.glob(fresh + "/**", recursive=True)):
            rel = os.path.relpath(path, fresh)
            if not os.path.isfile(path) or rel == "user.kdl":           # the latter is never ours to touch
                continue
            new, base, mine = kdl.read(path), kdl.read(os.path.join(BASE, rel)), kdl.read(os.path.join(here, rel))
            known, present = os.path.exists(os.path.join(BASE, rel)), os.path.exists(os.path.join(here, rel))
            if new == base or new == mine or (known and not present):
                continue
            text = new if not present or mine == base else (merge(mine, base, new) if known else None)
            if text is None:
                clash.append(rel)
            elif text != mine:
                change[rel] = text
        if change:
            with tempfile.TemporaryDirectory() as d:
                copy = trial(os.path.join(d, "niri"), {p: kdl.read(p) for p in {os.path.join(os.path.realpath(NIRI), "config.kdl")}} if beside else None)
                for rel, text in change.items():
                    target = os.path.join(copy, "milkyway", rel) if beside else os.path.join(copy, rel)
                    os.makedirs(os.path.dirname(target), exist_ok=True)
                    write(target, text)
                problem = valid(copy)
            if problem:
                stop("The merged Niri configuration would be invalid, so nothing was overwritten:\n%s", problem)
            kept = os.path.join(SETUP, "before-update-" + time.strftime("%Y%m%d-%H%M%S"))
            for rel, text in change.items():
                target = os.path.join(here, rel)
                os.makedirs(os.path.dirname(target), exist_ok=True)
                if os.path.exists(target):
                    os.makedirs(os.path.dirname(os.path.join(kept, rel)), exist_ok=True)
                    shutil.copy2(target, os.path.join(kept, rel))
                write(target + ".milkyway-tmp", text)
                shutil.copymode(os.path.join(fresh, rel), target + ".milkyway-tmp")
                os.replace(target + ".milkyway-tmp", target)
            say("Updated in the Niri configuration: %s\n  what they were before: %s", ", ".join(change), short(kept))
        if not beside and give_user_file(NIRI):
            say("A new file for changes of your own: ~/.config/niri/user.kdl (it explains itself; updates never touch it)")
        for rel in clash:
            shutil.copy2(os.path.join(fresh, rel), os.path.join(here, rel + ".new"))
            say("You changed the same lines here, so yours stayed: %s; the new version is next to it: %s", rel, rel + ".new")
        shutil.rmtree(BASE)
        shutil.copytree(fresh, BASE)
        if as_it_came:
            note(here, here)
        if read_journal() is not None:
            spare()
    recordings_folder()
    check()
    if greeter_is_old():
        say("\nThe login screen has a new version too. It gets it with: milkyway greeter on")
    say("\nDone. The new version starts after \"milkyway restart\" or at the next login.")


def greeter_is_old():
    """The login screen runs from a copy that only root can renew. Does it differ from what is here now?"""
    if not os.path.isdir(GREETER):
        return False
    parts = [p for name in ("greeter.qml", "greeter/*.qml", "lock/*.qml", "core/*.qml", "components/*.qml", "scripts/greeter*") for p in glob.glob(os.path.join(ROOT, name))]
    return any(kdl.read(p) != kdl.read(os.path.join(GREETER, os.path.relpath(p, ROOT))) for p in parts)


def quit_shell(root):
    """Otherwise it would write its files again right after they are gone"""
    path = os.path.join(root, "shell.qml")
    pids, pid = [], None
    for line in out("quickshell", "list", "--all").splitlines():
        if m := re.match(r"\s*Process ID: (\d+)", line):
            pid = int(m[1])
        elif (m := re.match(r"\s*Config path: (.*)", line)) and pid and os.path.realpath(m[1]) == os.path.realpath(path):
            pids.append(pid)
    for pid in pids:
        try:
            os.kill(pid, signal.SIGTERM)
        except OSError:
            pass
    for _ in range(40):
        if not any(os.path.exists(f"/proc/{p}") for p in pids):
            break
        time.sleep(0.1)


def same_but_for_colours(a, b):
    """The shell itself keeps some of the files it was given up to date"""
    a, b = (re.sub(r'("iconTheme":\s*")[^"]*', r"\1", re.sub(r"milkyway-[ab]\b", "milkyway", t)) for t in (a, b))
    return a == b


def untouched(folder):
    """Is there nothing in this folder of the Niri configuration but what was installed, and what the shell itself writes into it?"""
    def look(path):
        return re.sub(r"#[0-9A-Fa-f]{6,8}\b|(?<=opacity )[\d.]+|(?<=blur )\w+", "", kdl.read(path))
    for path in glob.glob(folder + "/**", recursive=True):
        first = os.path.join(PLACED, os.path.relpath(path, HOME))
        if not os.path.isfile(path) or path.endswith((".sync.bak", "/modules/cursor.kdl", "/modules/backdrop.kdl", "/modules/game.kdl")):
            continue
        if not os.path.exists(first) or look(path) != look(first):
            return False
    return True


def kde_parts(text):
    """kdeglobals taken apart: what the shell sets in there, and the rest"""
    ini = configparser.RawConfigParser(strict=False, delimiters=("=",))
    ini.optionxform = str
    ini.read_string(text)
    ours, rest = {}, {}
    for name in ini.sections():
        for k, v in ini[name].items():
            mine = name.startswith("Colors:") or (name, k) in (("General", "ColorScheme"), ("Icons", "Theme"))
            (ours if mine else rest).setdefault(name, {})[k] = v
    return ours, rest


def take_out(rel, now, then, original):
    """A file that was changed since it was put there, without what came from the shell. None if that can't be told apart."""
    if rel in GHOSTTY:
        line = re.search(r"(?m)^\s*theme\s*=.*$", original)
        return re.sub(r"(?m)^theme = milkyway\n?", lambda _: line[0] + "\n" if line else "", now)
    if rel == ".config/kdeglobals":
        try:
            (_, rest), (theirs, before) = kde_parts(now), kde_parts(original)
        except configparser.Error:
            return None
        if rest == before:
            return original
        for name, keys in theirs.items():
            rest.setdefault(name, {}).update(keys)
        return "\n".join(f"[{name}]\n" + "".join(f"{k}={v}\n" for k, v in keys.items()) for name, keys in rest.items())
    return merge(now, then, original) if original else None


def undo(j):
    """Everything back to how it was. Returns what couldn't be done, and where the files went that were changed since."""
    failed, saved = [], []
    aside = os.path.join(STATE, "removed-" + time.strftime("%Y%m%d-%H%M%S"))
    while os.path.exists(aside):
        aside += "-2"

    def keep(path):
        target = os.path.join(aside, os.path.relpath(path, HOME))
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.move(path, target)
        saved.append(path)

    for path in list(j.get("edits", [])):
        try:
            if os.path.exists(path):
                text = kdl.read(path)
                if unweave(text) != text:
                    rewrite(path, unweave(text))
            j["edits"].remove(path)
            write_journal(j)
        except OSError as e:
            failed.append(f"{short(path)}: {e.strerror}")
    for e in reversed(list(j["files"])):
        path, original, copy = (os.path.join(d, e["path"]) for d in (HOME, ORIGINALS, PLACED))
        try:
            # Interrupted before it was put away? Then what is there is still the original
            if not (e["had"] and not os.path.lexists(original)):
                merged = None
                if os.path.islink(path):
                    if (os.path.realpath(path) + "/").startswith(os.path.realpath(j.get("root", ROOT)) + "/"):
                        os.unlink(path)
                    else:
                        keep(path)
                elif os.path.isdir(path):
                    ours = untouched(path)
                    if ours:
                        shutil.rmtree(path)
                    else:
                        keep(path)
                elif os.path.lexists(path):
                    now = kdl.read(path)
                    then = now if e.get("same") else kdl.read(copy)
                    if same_but_for_colours(now, then):
                        os.unlink(path)
                    else:
                        # Changed since: what the user added stays, what came from here goes
                        first = kdl.read(original) if e["had"] else ""
                        merged = take_out(e["path"], now, then, first)
                        if merged == first:
                            os.unlink(path)
                        else:
                            keep(path)
                if e["had"]:
                    shutil.move(original, path)
                    if merged is not None and merged != first:
                        rewrite(path, merged)
                elif merged:
                    write(path, merged)
            j["files"].remove(e)
            write_journal(j)
        except (OSError, shutil.Error) as err:
            failed.append(f"~/{e['path']}: {getattr(err, 'strerror', None) or err}")
    for pattern in MADE:
        for path in glob.glob(os.path.join(HOME, pattern)):
            shutil.rmtree(path, ignore_errors=True) if os.path.isdir(path) and not os.path.islink(path) else os.unlink(path)
            if os.path.basename(os.path.dirname(path)) == "__pycache__" and not os.listdir(os.path.dirname(path)):
                os.rmdir(os.path.dirname(path))
    for path in glob.glob(os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/nowhere", "milkyway-*")):
        if os.path.isfile(path):
            os.unlink(path)
    # Ghostty complains about a theme that is gone, so that line goes even where it was written by hand
    for rel in {*j.get("strip", []), *GHOSTTY}:
        path = os.path.join(HOME, rel)
        text = kdl.read(path)
        new = re.sub(STRIP[rel], "", text, flags=re.M)
        if new != text:
            rewrite(path, new)
    for rel, line in j.get("lines", {}).items():
        path, rule = os.path.join(HOME, rel), LINES.get(rel)
        text = kdl.read(path)
        if rule and re.search(rule, text, re.M):
            new = re.sub(rule, lambda _: line, text, count=1, flags=re.M) if line else re.sub(rule + r"\n?", "", text, count=1, flags=re.M)
            if new != text:
                rewrite(path, new)
    for key, value in j.get("gsettings", {}).items():
        now = out("gsettings", "get", INTERFACE, key)
        # A theme that was picked meanwhile is the user's own choice
        if value and now != value and (key in ("color-scheme", "accent-color") or now.startswith("'milkyway")):
            subprocess.run(["gsettings", "set", INTERFACE, key, LOOK[key] if value.startswith("'milkyway") else value], check=False)
    out("systemctl", "--user", "daemon-reload")          # some of the files may have been about services
    for path in sorted({*j["folders"], *j.get("empty", [])}, key=len, reverse=True):
        try:
            os.rmdir(os.path.join(HOME, path))
        except OSError:
            pass                 # something else lives there by now, or it was never made
    sweep()
    return failed, saved, aside


def disposable(root):
    """May the folder of the shell go? Not if there is work in it that exists nowhere else."""
    if not os.path.isfile(os.path.join(root, "shell.qml")) or not os.path.isdir(os.path.join(root, ".git")):
        return False
    ahead = subprocess.run(["git", "-C", root, "log", "--branches", "--not", "--remotes", "--oneline"], capture_output=True, text=True, check=False)
    return ahead.returncode == 0 and not ahead.stdout and not out("git", "-C", root, "status", "--porcelain") and not out("git", "-C", root, "stash", "list")


def by_hand():
    """What a journal would say, for a shell that was set up without the installer: only what can be told to be the shell's"""
    j = {"mode": "unknown", "root": ROOT, "files": [], "folders": [], "edits": []}

    def add(path):
        j["files"].append({"path": os.path.relpath(path, HOME), "had": False})
    if os.path.isdir(OURS):
        add(OURS)
    elif os.path.exists(os.path.join(NIRI, "modules/binds/shell.kdl")):
        add(NIRI)
    j["edits"] = [p for p in {p for p, _, _ in walk(os.path.join(NIRI, "config.kdl"))} | {os.path.realpath(os.path.join(NIRI, "config.kdl"))}
                  if os.path.exists(p) and unweave(kdl.read(p)) != kdl.read(p)]
    for path in (os.path.join(CONFIG, "quickshell/milkyway-shell"), os.path.join(HOME, ".local/bin/milkyway"), os.path.join(HOME, ".local/bin/milkyway-fetch")):
        if os.path.islink(path) and ("milkyway-shell" in os.path.realpath(path) or os.path.realpath(path).startswith(ROOT)):
            add(path)
    for theirs, ours in ((".config/gtk-3.0/gtk.css", "gtk/gtk-3.css"), (".config/gtk-3.0/thunar.css", "gtk/thunar.css"), (".config/gtk-4.0/gtk.css", "gtk/gtk-4.css"),
                         (".config/starship.toml", "starship.toml"), (".config/nvim/lua/plugins/milkyway.lua", "nvim/lazyvim.lua"),
                         (".config/qutebrowser/milkyway.py", "qutebrowser/milkyway.py")):
        text = kdl.read(os.path.join(HOME, theirs))
        if text and text == kdl.read(os.path.join(ROOT, "themes", ours)):
            add(os.path.join(HOME, theirs))
            j["files"][-1]["same"] = True
    for path in glob.glob(os.path.join(CONFIG, "blender/*/scripts/startup/milkyway.py")):
        add(path)
    j["gsettings"] = {k: f"'{v}'" for k, v in LOOK.items() if out("gsettings", "get", INTERFACE, k).startswith("'milkyway")}
    # Single lines in files that are otherwise the user's
    j["strip"] = [p for p, r in STRIP.items() if re.search(r, kdl.read(os.path.join(HOME, p)), re.M)]
    return j


def drop_niri(dry):
    """Niri isn't ours to take along without being told to"""
    if not installed(["niri"]):
        return
    others = desktops()
    print()
    if "niri" in brought():
        say("Niri was installed together with the shell.")
    else:
        say("Niri was here before the shell.")
    if others:
        say("Without it you can still log in to: %s", ", ".join(others))
    else:
        say("CAREFUL: no other desktop to log in to was found on this computer. Without Niri only the text console may be left.")
    if dry:
        say("  There would be a question whether Niri should go as well.")
    elif "--niri" in sys.argv or ask("Remove Niri itself too?"):
        if pacman("-Rs", "niri"):
            if os.environ.get("NIRI_SOCKET"):
                say("Niri goes on running until you log out.")
        else:
            say("Niri stays: pacman didn't remove it.")


def drop_packages(dry):
    rest = sorted(installed([p for p in brought() if p not in ("niri", "greetd", "greetd-agreety")]))
    if not rest:
        return
    say("\nThese packages were installed for the shell. Other programs may have come to use them since; what a package needs is never removed:")
    print("  " + " ".join(rest))
    if not dry and ("--packages" in sys.argv or ask("Remove them too?")):
        pacman("-Rsu", *rest)


def finish(dry, made=()):
    """Niri and the packages, then the folders that weren't there before and are empty by now"""
    drop_greeter(dry)
    drop_greetd(dry)
    drop_niri(dry)
    drop_packages(dry)
    if dry:
        return
    if os.path.exists(BROUGHT):
        os.unlink(BROUGHT)
    for path in (STATE, os.path.join(CONFIG, "quickshell"), *sorted((os.path.join(HOME, p) for p in made), key=len, reverse=True)):
        try:
            os.rmdir(path)
        except OSError:
            pass


def remove():
    dry = "--dry-run" in sys.argv
    j = read_journal()
    if j is None:
        j = by_hand()
        if not j["files"] and not j["edits"]:
            if brought():               # the installation was called off after the packages
                finish(dry)
                return
            stop("milkyway-shell isn't installed here. Nothing was changed.")
        say("The shell was set up without its installer, so what was there before is unknown. What belongs to the shell goes; your changes are kept aside.")
    root = j.get("root", ROOT)
    say("\nThese are put back, or go away if they weren't there before:")
    for e in j["files"]:
        print("  ~/" + e["path"])
    for path in j.get("edits", []):
        print("  " + tr("%s (only the lines of the shell)", short(path)))
    for path in j.get("strip", []):
        print("  " + tr("%s (only the lines of the shell)", "~/" + path))
    say("The themes, icons and caches the shell has made go too, its clipboard history among them.")
    settings = os.path.join(CONFIG, "milkyway-shell")
    if dry:
        drop_greeter(True)
        drop_greetd(True)
        drop_niri(True)
        drop_packages(True)
        say("\nThis was a dry run; nothing was changed.")
        return
    if os.path.exists(GREETER_OFF):
        say("The login screen of the shell is deleted as well, and the one you had before comes back. This asks for your password.")
    if not ask("Go ahead?", True):
        stop("All right, nothing was changed.")
    drop_greeter(False)
    everything = "--all" in sys.argv or ask("Delete the settings and the folder of the shell as well?")
    quit_shell(root)
    failed, saved, aside = undo(j)
    if failed:
        say("\nThese could not be put back:")
        print("  " + "\n  ".join(failed))
        stop("The originals are still in %s. Run it again once that is sorted out.", short(ORIGINALS))
    shutil.rmtree(SETUP, ignore_errors=True)
    problem = valid(NIRI) if os.path.exists(os.path.join(NIRI, "config.kdl")) else ""
    if problem:
        say("\nNiri finds a mistake in the configuration that is in place now:\n%s", problem)
    say("\nThe shell is removed.")
    if saved:
        say("  What was changed in these since is kept in %s: %s", short(aside), ", ".join(short(p) for p in saved))
    if everything:
        shutil.rmtree(settings, ignore_errors=True)
        if disposable(root):
            os.chdir(HOME)
            shutil.rmtree(root)
        elif os.path.isdir(root):
            say("  The folder of the shell stays, because it has changes that exist nowhere else: %s", short(root))
    else:
        say("  Still there, delete them if you like: %s", ", ".join(short(p) for p in (root, settings) if os.path.isdir(p)))
    say("  Default programs and startup programs you picked in Settings stay as well; they are settings of the desktop.")
    finish(False, {*j["folders"], *j.get("empty", [])})
    if os.path.isdir(BACKUPS):
        say("  The backup from the installation stays too: %s", short(BACKUPS))
    say("\nDone. Restart the computer yourself when it suits you, so that everything starts the way it did before.")


if __name__ == "__main__":
    if os.geteuid() == 0:
        language()
        stop("Don't run this as root; it asks for your password when it needs it.")
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    language()
    known = {"install": {"--dry-run", "--yes", "--beside", "--replace", "--no-themes", "--anyway", "--greeter"}, "update": {"--no-pull"},
             "remove": {"--dry-run", "--yes", "--all", "--niri", "--greetd", "--packages"}, "check": set(), "backup": set()}
    if command not in known or set(sys.argv[2:]) - known[command] - {"--lang=hu", "--lang=en"}:
        sys.exit(__doc__)
    try:
        if command == "install":
            choose_language()
    except (KeyboardInterrupt, EOFError):
        stop("\nInterrupted.")
    if command in ("install", "check") and (reason := unfit()):
        print(reason)
        sys.exit(1)
    try:
        code = {"install": install, "update": update, "remove": remove, "check": check, "backup": backup_now}[command]()
    except (KeyboardInterrupt, EOFError):
        stop("\nInterrupted.")
    sys.exit(1 if command == "check" and not code else 0)
