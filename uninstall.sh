#!/bin/sh
# Removes milkyway-shell and puts back what was there before. Asks separately whether its settings, Niri itself, and the
# packages that came with it should go too. If the folder of the shell is gone already, there is a copy of this in
# ~/.local/state/milkyway-shell/setup/uninstaller.
#   ./uninstall.sh [--dry-run] [--yes] [--all] [--niri] [--packages]
command -v python3 >/dev/null || { echo "Python is missing, and this script needs it: sudo pacman -S python"; exit 1; }
exec python3 "$(dirname "$(readlink -f "$0")")/scripts/setup.py" remove "$@"
