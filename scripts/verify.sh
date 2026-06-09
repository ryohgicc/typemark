#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_EXECUTABLE="$ROOT_DIR/dist/TypeMark.app/Contents/MacOS/TypeMarkApp"
TEMP_ROOT="$(cd "${TMPDIR:-/tmp}" && pwd)"
VERIFY_ROOT="$(mktemp -d "$TEMP_ROOT/typemark-verify.XXXXXX")"

cleanup() {
  rm -rf "$VERIFY_ROOT"
}
trap cleanup EXIT

cd "$ROOT_DIR"

swift test -Xswiftc -gnone
swift build -Xswiftc -gnone
scripts/check_no_network.sh
scripts/check_app_shell.sh
scripts/prepare_manual_qa.sh --dry-run
fixture_result="$VERIFY_ROOT/manual-qa-result.md"
cp docs/manual-qa-result.md "$fixture_result"
scripts/update_manual_qa_capture_result.sh --result-file "$fixture_result" --phrase "typemark smoke fixture" --log "$VERIFY_ROOT/2026-06-10.md"
rg -q "Global capture test \\| Pass" "$fixture_result"
rg -q "Quit save \\| Pass" "$fixture_result"
scripts/record_manual_qa_result.sh --result-file "$fixture_result" --area "Pause and resume" --result Pass --notes "fixture pause evidence"
rg -q "Pause and resume \\| Pass \\| fixture pause evidence" "$fixture_result"
scripts/record_manual_qa_result.sh --result-file "$fixture_result" --area "Pause and resume" --result Pass --notes "left | right"
rg -qF 'left \| right' "$fixture_result"
scripts/record_manual_qa_result.sh --result-file "$fixture_result" --overall-result Pass
rg -q "^- Overall result: Pass$" "$fixture_result"
if scripts/check_manual_qa_result.sh --result-file docs/manual-qa-result.md >/dev/null 2>&1; then
  echo "Manual QA result is complete."
else
  echo "Manual QA result is not complete yet; continuing automated verification."
fi
scripts/permission_setup.sh --bad-option >/dev/null 2>&1 && {
  echo "permission_setup.sh accepted an invalid option." >&2
  exit 1
}
scripts/acceptance_cli.sh
scripts/build_app.sh
codesign --verify --deep --strict dist/TypeMark.app
TYPEMARK_ROOT="$VERIFY_ROOT/logs" dist/TypeMark.app/Contents/Resources/typemark diagnose >/dev/null
TYPEMARK_ROOT="$VERIFY_ROOT/logs" dist/TypeMark.app/Contents/Resources/typemark health
TYPEMARK_ROOT="$VERIFY_ROOT/logs" dist/TypeMark.app/Contents/Resources/typemark runtime-status
TYPEMARK_ROOT="$VERIFY_ROOT/logs" dist/TypeMark.app/Contents/Resources/typemark doctor
TYPEMARK_ROOT="$VERIFY_ROOT/logs" dist/TypeMark.app/Contents/Resources/typemark stats --month "$(date +%Y-%m)"
TYPEMARK_ROOT="$VERIFY_ROOT/logs" dist/TypeMark.app/Contents/Resources/typemark cleanup --keep-days 90 --dry-run

if [[ "${1:-}" == "--launch-smoke" ]]; then
  open dist/TypeMark.app
  sleep 3
  if ! pgrep -fl "$APP_EXECUTABLE" >/dev/null; then
    echo "TypeMark launch smoke failed: process not found" >&2
    exit 1
  fi
  pkill -f "$APP_EXECUTABLE" || true
fi
