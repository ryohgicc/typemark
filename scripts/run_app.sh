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
echo "If this is the first launch, choose Request Permission from the TypeMark menu bar item,"
echo "or run: TYPEMARK_ROOT=\"${TYPEMARK_ROOT:-$HOME/Documents/TypeMark QA Logs}\" scripts/permission_setup.sh"
echo
dist/TypeMark.app/Contents/Resources/typemark health
