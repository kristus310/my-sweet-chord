#!/usr/bin/env bash
# Removes the installed app. Your songs (~/Documents/my_sweet_chord) are kept.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/app_id.sh"
PREFIX="${PREFIX:-$HOME/.local}"

rm -rf "$PREFIX/share/my-sweet-chord"
rm -f "$PREFIX/bin/my-sweet-chord"
rm -f "$PREFIX/share/applications/$APP_ID.desktop"
for s in 16 24 32 48 64 128 256 512; do rm -f "$PREFIX/share/icons/hicolor/${s}x${s}/apps/$APP_ID.png"; done
rm -f "$PREFIX/share/icons/hicolor/scalable/apps/$APP_ID.svg"
update-desktop-database "$PREFIX/share/applications" 2>/dev/null || true
echo "Removed $APP_NAME. Your songs in ~/Documents/my_sweet_chord were not touched."
