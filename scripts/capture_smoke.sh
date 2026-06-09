#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
QA_ROOT="${TYPEMARK_ROOT:-$HOME/Documents/TypeMark QA Logs}"
PHRASE="typemark smoke $(date +%Y%m%d%H%M%S)"
DAY="$(date +%Y-%m-%d)"
LOG_FILE="$QA_ROOT/$DAY.md"
TIMEOUT_BIN="$(command -v gtimeout || true)"

run_with_timeout() {
  local seconds="$1"
  shift
  if [[ -n "$TIMEOUT_BIN" ]]; then
    "$TIMEOUT_BIN" "$seconds" "$@"
  else
    "$@" &
    local pid="$!"
    local elapsed=0
    while kill -0 "$pid" 2>/dev/null; do
      if (( elapsed >= seconds )); then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
        return 124
      fi
      sleep 1
      elapsed=$((elapsed + 1))
    done
    wait "$pid"
  fi
}

cd "$ROOT_DIR"

scripts/build_app.sh >/dev/null
launchctl setenv TYPEMARK_ROOT "$QA_ROOT"
open dist/TypeMark.app

for _ in {1..20}; do
  if pgrep -f "dist/TypeMark.app/Contents/MacOS/TypeMarkApp|TypeMark.app/Contents/MacOS/TypeMarkApp" >/dev/null; then
    break
  fi
  sleep 0.5
done

if ! pgrep -f "dist/TypeMark.app/Contents/MacOS/TypeMarkApp|TypeMark.app/Contents/MacOS/TypeMarkApp" >/dev/null; then
  echo "TypeMark is not running." >&2
  exit 1
fi

doctor_output="$(TYPEMARK_ROOT="$QA_ROOT" dist/TypeMark.app/Contents/Resources/typemark doctor || true)"
if printf '%s\n' "$doctor_output" | rg -q "accessibility=actionRequired"; then
  printf '%s\n' "$doctor_output" >&2
  echo "TypeMark does not have Accessibility permission." >&2
  echo "Choose Request Permission from the TypeMark menu bar item, or run scripts/permission_setup.sh --run-smoke." >&2
  exit 1
fi

if ! run_with_timeout 5 osascript <<'APPLESCRIPT'
tell application "System Events" to return UI elements enabled
APPLESCRIPT
then
  echo "System Events automation is not available." >&2
  echo "Grant automation/accessibility permission for your terminal app, then rerun this script." >&2
  exit 1
fi

if ! run_with_timeout 15 osascript <<APPLESCRIPT
tell application "TextEdit"
  activate
  make new document
end tell
delay 1
tell application "System Events"
  keystroke "$PHRASE"
  key code 36
end tell
delay 2
APPLESCRIPT
then
  echo "Could not automate TextEdit keyboard input." >&2
  echo "Grant Accessibility/Automation permission for your terminal app, then rerun this script." >&2
  exit 1
fi

run_with_timeout 5 osascript <<'APPLESCRIPT' || true
tell application "TypeMark" to quit
APPLESCRIPT

for _ in {1..20}; do
  doctor_output="$(TYPEMARK_ROOT="$QA_ROOT" dist/TypeMark.app/Contents/Resources/typemark doctor || true)"
  if printf '%s\n' "$doctor_output" | rg -q "accessibility=actionRequired"; then
    printf '%s\n' "$doctor_output" >&2
    echo "TypeMark does not have Accessibility permission." >&2
    echo "Choose Request Permission from the TypeMark menu bar item, or run scripts/permission_setup.sh --run-smoke." >&2
    exit 1
  fi

  if [[ -f "$LOG_FILE" ]] && rg -q --fixed-strings "$PHRASE" "$LOG_FILE"; then
    scripts/update_manual_qa_capture_result.sh --phrase "$PHRASE" --log "$LOG_FILE"
    echo "Capture smoke passed."
    echo "phrase=$PHRASE"
    echo "log=$LOG_FILE"
    exit 0
  fi
  sleep 0.5
done

echo "Capture smoke did not find the typed phrase in today's log." >&2
echo "phrase=$PHRASE" >&2
echo "log=$LOG_FILE" >&2
echo "If this is the first run, grant Accessibility permission to TypeMark or run scripts/permission_setup.sh --run-smoke." >&2
exit 1
