#!/bin/sh
# Installs milkyway-shell for the current user, on Arch Linux and systems based on it. Missing packages, Niri among them, are installed with
# pacman after a question; everything else happens in the home folder.
#   ./install.sh [--dry-run] [--yes] [--beside | --replace] [--no-themes] [--anyway]
command -v python3 >/dev/null || { echo "Python is missing, and this script needs it: sudo pacman -S python"; exit 1; }
exec python3 "$(dirname "$(readlink -f "$0")")/scripts/setup.py" install "$@"
