# TypeMark V1 Audit

This audit maps the v1 requirements to current evidence in the repository. Automated checks prove core behavior; macOS global keyboard capture still requires the manual QA checklist because Accessibility permission and system event delivery are local OS behavior.

## Status Key
- `Verified`: Covered by code plus automated tests or command verification.
- `Manual QA Required`: Implemented, but requires the checklist in `docs/manual-qa.md` on a local macOS session.
- `Documented Limit`: Deliberately out of v1 or local-development-only.

## Product And Platform

| Requirement | Status | Evidence |
|---|---:|---|
| macOS-first native Swift/SwiftUI app | Verified | `Package.swift`, `Sources/TypeMarkApp/TypeMarkApp.swift` |
| Menu bar app as primary UI | Verified | `MenuBarExtra` in `Sources/TypeMarkApp/TypeMarkApp.swift`; bundle `LSUIElement` in `Resources/TypeMarkApp/Info.plist` |
| No cloud sync, no network requests by default | Verified | `scripts/check_no_network.sh` scans `Package.swift`, `Sources`, and `scripts`; `scripts/verify.sh` runs the guard; v1 scope in `AGENTS.md` |
| Local development app bundle | Verified | `scripts/build_app.sh`; `codesign --verify --deep --strict dist/TypeMark.app` |
| Notarized distribution | Documented Limit | README states the local bundle is ad-hoc signed and not notarized |

## Capture And Recording

| Requirement | Status | Evidence |
|---|---:|---|
| Explicit Accessibility permission flow | Verified + Manual QA Required | `InputMonitor.hasPermission`, `InputMonitor.requestPermission`; `Request Permission` and `Open Privacy Settings` menu items in `TypeMarkApp.swift`; `scripts/permission_setup.sh`; `docs/manual-qa.md` |
| Global keyboard listening | Manual QA Required | `NSEvent.addGlobalMonitorForEvents(matching: .keyDown)` in `Sources/TypeMarkApp/InputMonitor.swift`; `scripts/capture_smoke.sh`; `docs/manual-qa.md` Capture Test |
| Recording can pause/resume from menu bar | Verified + Manual QA Required | `toggleRecording()` in `MenuBarController`; `pausingPreventsNewTextFromBeingRecorded()` test; manual pause/resume checklist |
| Does not persist raw key events | Verified | Recorder accepts `TextInput` and only writes reconstructed `TextSegment.text`; no raw event persistence APIs |
| Privacy-safe capture diagnostics | Verified + Manual QA Required | `TextInput.diagnosticKind`; `TextInputTests`; `RuntimeStatusStore`; `TypeMarkDoctor`; Settings Capture Test |

## Text Reconstruction And Segmentation

| Requirement | Status | Evidence |
|---|---:|---|
| In-memory text reconstruction | Verified | `TextReconstructor`; `TextReconstructorTests` |
| Handles characters, delete, return, tab, space | Verified | `TextReconstructorTests` |
| Ignores shortcut combinations | Verified | `shortcutKeysAreIgnored()` |
| Splits text by app/window changes | Verified | `appChangesCreateSeparateSegments()` |
| Splits text across day boundaries | Verified | `dayChangesCreateSeparateSegmentsInSameAppAndWindow()` |
| Perfect IME/rich-text reconstruction | Documented Limit | Out of scope in `AGENTS.md` and `docs/requirements.md` |

## Privacy

| Requirement | Status | Evidence |
|---|---:|---|
| Filters sensitive content before disk write | Verified | `PrivacyFilter`; `sensitiveContentIsRedactedBeforePersistence()`; `secretAssignmentsKeepTheFieldNameWhenRedacted()`; `commonCloudAndGitProviderTokensAreRedacted()`; `datesTimesAndVersionsAreNotRedactedAsPhoneNumbers()`; `cardLikeRedactionDoesNotRemoveDashedDates()`; `cardRedactionUsesChecksumToAvoidLongNumberFalsePositives()` |
| Skips password-manager apps by default | Verified | `PrivacyFilter.shouldSkip`; `highRiskApplicationsAreSkipped()` covers 1Password, KeePassXC, Strongbox |
| Skips detectable private/incognito windows | Verified + Manual QA Required | `PrivacyFilter.shouldSkip`; `highRiskApplicationsAreSkipped()` covers Private Browsing, Incognito, and InPrivate; browser-window title reporting still needs manual smoke QA |
| Records skipped/filtered counts, not skipped raw content | Verified | `skippedHighRiskInputCountsWithoutPersistingContent()`; `skippedHighRiskInputCountsSegmentsNotKeypresses()`; `skippedHighRiskInputCountsSeparateSegmentsAcrossDays()`; `StatsAggregatorTests`; Markdown front matter includes counts |
| AI integration is export-only | Verified | No AI/API integration code; export commands and UI only write local files |

## Persistence And Stats

