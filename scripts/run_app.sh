#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

scripts/build_app.sh

if [[ -n "${TYPEMARK_ROOT:-}" ]]; then
  launchctl setenv TYPEMARK_ROOT "$TYPEMARK_ROOT"
  echo "Using TYPEMARK_ROOT=$TYPEMARK_ROOT"
fi

open dist/TypeMark.app

echo "TypeMark launched from: $ROOT_DIR/dist/TypeMark.app"
echo
echo "If this is the first launch, open TypeMark from the menu bar,"
echo "then grant Accessibility permission in macOS Privacy & Security."
echo
dist/TypeMark.app/Contents/Resources/typemark health
