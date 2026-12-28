# Development Rules

## Source and project integrity

- Continue in the existing native macOS SwiftUI Xcode project and shared `Photo Tagger` scheme. Do not create a replacement application.
- Read and respect repository `AGENTS.md` and preserve existing user work. Never silently overwrite existing documentation or discard uncommitted files.
- Keep edits limited to the active phase. Do not commit or push automatically.
- Use Xcode project tools for project discovery and Apple API documentation; use Xcode's build/test workflow for verification.
- Never invoke the Photo Tagger executable directly or launch temporary app copies from an automated/non-GUI shell. Two such launches aborted in AppKit before app initialization because LaunchServices did not provide an application ASN. Until Andy confirms normal Xcode Run works, suspend automated GUI launches and UI tests that launch the affected app. Continue compile-only builds and non-GUI diagnostics; report unit-only test results separately and do not imply UI acceptance.
- For required manual launch verification, stop after building and give Andy explicit Xcode instructions: select the `Photo Tagger` scheme and My Mac, then press Command-R. Do not initiate the launch from Codex. Record the human-reported result separately from automated test results.

## Data safety

- Never use the production Photos library as a test fixture for writes. Use the existing fake scripting and test launch seams.
- `PhotosLibraryReader` is read-only. Keep library querying read-only and maintain explicit, user-confirmed boundaries around Photos writes and album creation.
- Never apply AI proposals automatically. Preserve proposal provenance, per-item decisions, exact apply scope, and failure reporting.
- Do not reset personalization during testing. Preserve storage format and existing preference semantics unless a separately approved change requires migration.
- Keep app-owned stores separate from Photos originals/database internals.

## UI behavior

- Preserve current behavior for Tag, Filters, Intelligence, Review, Dashboard, and Settings while modernizing presentation.
- Implement the app appearance as one shared System/Light/Dark preference used by both the toolbar and View menu. Persistence is app-local; System follows macOS.
- Keep keyboard, VoiceOver, contrast, resizing, and mixed-state semantics in acceptance tests. Avoid nested actions in keyword tiles.
- Treat behavior proposed as “validate” or “only after approval” in the Decision Guide as unresolved until explicitly decided.

## Verification and handoff

- Record exact Xcode action, scheme, target/test counts, and results. Separate verified findings from assumptions and deferred host/signing issues.
- Run tests using fakes and temporary app-owned state. Do not infer that a passing unit test proves live Photos integration correctness.
- Update `CURRENT_STATUS.md`, `CHANGELOG.md`, `QA/`, and `AI_HANDOFF.md` at phase boundaries.
- Relay status values: Claude Code may set `NEEDS_QA` or `BLOCKED_HUMAN`; Codex may set `NEEDS_CODING`, `READY_TO_COMMIT`, or `BLOCKED_HUMAN`. Update Human Receipt before stopping with `READY_TO_COMMIT` or `BLOCKED_HUMAN`.