| Requirement | Status | Evidence |
|---|---:|---|
| Daily Markdown logs named `YYYY-MM-DD.md` | Verified | `MarkdownLogWriterTests`; `TypeMarkRecorderTests` |
| Monthly stats JSON under `stats/YYYY-MM.json` | Verified | `StatsStore`; `writesMonthlyStatsJson()` |
| Markdown front matter includes productivity and privacy stats | Verified | `dailyMarkdownIncludesFrontMatterAndAppSections()`; `dailyMarkdownQuotesAppDistributionKeys()`; `dailyMarkdownEscapesQuotedAppDistributionKeys()`; `MarkdownLogWriter` |
| Empty saves preserve existing logs/stats | Verified | `emptySegmentWritePreservesExistingDailyMarkdown()`; `emptyStatsDoesNotReplaceExistingSameDayStats()` |
| Restart-like non-empty saves append/increment | Verified | `nonEmptySegmentWriteAppendsToExistingDailyMarkdown()`; `sameDayStatsMergeAsIncrementWhenBothExistingAndNewAreNonEmpty()` |
| Monthly stats preserve other days | Verified | `monthlyStatsPreservesExistingDaysAndReplacesMatchingDay()` |
| Legacy stats without `skippedSegmentCount` still read | Verified | `readsLegacyMonthlyStatsWithoutSkippedSegmentCount()` |

## UI And CLI

| Requirement | Status | Evidence |
|---|---:|---|
| Menu controls: pause/resume, request permission, privacy settings, open today, logs folder, settings, quit | Verified + Manual QA Required | `Sources/TypeMarkApp/TypeMarkApp.swift`; `scripts/check_app_shell.sh`; `docs/manual-qa.md` |
| Settings show runtime status | Verified | `SettingsView` Runtime Status |
| Settings show readiness doctor | Verified + Manual QA Required | `TypeMarkDoctor`; `TypeMarkDoctorTests`; `MenuBarController.doctorReport`; `SettingsView` Readiness Doctor |
| Settings show local data health | Verified | `TypeMarkHealthStore`; `HealthStoreTests`; `latestLogUsesLogDateRatherThanModificationTime()`; `SettingsView` Local Data |
| Settings show current-month stats, filtered/skipped counts | Verified | `MenuBarController.currentMonthSummary`; `SettingsView` Current Month |
| Settings show recent export/cleanup results | Verified | `lastExportSummary`, `lastCleanupSummary`; `SettingsView` Last Operations |
| Settings choose ZIP or Markdown export for last seven days and selected ranges | Verified | `ExportFormatSelection`; `SettingsView`; `MenuBarController.export(from:through:format:redaction:)` |
| Settings choose redacted or original export content | Verified | `ExportRedactionSelection`; `MenuBarController.export(from:through:format:redaction:)`; `exportResultPreservesSensitiveContentWhenRedactionIsNone()` |
| CLI exposes health, stats, cleanup, export, diagnose, logs, runtime status, doctor | Verified | `Sources/TypeMarkCLI/main.swift`; runbook in `README.md`; `TypeMarkDoctorTests` |

## Export And Cleanup

| Requirement | Status | Evidence |
|---|---:|---|
| Export selected date ranges as ZIP | Verified | `exportsSelectedDateRangeAsZipArchive()`; CLI `--format zip` |
| Export selected date ranges as Markdown | Verified | `exportsSelectedDateRangeInRequestedMarkdownFormat()`; CLI `--format markdown` |
| Export supports optional redaction | Verified | `exportsSelectedDateRangeWithRedaction()`; `exportResultPreservesSensitiveContentWhenRedactionIsNone()` |
| ZIP export cleans temporary staging after launch failures | Verified | `zipExportCleansStagingDirectoryWhenZipToolCannotLaunch()` |
| Export date ranges reject invalid or reversed dates | Verified | `DateRangeTests`; CLI and Settings use `TypeMarkDateRange` |
| Local cleanup supports cutoff and dry-run | Verified | `LogRetentionManagerTests`; CLI `cleanup --before ... --dry-run` |
| Cleanup deletes logs, stats, ZIP exports, Markdown exports | Verified | `cleanupDeletesLogsStatsAndExportsOlderThanCutoff()` |
| Cleanup ignores unrelated files | Verified | `cleanupIgnoresNonTypeMarkFiles()` |

## Verification Commands

Run these before handing the build to a user:

```bash
scripts/check_no_network.sh
scripts/acceptance_cli.sh
scripts/verify.sh
scripts/verify.sh --launch-smoke
```

Then grant Accessibility permission and run:

```bash
TYPEMARK_ROOT="$HOME/Documents/TypeMark QA Logs" scripts/capture_smoke.sh
```

Finish any remaining visual UI checks in `docs/manual-qa.md` on the target Mac.
Use `scripts/check_manual_qa_result.sh` as the final manual QA sign-off gate after `docs/manual-qa-result.md` has been updated.

## Repository Hygiene

Expected repository files before the first v1 commit:

- `.gitignore`
- `AGENTS.md`
- `Package.swift`
- `README.md`
- `Resources/TypeMarkApp/Info.plist`
- `Sources/TypeMarkApp/`
- `Sources/TypeMarkCLI/`
- `Sources/TypeMarkCore/`
- `Tests/TypeMarkCoreTests/`
- `docs/`
- `scripts/`

Expected ignored local outputs:

- `.build/`
- `.swiftpm/`
- `dist/`
- `DerivedData/`
- `.DS_Store`
- Xcode user data directories

Runtime logs are stored outside this repository under the TypeMark documents directory, usually `~/Documents/TypeMark/` or `~/Documents/TypeMark Logs/` during local development.

## Remaining Before Calling V1 Complete

- Run `docs/manual-qa.md` on a real local macOS session with Accessibility permission granted.
- Rerun `scripts/capture_smoke.sh` after granting TypeMark Accessibility permission.
- Record the manual QA result in `docs/manual-qa-result.md`.
- Optional distribution work remains out of v1: Developer ID signing, notarization, installer packaging, and App Store review.
