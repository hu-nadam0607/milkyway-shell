#!/bin/sh
# Sets milkyway-shell up for the current user. Never needs root, and never installs packages: it only says which are missing.
#   ./install.sh [--dry-run] [--yes] [--no-themes] [--anyway]
command -v python3 >/dev/null || { echo "python3 is missing / hiányzik: sudo pacman -S python"; exit 1; }
exec python3 "$(dirname "$(readlink -f "$0")")/scripts/setup.py" install "$@"
