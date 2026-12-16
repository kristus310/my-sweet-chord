#!/usr/bin/env bash
# Builds a release version of the app from this project and installs it for
# the current user. Needs Flutter and the Linux build tools (see below).
set -euo pipefail
cd "$(dirname "$0")/.."

# Fedora's ccache shims confuse the native audio build, so keep them out of PATH.
export PATH="$(echo "$PATH" | tr ':' '\n' | grep -v 'ccache' | paste -sd:)"

flutter pub get
flutter build linux --release
BUNDLE="$(ls -d build/linux/*/release/bundle | head -n1)"
exec tool/_install_files.sh "$BUNDLE" assets/icon
