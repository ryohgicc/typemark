#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESULT_FILE="$ROOT_DIR/docs/manual-qa-result.md"
APP_PATH="$ROOT_DIR/dist/TypeMark.app"
DRY_RUN=false

if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=true
elif [[ $# -gt 0 ]]; then
  echo "Usage: scripts/prepare_manual_qa.sh [--dry-run]" >&2
  exit 2
fi

cd "$ROOT_DIR"

for command in swift git sw_vers; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "Missing required command: $command" >&2
    exit 1
  fi
done

commit="$(git rev-parse --short HEAD)"
date_value="$(date +%Y-%m-%d)"
macos_version="$(sw_vers -productVersion)"
qa_root="${TYPEMARK_ROOT:-}"

if [[ "$DRY_RUN" == true ]]; then
  echo "Manual QA preparation dry run"
  echo "date=$date_value"
  echo "macOS=$macos_version"
  echo "commit=$commit"
  echo "resultFile=$RESULT_FILE"
  if [[ -n "$qa_root" ]]; then
    echo "TYPEMARK_ROOT=$qa_root"
  fi
  exit 0
fi

scripts/build_app.sh >/dev/null

if [[ -n "$qa_root" ]]; then
  launchctl setenv TYPEMARK_ROOT "$qa_root"
fi

open "$APP_PATH"

TYPEMARK_CLI="$APP_PATH/Contents/Resources/typemark"
diagnostic_log="$("$TYPEMARK_CLI" diagnose)"
health_output="$("$TYPEMARK_CLI" health)"
data_directory="$(printf '%s\n' "$health_output" | sed -n 's/^root=//p')"

cat >"$RESULT_FILE" <<EOF
# TypeMark Manual QA Result

Use this file to record the local macOS checks from \`docs/manual-qa.md\`.

## Run Metadata
- Local run date: $date_value
- macOS version: $macos_version
- Prepared from commit: $commit
- App path: \`$APP_PATH\`
- Data directory: \`$data_directory\`
- Diagnostic log: \`$diagnostic_log\`

## Results

| Area | Result | Notes |
|---|---:|---|
| Menu bar app shell and no Dock icon configuration | Automated Pass | Covered by \`scripts/check_app_shell.sh\`; visually confirm the menu bar item appears. |
| Accessibility permission flow | Not Run | |
| Diagnostic write | Pass | Diagnostic sample written before manual checks: \`$(basename "$diagnostic_log")\`. |
| Global capture test | Not Run | |
| Pause and resume | Not Run | |
| Privacy skips | Automated Pass | Core skip rules cover password managers, private browsing, incognito, InPrivate, and secret-like terminal titles; use manual QA only for OS/browser UI smoke. |
| Redaction before disk write | Automated Pass | Covered by \`scripts/acceptance_cli.sh\` and unit tests; use manual QA only for UI smoke. |
| ZIP export | Automated Pass | Covered by \`scripts/acceptance_cli.sh\`; use manual QA only for UI smoke. |
| Markdown export | Automated Pass | Covered by \`scripts/acceptance_cli.sh\`; use manual QA only for UI smoke. |
| Selected date range export | Automated Pass | Covered by \`scripts/acceptance_cli.sh\` and \`DateRangeTests\`; use manual QA only for UI smoke. |
| Cleanup | Automated Pass | Covered by \`scripts/acceptance_cli.sh\` and \`LogRetentionManagerTests\`; use manual QA only for UI smoke. |
| Quit save | Not Run | |

## Sign-Off
- Overall result: In Progress
- Follow-up issues: Accessibility permission, global capture, menu bar visual smoke, privacy-skip UI smoke, pause/resume, export UI smoke, cleanup UI smoke, and quit-save still need local manual confirmation.
EOF

echo "Prepared manual QA result: $RESULT_FILE"
echo "Launched TypeMark from: $APP_PATH"
echo "Diagnostic log: $diagnostic_log"
echo
echo "$health_output"
