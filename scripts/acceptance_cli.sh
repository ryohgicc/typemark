#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_ROOT="$(cd "${TMPDIR:-/tmp}" && pwd)"
SANDBOX="$(mktemp -d "$TEMP_ROOT/typemark-acceptance.XXXXXX")"
export TYPEMARK_ROOT="$SANDBOX/TypeMark Logs"

cleanup() {
  rm -rf "$SANDBOX"
}
trap cleanup EXIT

cd "$ROOT_DIR"

swift build -c release -Xswiftc -gnone --product typemark >/dev/null
TYPEMARK_CLI="$ROOT_DIR/.build/release/typemark"

log_path="$("$TYPEMARK_CLI" diagnose)"
if [[ "$log_path" != "$TYPEMARK_ROOT/"* ]]; then
  echo "Diagnostic log was not written under TYPEMARK_ROOT: $log_path" >&2
  exit 1
fi

log_file="$log_path"
today="$(basename "$log_file" .md)"
month="${today%-*}"
stats_file="$TYPEMARK_ROOT/stats/$month.json"

if ! rg -q "TypeMark diagnostic sample" "$log_file"; then
  echo "Diagnostic sample missing from $log_file" >&2
  exit 1
fi

cat >>"$log_file" <<'EOF'

## 09:00-09:01 - Acceptance Fixture
_Redaction Fixture_

contact qa@example.com password=not-real-secret token=ghp_1234567890abcdefghijklmnop
EOF

markdown_output="$("$TYPEMARK_CLI" export --from "$today" --through "$today" --format markdown)"
exported_markdown="$(printf '%s\n' "$markdown_output" | tail -n 1)"

if [[ ! -f "$exported_markdown" ]]; then
  echo "Markdown export missing: $exported_markdown" >&2
  exit 1
fi

if rg -q "qa@example.com|not-real-secret|ghp_1234567890abcdefghijklmnop" "$exported_markdown"; then
  echo "Redacted markdown export leaked sensitive fixture content." >&2
  exit 1
fi

if ! rg -q "\[REDACTED:email\]|\[REDACTED:secret\]|\[REDACTED:token\]" "$exported_markdown"; then
  echo "Redacted markdown export did not include redaction markers." >&2
  exit 1
fi

zip_output="$("$TYPEMARK_CLI" export --from "$today" --through "$today" --format zip)"
exported_zip="$(printf '%s\n' "$zip_output" | tail -n 1)"

if [[ ! -f "$exported_zip" ]]; then
  echo "ZIP export missing: $exported_zip" >&2
  exit 1
fi

health_output="$("$TYPEMARK_CLI" health)"
if ! printf '%s\n' "$health_output" | rg -q "root=$TYPEMARK_ROOT"; then
  echo "Health output did not report TYPEMARK_ROOT." >&2
  echo "$health_output" >&2
  exit 1
fi

runtime_output="$("$TYPEMARK_CLI" runtime-status)"
if ! printf '%s\n' "$runtime_output" | rg -q "runtimeStatus=missing"; then
  echo "Runtime status should be missing before the app writes it." >&2
  echo "$runtime_output" >&2
  exit 1
fi

doctor_output="$("$TYPEMARK_CLI" doctor)"
if ! printf '%s\n' "$doctor_output" | rg -q "readyForCapture=false"; then
  echo "Doctor output should report capture as not ready before the app writes runtime status." >&2
  echo "$doctor_output" >&2
  exit 1
fi

stats_output="$("$TYPEMARK_CLI" stats --month "$month")"
if ! printf '%s\n' "$stats_output" | rg -q "apps=TypeMark Diagnostics"; then
  echo "Stats output did not include diagnostic app distribution." >&2
  echo "$stats_output" >&2
  exit 1
fi

cleanup_output="$("$TYPEMARK_CLI" cleanup --keep-days 0 --dry-run)"
if ! printf '%s\n' "$cleanup_output" | rg -q "dryRun=true"; then
  echo "Cleanup dry-run output was unexpected." >&2
  echo "$cleanup_output" >&2
  exit 1
fi

if [[ ! -f "$log_file" || ! -f "$stats_file" ]]; then
  echo "Dry-run cleanup removed files unexpectedly." >&2
  exit 1
fi

echo "CLI acceptance passed with TYPEMARK_ROOT=$TYPEMARK_ROOT"
