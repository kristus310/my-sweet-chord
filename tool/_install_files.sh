#!/usr/bin/env bash
# Copies a built bundle + icons + launcher into ~/.local (no sudo needed).
# Usage: _install_files.sh <bundle dir> <icon dir>
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
source "$HERE/app_id.sh"

BUNDLE="${1:?bundle dir missing}"
ICONS="${2:?icon dir missing}"
PREFIX="${PREFIX:-$HOME/.local}"
APP_DIR="$PREFIX/share/my-sweet-chord"
MARKER="$APP_DIR/.installed-by-my-sweet-chord"

[ -x "$BUNDLE/my_sweet_chord" ] || { echo "No my_sweet_chord program in $BUNDLE"; exit 1; }

# Never delete a folder this installer did not create (e.g. an older prototype).
if [ -e "$APP_DIR" ] && [ ! -f "$MARKER" ]; then
  echo "STOP: $APP_DIR already exists and was not made by this installer."
  echo "It may be your old prototype. Move or delete it yourself, then run this again."
  exit 1
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR" "$PREFIX/bin" "$PREFIX/share/applications"
cp -r "$BUNDLE"/. "$APP_DIR"/
touch "$MARKER"
ln -sf "$APP_DIR/my_sweet_chord" "$PREFIX/bin/my-sweet-chord"

for s in 16 24 32 48 64 128 256 512; do
  install -Dm644 "$ICONS/png/icon_$s.png" "$PREFIX/share/icons/hicolor/${s}x${s}/apps/$APP_ID.png"
done
install -Dm644 "$ICONS/icon.svg" "$PREFIX/share/icons/hicolor/scalable/apps/$APP_ID.svg"

cat > "$PREFIX/share/applications/$APP_ID.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=$APP_NAME
GenericName=Chord and theory workbench
Comment=Identify chords, find voicings and keys, and write songs
Exec=$APP_DIR/my_sweet_chord
Icon=$APP_ID
Terminal=false
Categories=Audio;AudioVideo;Music;Education;
Keywords=guitar;chord;chords;music;theory;songwriting;
StartupWMClass=$APP_ID
DESKTOP

update-desktop-database "$PREFIX/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f -t "$PREFIX/share/icons/hicolor" 2>/dev/null || true
if command -v kbuildsycoca6 >/dev/null 2>&1; then kbuildsycoca6 >/dev/null 2>&1 || true; fi

echo
echo "Installed $APP_NAME to $APP_DIR"
echo "Find it in the application menu, or run: $PREFIX/bin/my-sweet-chord"
