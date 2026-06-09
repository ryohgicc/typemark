#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESULT_FILE="$ROOT_DIR/docs/manual-qa-result.md"
AREA=""
RESULT=""
NOTES=""
OVERALL_RESULT=""

usage() {
  echo "Usage: scripts/record_manual_qa_result.sh [--result-file PATH] --area NAME --result Pass|Fail|Blocked|Not\\ Run --notes TEXT" >&2
  echo "       scripts/record_manual_qa_result.sh [--result-file PATH] --overall-result Pass|Fail|Blocked|In\\ Progress" >&2
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --result-file)
      RESULT_FILE="${2:-}"
      shift 2
      ;;
    --area)
      AREA="${2:-}"
      shift 2
      ;;
    --result)
      RESULT="${2:-}"
      shift 2
      ;;
    --notes)
      NOTES="${2:-}"
      shift 2
      ;;
    --overall-result)
      OVERALL_RESULT="${2:-}"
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

if [[ -n "$OVERALL_RESULT" ]]; then
  if [[ -n "$AREA" || -n "$RESULT" || -n "$NOTES" ]]; then
    usage
    exit 2
  fi
  case "$OVERALL_RESULT" in
    Pass|Fail|Blocked|"In Progress") ;;
    *)
      usage
      exit 2
      ;;
  esac
elif [[ -z "$AREA" || -z "$RESULT" || -z "$NOTES" ]]; then
  usage
  exit 2
fi

if [[ -n "$RESULT" ]]; then
  case "$RESULT" in
    Pass|Fail|Blocked|"Not Run") ;;
    *)
      usage
      exit 2
      ;;
  esac
fi

if [[ ! -f "$RESULT_FILE" ]]; then
  echo "Manual QA result file not found: $RESULT_FILE" >&2
  exit 1
fi

tmp_file="$(mktemp "${TMPDIR:-/tmp}/typemark-manual-qa.XXXXXX")"
if [[ -n "$OVERALL_RESULT" ]]; then
  awk -v result="$OVERALL_RESULT" '
    BEGIN { updated = 0 }
    /^- Overall result: / {
      print "- Overall result: " result
      updated = 1
      next
    }
    { print }
    END {
      if (!updated) {
        exit 42
      }
    }
  ' "$RESULT_FILE" >"$tmp_file" || {
    status=$?
    rm -f "$tmp_file"
    if [[ "$status" == 42 ]]; then
      echo "Manual QA overall result line not found." >&2
    fi
    exit 1
  }
  mv "$tmp_file" "$RESULT_FILE"
  echo "Recorded manual QA overall result: $OVERALL_RESULT"
  exit 0
fi

awk -F '|' -v area="$AREA" -v result="$RESULT" -v notes="$NOTES" '
  function trim(value) {
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
    return value
  }
  BEGIN {
    updated = 0
    gsub(/\|/, "\\|", notes)
  }
  /^\|/ {
    row_area = trim($2)
    if (row_area == area) {
      print "| " area " | " result " | " notes " |"
      updated = 1
      next
    }
  }
  {
    print
  }
  END {
    if (!updated) {
      exit 42
    }
  }
' "$RESULT_FILE" >"$tmp_file" || {
  status=$?
  rm -f "$tmp_file"
  if [[ "$status" == 42 ]]; then
    echo "Manual QA area not found: $AREA" >&2
  fi
  exit 1
}
mv "$tmp_file" "$RESULT_FILE"

echo "Recorded manual QA result: $AREA=$RESULT"
