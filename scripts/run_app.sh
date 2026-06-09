#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

scripts/build_app.sh
open dist/TypeMark.app

echo "TypeMark launched from: $ROOT_DIR/dist/TypeMark.app"
echo
echo "If this is the first launch, open TypeMark from the menu bar,"
echo "then grant Accessibility permission in macOS Privacy & Security."
echo
swift run typemark health
