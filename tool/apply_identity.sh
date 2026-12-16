#!/usr/bin/env bash
# Run from anywhere inside the project (safe to run again after editing app_id.sh).
# Gives the Linux app its window title and application ID, and sets version 1.0.0.
set -euo pipefail
cd "$(dirname "$0")/.."
source tool/app_id.sh

[ -f linux/CMakeLists.txt ] || { echo "linux/ folder not found. Run this inside the project."; exit 1; }

sed -i "s/set(APPLICATION_ID \"[^\"]*\")/set(APPLICATION_ID \"$APP_ID\")/" linux/CMakeLists.txt
sed -i -E "s/(gtk_(header_bar|window)_set_title\([^,]+, )\"[^\"]*\"/\1\"$APP_NAME\"/" linux/runner/my_application.cc
sed -i 's/^version: .*/version: 1.0.0+1/' pubspec.yaml

echo "--- linux/CMakeLists.txt"
grep -n "APPLICATION_ID" linux/CMakeLists.txt | head -3
echo "--- linux/runner/my_application.cc (window titles)"
grep -n "set_title" linux/runner/my_application.cc || echo "No title lines found. Please paste: grep -n title linux/runner/my_application.cc"
echo "--- pubspec.yaml"
grep -n "^version" pubspec.yaml
echo "Done. Now run tool/install_linux.sh"
