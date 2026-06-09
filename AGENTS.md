# AGENTS.md

## Product Direction
TypeMark is a macOS-first local typing journal. It records the user's own global keyboard input, reconstructs text locally, and stores readable daily Markdown logs for future AI-assisted productivity analysis.

## Non-Negotiables
- macOS first.
- Native Swift/SwiftUI implementation.
- Menu bar app as the primary UI.
- No cloud sync in v1.
- No network requests by default.
- Do not persist raw key events.
- Store reconstructed text and productivity statistics locally.
- Logs are Markdown-first and human-readable.
- Privacy controls must be visible and easy to access.
- Recording must be pausable from the menu bar.

## Privacy Rules
- Treat this as sensitive personal data.
- Default to local-only processing.
- Filter sensitive content before writing logs.
- Never record password-manager apps by default.
- Never record private/incognito browser windows by default when detectable.
- Record skipped/filtered counts, not skipped raw content.
- AI integration in v1 is export-only; no API key storage or automatic upload.

## V1 Scope
- Global keyboard listening on macOS with explicit user permissions.
- In-memory text reconstruction.
- Daily Markdown logs under `~/Documents/TypeMark/`.
- Monthly stats JSON under `~/Documents/TypeMark/stats/`.
- Menu bar controls: start, pause, resume, open today, open logs folder, settings, quit.
- Productivity stats: daily word count, active minutes, app distribution, longest input session, pause duration, filtered segment count.
- Export selected date ranges as Markdown or ZIP with optional redaction.

## Out Of Scope For V1
- Windows/Linux support.
- Cloud sync.
- Built-in AI calls.
- Semantic search or vector indexing.
- Perfect IME/f rich-text reconstruction.
- Team or multi-user features.

## Engineering Standards
- Keep `TypeMarkCore` independent from AppKit/SwiftUI when possible.
- Unit test text reconstruction, redaction, Markdown writing, and stats aggregation.
- Avoid large catch-all files.
- Prefer small types with clear responsibilities.
- Any code that touches keyboard capture or log persistence must have tests.
