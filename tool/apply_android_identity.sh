#!/usr/bin/env bash
# Run once from anywhere inside the project. Gives the Android app its own
# application ID (so it installs NEXT TO your old prototype, not over it), its
# name, and its launcher icon (adaptive + themed/monochrome).
set -euo pipefail
cd "$(dirname "$0")/.."

ANDROID_ID="io.github.kristus310.mysweetchord"
LABEL="My Sweet Chord"

GRADLE="$(ls android/app/build.gradle.kts android/app/build.gradle 2>/dev/null | head -n1 || true)"
MANIFEST="android/app/src/main/AndroidManifest.xml"
[ -n "$GRADLE" ] && [ -f "$MANIFEST" ] || { echo "android/ folder not found. Run this inside the project."; exit 1; }

sed -i -E "s/applicationId[[:space:]]*=?[[:space:]]*\"[^\"]*\"/applicationId = \"$ANDROID_ID\"/" "$GRADLE"
sed -i -E "s/android:label=\"[^\"]*\"/android:label=\"$LABEL\"/" "$MANIFEST"
cp -r tool/android_res/. android/app/src/main/res/

echo "--- $GRADLE"
grep -n "applicationId\|namespace" "$GRADLE"
echo "--- $MANIFEST"
grep -n "android:label\|android:icon" "$MANIFEST"
echo "--- icons"
ls android/app/src/main/res/mipmap-anydpi-v26 android/app/src/main/res/mipmap-xxxhdpi
echo "Done. Now run:  flutter run --release -d <your phone id>"
