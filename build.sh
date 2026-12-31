#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
BIN="$(swift build -c release --show-bin-path)/BlockPlanner"
APP="BlockPlanner.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/BlockPlanner"
cp Info.plist "$APP/Contents/Info.plist"
cp -R Sources/BlockPlanner/Resources/. "$APP/Contents/Resources/"
# SwiftPM resource bundle, if present
BIN_DIR="$(swift build -c release --show-bin-path)"
for bundle in "$BIN_DIR"/*.bundle; do
  [ -e "$bundle" ] && cp -R "$bundle" "$APP/Contents/Resources/"
done
codesign --force --deep --sign - "$APP" || true
echo "Built $APP"
echo "Run it with: open $APP"
