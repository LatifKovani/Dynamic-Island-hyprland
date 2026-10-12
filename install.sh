#!/usr/bin/env bash
set -e
ISLAND_DIR="${1:-/usr/share/tide-island}"
mkdir -p ~/.local/bin ~/.config/tide-theme/themes
chmod +x "$ISLAND_DIR/scripts/tide-theme"
ln -sf "$ISLAND_DIR/scripts/tide-theme" ~/.local/bin/tide-theme
python3 "$ISLAND_DIR/scripts/tide-theme" apply "${2:-nord}"
