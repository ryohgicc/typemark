# TypeMark Requirements

TypeMark v1 is a macOS-native menu bar app for local typing journals and productivity analysis. It captures the user's own keyboard input with explicit system permissions, reconstructs text in memory, filters sensitive content locally, and writes human-readable Markdown logs under `~/Documents/TypeMark/`.

## V1 Requirements
- The app must expose visible menu bar controls for recording, pausing, requesting Accessibility permission, opening privacy settings, opening today's log, opening the logs folder, settings, and quit.
- The app must expose runtime status for last input, last save, saved word count, and recent write/export errors.
- Settings must expose a readiness doctor that summarizes capture readiness and the next local blocker.
- Settings must expose local data health for log, stats, export, and latest-log state.
- Settings must expose current-month productivity and privacy stats, including filtered and skipped segment counts.
- Settings must provide a visible local cleanup action for data older than the default retention window.
- Settings must expose privacy-safe capture diagnostics without displaying typed characters.
- Settings must show recent export and cleanup results so local file operations are auditable.
- Reconstructed text, not raw key events, is the durable data model.
- Text segments must split when the active app/window changes or when input crosses a day boundary.
- Sensitive content must be filtered before disk writes, including email addresses, token-like strings, common GitHub/AWS key prefixes, password/secret assignments, card-like numbers, phone numbers, and secret-bearing URLs. Skipped sensitive contexts must be counted without storing skipped content.
- Daily logs must be Markdown files named `YYYY-MM-DD.md`.
- Monthly productivity stats must be JSON files under `stats/YYYY-MM.json`.
- CLI must expose monthly productivity summaries from saved stats.
- Empty saves after app restart must not overwrite existing daily logs or non-empty same-day stats.
- Non-empty saves after app restart must append new same-day Markdown segments and increment same-day stats instead of replacing existing data.
- Monthly stats writes must merge by day and preserve other days in the same month.
- Export must support selected date ranges and optional redaction.
- Settings must let the user choose ZIP or Markdown for the last-seven-days export and selected date ranges.
- Local cleanup must support dry-run previews and deleting TypeMark logs, stats, and exports older than a date or retention window without deleting unrelated files.
- The app must work without network access and must not make network requests by default.

## V1 Non-Goals
- Cloud sync.
- Built-in AI calls.
- Cross-platform support.
- Perfect reconstruction for all IME and rich-text editing behavior.

## Developer Runbook

Run the menu bar app from the repository root:

```bash
swift run TypeMarkApp
```

Run tests:

```bash
swift test
```

Build without launching:

```bash
swift build
```

Build a local app bundle:

```bash
scripts/build_app.sh
open dist/TypeMark.app
```

Run the automated verification suite:

```bash
scripts/verify.sh
scripts/verify.sh --launch-smoke
```

Print the default log directory:

```bash
swift run typemark logs
```

Export a redacted date range ZIP:

```bash
swift run typemark export --from 2024-01-01 --through 2024-01-07
```

Export redacted Markdown files for a date range:

```bash
swift run typemark export --from 2024-01-01 --through 2024-01-07 --format markdown
```

Write a diagnostic sample to today's log:

```bash
swift run typemark diagnose
```

Clean up local data older than a cutoff or retention window:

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

Show a monthly productivity summary:

```bash
swift run typemark stats --month 2024-01
```

Runtime logs are written under `~/Documents/TypeMark/`. During local development, if that path is the source checkout on a case-insensitive filesystem, TypeMark automatically uses `~/Documents/TypeMark Logs/` instead. Use the menu bar extra to pause recording, open today's log, open the logs folder, or export the last seven days as a redacted ZIP.

When launching the app bundle for the first time, use `Request Permission` from the menu bar item, then enable TypeMark in macOS Privacy & Security > Accessibility. The app runs as a menu bar utility and does not show a Dock icon.
Use `Write Diagnostic Sample` to verify the local log pipeline without relying on global keyboard permission.
After granting Accessibility permission, use `scripts/capture_smoke.sh` for a repeatable global capture and quit-save smoke test. Use `typemark doctor` when the smoke test fails to identify the current blocker.
Use `scripts/permission_setup.sh` to launch TypeMark, open macOS Accessibility settings, and optionally wait before running capture smoke.
Use `docs/manual-qa.md` for the full manual validation checklist covering Accessibility permission, capture, pause/resume, privacy skips, redaction, export, cleanup, and quit-save behavior.
Use `docs/v1-audit.md` to review current requirement coverage and remaining manual verification.
