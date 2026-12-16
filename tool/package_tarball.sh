#!/usr/bin/env bash
# Builds a release and packs it into dist/my-sweet-chord-linux-<arch>.tar.gz,
# which you can copy to another PC and install with ./install.sh (no Flutter
# needed there). It only runs on systems at least as new as the one that built
# it, so if it fails on the other PC, build from source there instead.
set -euo pipefail
cd "$(dirname "$0")/.."

export PATH="$(echo "$PATH" | tr ':' '\n' | grep -v 'ccache' | paste -sd:)"

flutter pub get
flutter build linux --release
BUNDLE="$(ls -d build/linux/*/release/bundle | head -n1)"
ARCH="$(basename "$(dirname "$(dirname "$BUNDLE")")")"
NAME="my-sweet-chord-linux-$ARCH"

rm -rf "dist/$NAME"
mkdir -p "dist/$NAME/tool"
cp -r "$BUNDLE" "dist/$NAME/bundle"
cp -r assets/icon "dist/$NAME/icon"
cp tool/app_id.sh tool/_install_files.sh tool/uninstall_linux.sh "dist/$NAME/tool/"
cat > "dist/$NAME/install.sh" <<'INSTALL'
#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
exec "$HERE/tool/_install_files.sh" "$HERE/bundle" "$HERE/icon"
INSTALL
cp tool/uninstall_linux.sh "dist/$NAME/uninstall.sh"
sed -i 's#source "$HERE/app_id.sh"#source "$HERE/tool/app_id.sh"#' "dist/$NAME/uninstall.sh"
chmod +x "dist/$NAME/install.sh" "dist/$NAME/uninstall.sh" "dist/$NAME/tool/"*.sh

tar -C dist -czf "dist/$NAME.tar.gz" "$NAME"
echo "Created dist/$NAME.tar.gz"
echo "On the other PC: tar xzf $NAME.tar.gz && cd $NAME && ./install.sh"
echo "It needs GTK 3 and ALSA installed (Debian: libgtk-3-0 libasound2)."
