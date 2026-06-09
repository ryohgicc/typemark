#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_EXECUTABLE="$ROOT_DIR/dist/TypeMark.app/Contents/MacOS/TypeMarkApp"

cd "$ROOT_DIR"

swift test
swift build
scripts/check_no_network.sh
scripts/prepare_manual_qa.sh --dry-run
scripts/build_app.sh
codesign --verify --deep --strict dist/TypeMark.app
swift run typemark health
swift run typemark stats --month "$(date +%Y-%m)"
swift run typemark cleanup --keep-days 90 --dry-run

if [[ "${1:-}" == "--launch-smoke" ]]; then
  open dist/TypeMark.app
  sleep 3
  if ! pgrep -fl "$APP_EXECUTABLE" >/dev/null; then
    echo "TypeMark launch smoke failed: process not found" >&2
    exit 1
  fi
  pkill -f "$APP_EXECUTABLE" || true
fi
