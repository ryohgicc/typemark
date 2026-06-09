# TypeMark Manual QA

Use this checklist for local macOS validation that cannot be fully proven by unit tests, especially global keyboard capture and Accessibility permission behavior.
Record the result in `docs/manual-qa-result.md` after running the checklist.
You can record individual manual rows without hand-editing Markdown:

```bash
scripts/record_manual_qa_result.sh --area "Pause and resume" --result Pass --notes "Paused text absent; resumed text present; pause duration updated."
scripts/record_manual_qa_result.sh --overall-result Pass
```

## Preconditions
- Prepare a local run. This builds and launches the app, writes a diagnostic sample, prints health output, and pre-fills `docs/manual-qa-result.md` with run metadata:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/prepare_manual_qa.sh
```

Using a dedicated `TYPEMARK_ROOT` keeps manual QA away from existing personal logs and avoids any local filesystem issue in the default documents log directory.

- Or build the local app bundle manually:

```bash
scripts/build_app.sh
open dist/TypeMark.app
```

- Or use the one-step local launcher:

```bash
scripts/run_app.sh
```

- To open TypeMark and macOS Accessibility settings together:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/permission_setup.sh
```

- To wait for permission and then run capture smoke automatically:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/permission_setup.sh --run-smoke
```

- `scripts/check_app_shell.sh` verifies `MenuBarExtra`, required menu items, and `LSUIElement` no-Dock configuration.
- Visually confirm the menu bar item appears after launch.
- Confirm the active data directory:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" dist/TypeMark.app/Contents/Resources/typemark health
```

- Confirm the app's privacy-safe runtime status:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" dist/TypeMark.app/Contents/Resources/typemark runtime-status
```

- Run the local readiness doctor:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" dist/TypeMark.app/Contents/Resources/typemark doctor
```

## Accessibility Permission
- Open the TypeMark menu bar item.
- Click `Request Permission`.
- If needed, click `Open Privacy Settings` or open macOS Privacy & Security > Accessibility.
- Enable TypeMark. If TypeMark was already open, quit and reopen the app bundle.
- Return to TypeMark Settings and click `Refresh`.
- Expected: Settings shows `Input permission granted`. Returning to the app should refresh this automatically; `Refresh` is the fallback check.
- Expected: Settings Readiness Doctor no longer says `Grant Accessibility permission to enable capture`.

## Diagnostic Write
- Click `Write Diagnostic Sample`.
- Expected: today's Markdown log opens.
- Expected: the log contains `TypeMark diagnostic sample`.
- Expected: `swift run typemark stats --month YYYY-MM` shows `words` increased and no error.

## Capture Test
- Keep TypeMark recording.
- Open TextEdit or Notes and type `typemark qa`.
- Return to TypeMark Settings and click `Refresh`.
- Expected: `Capture Test` shows a recent input type such as `character` or `space`.
- Expected: `Capture Test` shows the app name and window title.
- Expected: Settings does not display the typed characters.
- Click `Open Today's Log`.
- Expected: today's Markdown log opens. If it did not already exist, TypeMark creates it.
- Expected: the typed words appear in today's Markdown log after autosave or after pausing recording.

After granting Accessibility permission, you can run the repeatable smoke test instead of typing manually:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/capture_smoke.sh
```

Expected: the script prints `Capture smoke passed`, including the test phrase and log path. If TypeMark lacks Accessibility permission, it prints `accessibility=actionRequired` and exits without waiting.
On success, the script updates `docs/manual-qa-result.md` for Accessibility permission, global capture, and quit-save evidence.
`typemark doctor` should print `readyForCapture=true` after the app has permission and has observed input.
Settings Readiness Doctor should show the same ready/blocker summary without displaying typed characters.

## Pause And Resume
- Click `Pause Recording` from the menu bar.
- Type `paused words should not appear` in TextEdit or Notes.
- Click `Resume Recording`.
- Type `resumed words should appear`.
- Open today's log after autosave or after pausing again.
- Expected: paused text is absent.
- Expected: resumed text is present.
- Expected: current-month stats include pause duration after a save.

## Privacy Skips
Core skip rules are covered by `PrivacyFilterTests` and recorder tests. Use this manual section as an OS/browser UI smoke test for the actual frontmost app/window title that macOS reports.

- Open a known password-manager app if available, or open a browser private/incognito window.
- Type a short disposable test phrase.
- Return to TypeMark Settings and refresh.
- Expected: today's log does not contain the disposable phrase.
- Expected: current-month `Skipped segments` increases after a save.
- Expected: `swift run typemark stats --month YYYY-MM` prints `skippedSegments` without storing skipped text.

## Redaction
Core redaction behavior is covered by `scripts/acceptance_cli.sh` and unit tests. Use this manual section as an app UI smoke test.

- In a normal editor, type a disposable email and fake secret such as `qa@example.com password=not-real-secret`.
- Save by pausing recording or waiting for autosave.
- Open today's log.
- Expected: sensitive values are redacted before disk write.
- Expected: current-month `Filtered segments` increases after a save.

## Export
Core ZIP, Markdown, redacted export, and date-range selection behavior is covered by `scripts/acceptance_cli.sh`, `ExporterTests`, and `DateRangeTests`. Use this manual section as an app UI smoke test.

- In Settings, choose `ZIP` and `Redacted`, then click `Export Last 7 Days`.
- Expected: Finder selects a `.zip` export under the exports directory.
- Expected: `Last Operations` shows `Export: ZIP, Redacted`.
- In Settings, choose `Markdown` and `Redacted`, then click `Export Last 7 Days`.
- Expected: Finder selects exported `.md` files.
- Expected: `Last Operations` shows `Export: Markdown, Redacted`.
- In Settings, choose `Original`, then export a disposable test range.
- Expected: `Last Operations` shows `Original`.
- Enter a valid `From` and `Through` date in `yyyy-MM-dd` format, then click `Export Range`.
- Expected: only logs in the selected date range are exported.
- Enter an invalid date or a `From` date after `Through`, then click `Export Range`.
- Expected: Settings shows a date range error and does not export.
- Expected: exported content is redacted.

## Cleanup
Core cleanup behavior is covered by `scripts/acceptance_cli.sh` and `LogRetentionManagerTests`. Use this manual section as an app UI smoke test.

- Click `Clean Up Older Than 90 Days`.
- Expected: `Last Operations` shows cleanup counts.
- Expected: `swift run typemark health` still succeeds.

## Quit Save
- Type a final short phrase while recording.
- Quit TypeMark from the menu bar.
- Reopen today's log.
- Expected: the final phrase was saved.
- `scripts/capture_smoke.sh` also covers quit-save after Accessibility permission is granted.

## Notes
- Logs default to `~/Documents/TypeMark/`.
- In this repository checkout, TypeMark may use `~/Documents/TypeMark Logs/` to avoid source-directory collision on case-insensitive filesystems.
- For manual QA, prefer `TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs"` so the app and CLI use an isolated test log directory.
- The local app bundle is ad-hoc signed for development and is not notarized.
