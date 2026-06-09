# TypeMark Manual QA Result

Use this file to record the local macOS checks from `docs/manual-qa.md`.

## Run Metadata
- Local run date: 2026-06-10
- macOS version: 15.5
- Prepared from commit: 1e0d431
- App path: `/Users/apple/Documents/typemark/dist/TypeMark.app`
- Data directory: `/Users/apple/Documents/TypeMark QA Logs`
- Diagnostic log: `/Users/apple/Documents/TypeMark QA Logs/2026-06-09.md`

## Results

| Area | Result | Notes |
|---|---:|---|
| Menu bar app shell and no Dock icon configuration | Automated Pass | Covered by `scripts/check_app_shell.sh`; visually confirm the menu bar item appears. |
| Accessibility permission flow | Not Run | |
| Diagnostic write | Pass | Diagnostic sample written before manual checks: `2026-06-09.md`. |
| Global capture test | Blocked | `scripts/capture_smoke.sh` now provides a repeatable smoke test, but current local run reports `hasInputPermission=false`; grant Accessibility permission and rerun. |
| Pause and resume | Not Run | |
| Privacy skips | Automated Pass | Core skip rules cover password managers, private browsing, incognito, InPrivate, and secret-like terminal titles; use manual QA only for OS/browser UI smoke. |
| Redaction before disk write | Automated Pass | Covered by `scripts/acceptance_cli.sh` and unit tests; use manual QA only for UI smoke. |
| ZIP export | Automated Pass | Covered by `scripts/acceptance_cli.sh`; use manual QA only for UI smoke. |
| Markdown export | Automated Pass | Covered by `scripts/acceptance_cli.sh`; use manual QA only for UI smoke. |
| Selected date range export | Automated Pass | Covered by `scripts/acceptance_cli.sh` and `DateRangeTests`; use manual QA only for UI smoke. |
| Cleanup | Automated Pass | Covered by `scripts/acceptance_cli.sh` and `LogRetentionManagerTests`; use manual QA only for UI smoke. |
| Quit save | Blocked | Covered by `scripts/capture_smoke.sh` after Accessibility permission is granted; current local run cannot capture input because `hasInputPermission=false`. |

## Sign-Off
- Overall result: In Progress
- Follow-up issues: Accessibility permission, menu bar visual smoke, privacy-skip UI smoke, pause/resume, export UI smoke, cleanup UI smoke, and rerunning `scripts/capture_smoke.sh` after permission is granted.
