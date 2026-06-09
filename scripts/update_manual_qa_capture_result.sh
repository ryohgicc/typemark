#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESULT_FILE="$ROOT_DIR/docs/manual-qa-result.md"
PHRASE=""
LOG_FILE=""

usage() {
  echo "Usage: scripts/update_manual_qa_capture_result.sh [--result-file PATH] --phrase TEXT --log PATH" >&2
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --result-file)
      RESULT_FILE="${2:-}"
      shift 2
      ;;
    --phrase)
      PHRASE="${2:-}"
      shift 2
      ;;
    --log)
      LOG_FILE="${2:-}"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage
      exit 2
      ;;
  esac
done

if [[ -z "$PHRASE" || -z "$LOG_FILE" ]]; then
  usage
  exit 2
fi

if [[ ! -f "$RESULT_FILE" ]]; then
  echo "Manual QA result file not found: $RESULT_FILE" >&2
  exit 1
fi

tmp_file="$(mktemp "${TMPDIR:-/tmp}/typemark-qa-result.XXXXXX")"
awk -v phrase="$PHRASE" -v log_file="$LOG_FILE" '
  BEGIN {
    capture = "| Global capture test | Pass | `scripts/capture_smoke.sh` captured `" phrase "` in `" log_file "`. |"
    quit = "| Quit save | Pass | Covered by successful `scripts/capture_smoke.sh`; captured text was still present after quitting TypeMark. |"
  }
  /^\| Accessibility permission flow \| Not Run \| \|$/ {
    print "| Accessibility permission flow | Pass | Capture smoke reached the input phase, which requires TypeMark Accessibility permission. |"
    next
  }
  /^\| Global capture test \| (Blocked|Not Run) \|/ {
    print capture
    next
  }
  /^\| Quit save \| (Blocked|Not Run) \|/ {
    print quit
    next
  }
  /^- Follow-up issues: Accessibility permission, menu bar visual smoke, privacy-skip UI smoke, pause\/resume, export UI smoke, cleanup UI smoke, and rerunning `scripts\/capture_smoke.sh` after permission is granted\.$/ {
    print "- Follow-up issues: menu bar visual smoke, privacy-skip UI smoke, pause/resume, export UI smoke, and cleanup UI smoke."
    next
  }
  { print }
' "$RESULT_FILE" >"$tmp_file"
mv "$tmp_file" "$RESULT_FILE"

echo "Updated manual QA capture result: $RESULT_FILE"
