#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESULT_FILE="$ROOT_DIR/docs/manual-qa-result.md"

usage() {
  echo "Usage: scripts/check_manual_qa_result.sh [--result-file PATH]" >&2
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --result-file)
      RESULT_FILE="${2:-}"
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

if [[ ! -f "$RESULT_FILE" ]]; then
  echo "Manual QA result file not found: $RESULT_FILE" >&2
  exit 1
fi

required_pass=(
  "Accessibility permission flow"
  "Global capture test"
  "Pause and resume"
  "Quit save"
)

missing=0
for area in "${required_pass[@]}"; do
  if ! awk -F '|' -v area="$area" '
    $2 ~ "^[[:space:]]*" area "[[:space:]]*$" &&
    $3 ~ "^[[:space:]]*Pass[[:space:]]*$" { found = 1 }
    END { exit(found ? 0 : 1) }
  ' "$RESULT_FILE"; then
    echo "Manual QA gate missing Pass: $area" >&2
    missing=1
  fi
done

if rg -q "\\| (Not Run|Blocked|Fail) \\|" "$RESULT_FILE"; then
  echo "Manual QA result still contains Not Run, Blocked, or Fail rows." >&2
  missing=1
fi

if ! rg -q "^- Overall result: Pass$" "$RESULT_FILE"; then
  echo "Manual QA sign-off must be exactly: - Overall result: Pass" >&2
  missing=1
fi

if (( missing != 0 )); then
  exit 1
fi

echo "Manual QA result gate passed: $RESULT_FILE"
