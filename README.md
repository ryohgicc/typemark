# TypeMark

TypeMark is a macOS-first local typing journal. It runs as a menu bar utility, reconstructs text from the user's own keyboard input, filters sensitive content locally, and writes readable Markdown logs for later productivity analysis.
Sensitive windows such as password managers and detectable private/incognito browser contexts are skipped, and TypeMark records skipped counts without storing skipped text.

## Run From Source

```bash
swift run TypeMarkApp
```

The menu bar item opens controls for pause/resume, settings, today's log, the logs folder, and export.
It also shows recent runtime status: last input time, last save time, today's saved word count, and the most recent error.
Settings shows a readiness doctor, local data health, current-month stats, filtered/skipped privacy counts, cleanup for data older than 90 days, ZIP or Markdown export for the last seven days or a selected date range, redacted or original export content, recent export/cleanup results, and a privacy-safe capture test status without displaying typed characters.

## Build A Local App

```bash
scripts/build_app.sh
open dist/TypeMark.app
```

Or build, launch, and print the active data directory in one step:

```bash
scripts/run_app.sh
```

On first launch, use `Request Permission` from the TypeMark menu bar item, then enable TypeMark in macOS Privacy & Security > Accessibility.
When you return to TypeMark after granting permission, the app refreshes its permission state automatically; if macOS still shows the old state, quit and reopen the app bundle.
Use `Write Diagnostic Sample` before and after granting permission to confirm the local log pipeline is working.
Use [docs/manual-qa.md](docs/manual-qa.md) for the full local macOS validation checklist.
Use [docs/v1-audit.md](docs/v1-audit.md) to review v1 requirement coverage and remaining manual verification.

To prepare a local manual QA run, build and launch the app, write a diagnostic sample, and prefill `docs/manual-qa-result.md`:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/prepare_manual_qa.sh
```

To open the Accessibility permission flow and optionally wait for permission before running capture smoke:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/permission_setup.sh
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/permission_setup.sh --run-smoke
```

## Logs And Export

Print the active log directory:

```bash
swift run typemark logs
```

Export a redacted ZIP:

```bash
swift run typemark export --from 2024-01-01 --through 2024-01-07
```

Export redacted Markdown files:

```bash
swift run typemark export --from 2024-01-01 --through 2024-01-07 --format markdown
```

Export original, unredacted Markdown files:

```bash
swift run typemark export --from 2024-01-01 --through 2024-01-07 --format markdown --redaction none
```

Date ranges use `yyyy-MM-dd` and must have `--from` before or equal to `--through`.

Write a diagnostic sample to today's log:

```bash
swift run typemark diagnose
```

Delete logs, stats, and exports older than a cutoff:

```bash
swift run typemark cleanup --before 2024-01-01 --dry-run
swift run typemark cleanup --before 2024-01-01
swift run typemark cleanup --keep-days 90
```

Show local data health:

```bash
swift run typemark health
```

Show the app's privacy-safe runtime status:

```bash
swift run typemark runtime-status
```

Run the local readiness doctor:

```bash
swift run typemark doctor
```

Show monthly productivity stats:

```bash
swift run typemark stats --month 2024-01
```

Logs default to `~/Documents/TypeMark/`. In this development checkout, TypeMark may use `~/Documents/TypeMark Logs/` to avoid colliding with the source directory on case-insensitive filesystems.
For isolated development, app QA, or acceptance checks, set `TYPEMARK_ROOT=/path/to/logs` before running scripts or the `typemark` CLI.

## Verify

```bash
scripts/verify.sh
scripts/verify.sh --launch-smoke
```

After granting Accessibility permission to TypeMark, run the local capture smoke test:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/capture_smoke.sh
```

On success, the smoke test also updates `docs/manual-qa-result.md` for Accessibility permission, global capture, and quit-save evidence.

If capture fails, run `TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" swift run typemark doctor` to see the current local blocker.

Before calling the local v1 run complete, make the remaining manual checklist rows pass and run:

```bash
scripts/record_manual_qa_result.sh --area "Pause and resume" --result Pass --notes "Paused text absent; resumed text present; pause duration updated."
scripts/record_manual_qa_result.sh --overall-result Pass
scripts/check_manual_qa_result.sh
```

For global keyboard capture and Accessibility permission validation, follow [docs/manual-qa.md](docs/manual-qa.md).
For requirement-by-requirement v1 coverage, see [docs/v1-audit.md](docs/v1-audit.md).

## Current Limits

- Real keyboard capture still requires local macOS Accessibility approval.
- IME and rich-text reconstruction are best effort in v1.
- The app is ad-hoc signed for local use, not notarized for distribution.
