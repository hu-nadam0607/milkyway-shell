#!/bin/sh
# Installs milkyway-shell for the current user, on Arch Linux and systems based on it. It makes a backup first. Missing
# packages, Niri among them, are installed with pacman after a question. At the end it asks whether to use the login screen of the shell;
# everything else happens in the home folder. Written down in full in docs/INSTALL.md.
#   ./install.sh [--dry-run] [--yes] [--beside | --replace] [--no-themes] [--anyway] [--greeter] [--lang=hu | --lang=en]
command -v python3 >/dev/null || { echo "Python is missing, and this script needs it / Hiányzik a Python, pedig ehhez kell: sudo pacman -S python"; exit 1; }
exec python3 "$(dirname "$(readlink -f "$0")")/scripts/setup.py" install "$@"
