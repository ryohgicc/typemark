#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INFO_PLIST="$ROOT_DIR/Resources/TypeMarkApp/Info.plist"
APP_SOURCE="$ROOT_DIR/Sources/TypeMarkApp/TypeMarkApp.swift"
SETTINGS_SOURCE="$ROOT_DIR/Sources/TypeMarkApp/SettingsView.swift"

lsui_element="$(plutil -extract LSUIElement raw "$INFO_PLIST")"
if [[ "$lsui_element" != "1" && "$lsui_element" != "true" ]]; then
  echo "App shell guard failed: LSUIElement must be 1 for a menu bar app without Dock icon." >&2
  exit 1
fi

if ! rg -q "MenuBarExtra" "$APP_SOURCE"; then
  echo "App shell guard failed: TypeMarkApp.swift must define a MenuBarExtra scene." >&2
  exit 1
fi

for item in "Pause Recording" "Open Today's Log" "Open Logs Folder" "Request Permission" "Open Privacy Settings" "Settings" "Quit"; do
  if ! rg -q "$item" "$APP_SOURCE"; then
    echo "App shell guard failed: missing menu item '$item'." >&2
    exit 1
  fi
done

if ! rg -q "ScrollView" "$SETTINGS_SOURCE"; then
  echo "App shell guard failed: SettingsView must use ScrollView so diagnostics and controls remain reachable." >&2
  exit 1
fi

echo "App shell guard passed: menu bar scene and LSUIElement are configured."
