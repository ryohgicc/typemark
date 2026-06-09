#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIGURATION="${CONFIGURATION:-release}"
APP_NAME="TypeMark"
APP_DIR="$ROOT_DIR/dist/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
INFO_PLIST="$ROOT_DIR/Resources/TypeMarkApp/Info.plist"

cd "$ROOT_DIR"

if pgrep -f "$APP_DIR/Contents/MacOS/TypeMarkApp" >/dev/null; then
  pkill -f "$APP_DIR/Contents/MacOS/TypeMarkApp" || true
  for _ in {1..20}; do
    if ! pgrep -f "$APP_DIR/Contents/MacOS/TypeMarkApp" >/dev/null; then
      break
    fi
    sleep 0.25
  done
fi

swift build -c "$CONFIGURATION" -Xswiftc -gnone --product TypeMarkApp
swift build -c "$CONFIGURATION" -Xswiftc -gnone --product typemark

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp ".build/$CONFIGURATION/TypeMarkApp" "$MACOS_DIR/TypeMarkApp"
cp ".build/$CONFIGURATION/typemark" "$RESOURCES_DIR/typemark"
cp "$INFO_PLIST" "$CONTENTS_DIR/Info.plist"

chmod +x "$MACOS_DIR/TypeMarkApp" "$RESOURCES_DIR/typemark"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --sign - "$APP_DIR" >/dev/null
fi

echo "$APP_DIR"
