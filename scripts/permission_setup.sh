#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QA_ROOT="${TYPEMARK_ROOT:-$HOME/Documents/TypeMark QA Logs}"
WAIT=false
RUN_SMOKE=false

usage() {
  echo "Usage: scripts/permission_setup.sh [--wait] [--run-smoke]" >&2
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --wait)
      WAIT=true
      shift
      ;;
    --run-smoke)
      WAIT=true
      RUN_SMOKE=true
      shift
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

cd "$ROOT_DIR"

scripts/build_app.sh >/dev/null
launchctl setenv TYPEMARK_ROOT "$QA_ROOT"
open dist/TypeMark.app
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

echo "TypeMark launched from: $ROOT_DIR/dist/TypeMark.app"
echo "Using TYPEMARK_ROOT=$QA_ROOT"
echo
echo "Enable TypeMark in macOS Privacy & Security > Accessibility."
echo "Then rerun: TYPEMARK_ROOT=\"$QA_ROOT\" scripts/capture_smoke.sh"
echo

doctor() {
  TYPEMARK_ROOT="$QA_ROOT" dist/TypeMark.app/Contents/Resources/typemark doctor
}

doctor

if [[ "$WAIT" != true ]]; then
  exit 0
fi

echo
echo "Waiting for Accessibility permission. Press Ctrl-C to stop."
for _ in {1..120}; do
  if doctor | tee /tmp/typemark-permission-doctor.txt | rg -q "accessibility=pass"; then
    echo
    echo "Accessibility permission detected."
    if [[ "$RUN_SMOKE" == true ]]; then
      TYPEMARK_ROOT="$QA_ROOT" scripts/capture_smoke.sh
    fi
    exit 0
  fi
  sleep 2
done

echo "Timed out waiting for Accessibility permission." >&2
exit 1
