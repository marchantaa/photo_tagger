# Development Roadmap

## Phase 1 — Foundation

**Status: Complete**

- Save the product direction and phase sequence in the master plan.
- Record the existing architecture and implementation status.
- Add a Git baseline commit before application changes.
- Build the current app.

**Exit criteria:** baseline is recoverable, documentation is in the project, and the unchanged app builds.

## Phase 2 — Architecture

**Status: Complete**

- Extract app shell, domain/model, Photos access, library query, and views into focused Swift files.
- Keep the existing floating panel and user workflows intact.
- Clarify the boundary between read-only library inspection and user-approved Photos writes.
- Update `CURRENT_ARCHITECTURE.md` as extractions land.

Completed the extraction into app setup, configuration, keyword grouping, model, read-only library reader, Photos automation, and view files. The active scheme built successfully. The extraction preserved behavior and kept SQLite library reads separate from AppleScript Photos operations.

**Exit criteria:** behavior remains equivalent, Photos access has explicit service boundaries, and the project builds. Met for this phase.

## Phase 3 — Smart Filters

**Status: Complete through UI plan Step 7 (2026-12-27).** Done: typed `FilterExpression` (`SmartFilter.swift`) and read-only `PhotosLibraryReader.previewFilter` / `matchingUUIDs` returning typed results, so zero matches is never confused with an error. Also done: the test target (Step 0), the Tag / Filters navigation shell with the Go menu (⌘1/⌘2) (Step 1), the `FilterDraft` group/condition builder with per-row validation (Step 2), cancellable previews with sample thumbnails (Step 3), saved filters (Step 4), and the real-library timing (Step 5: 0.10–0.12 s on 41,791 photos, so no keyword cache is needed). Step 6, "Create Album in Photos…" with a confirmation sheet, has been verified on the real library. Step 7 added empty and loading states (reading the library, library unreadable, no keywords, Photos not open) as a plain `VStack` with per-element accessibility identifiers, code-level accessibility fixes, warning text in `.primary` with orange only on icons, and the `-uiTesting` / `-uiScenario` / `-uiAppearance` / `-uiContrast` XCUITests. Host UI tests pass and the manual keyboard, VoiceOver, and contrast walkthrough is confirmed.

**Step 8 candidates (not yet chosen):**

- ~~Run the manual accessibility walkthrough above and close Step 7.~~ Complete (2026-12-27).
- ~~Add a dark-mode and Increase Contrast pass to the UI tests.~~ Done (2026-12-27): `-uiAppearance dark`, `-uiContrast increased`, `uiAppearanceProbe`, and Dark/Increase Contrast UI tests are in place, screenshots are opt-in via `PHOTOTAGGER_UI_SCREENSHOTS=1` to prevent `tearDown` stalls without Screen Recording permission, and `Photo TaggerUITests` passes on the host. Dark Mode warning contrast checked visually.
- ~~Show cached match counts and the "updated" time on saved-filter rows (left out of Step 4).~~ Complete (2026-12-27): persisted `updatedAt`, `lastMatchCount`, and `lastPreviewedAt` as optional fields on `SavedFilter`, recorded counts on preview, cleared stale counts on expression edits, displayed both in `SavedFiltersSidebar` rows and VoiceOver labels, and verified unit + UI tests on the host.
- ~~Add Favourites or folders to the saved-filters sidebar (left out of Step 4).~~ Complete (2026-12-27): persisted optional `isFavorite` and `folder` fields on `SavedFilter`, added `toggleFavorite` / `setFolder`, inline folder editing, Favorites and collapsible folder sections in `SavedFiltersSidebar`, and verified unit + UI tests on the host.
- ~~Open a saved filter's matches straight into a Tag-mode work queue.~~ Complete (2026-12-27): added `TaggerModel.openFilterWorkQueue(named:filter:)`, **"Open in Tag Queue"** in `SavedFiltersSidebar` and `FiltersModeView`, automatic switch to Tag mode on success, and unit tests in `AlbumBuilderTests`. All Phase 3 Step 8 items are complete and verified.

- Define a typed filter expression supporting AND, OR, NOT, keyword presence, and keyword absence.
- Specify empty-group and nested-group behavior before wiring the UI.
- Preview matching photo counts and sample results before creating or acting on a work set.
- Keep filtering read-only and make saved filters understandable.

**Exit criteria:** users can compose and inspect complex filters with unambiguous results, and filters never modify metadata.

## Phase 4 — Intelligence Engine

**Status: Complete (2026-12-27; title/caption generation deferred behind Review Center UI).**

- ~~Compare eligible recognition options for supported macOS versions, privacy, latency, and quality.~~ Done (2026-12-27): documented in `MD/INTELLIGENCE_PROVIDERS.md`.
- ~~Keep analysis behind a provider interface.~~ Done (2026-12-27): `RecognitionProvider` protocol in `PhotoTaggerApp/IntelligenceEngine.swift`.
- ~~Match detected subjects/scenes to existing Photos keywords, preserving exact vocabulary spelling.~~ Done (2026-12-27): `VocabularyMatcher` with unique grouped leaf matching and `unmappedDetections`.
- ~~Attach confidence and evidence/provenance to every proposal; mark low-confidence results for review.~~ Done (2026-12-27): `ConfidenceLevel`, `SignalProvenance`, and read-only **Intelligence** tab (`⌘3`, `IntelligenceModeView.swift`).
- Propose titles and captions as editable text (model types `TextProposal` in place; generation and editing land with Phase 5 Review Center).
- Bonus (2026-12-27): added on-device `VisionOCRProvider` (`VNRecognizeTextRequest`) and `CompositeRecognitionProvider`, wired into **Intelligence** mode (`⌘3`) and verified on the host.
- ~~Keep analysis behind a provider interface.~~ Done (2026-12-27).
- ~~Match detected subjects/scenes to existing Photos keywords, preserving exact vocabulary spelling.~~ Done (2026-12-27).
- ~~Attach confidence and evidence/provenance to every proposal; mark low-confidence results for review.~~ Done (2026-12-27).
- Propose titles and captions as editable text (model support in place; provider UI and generation pending).

**Exit criteria:** analysis yields reviewable proposals for a selected work set without writing to Photos.

## Phase 5 — Review Center

**Status: Complete (2026-12-27).**

- ~~Show each photo with suggested keywords, title, and caption.~~ Done (`ReviewCenterView.swift`, `ReviewCenterModels.swift`).
- ~~Support accept, reject, edit, and batch decisions.~~ Done (`Accept High`, `All / None / Skip`, per-keyword toggles, editable title/caption fields).
- ~~Preview exact metadata changes and confirm before applying.~~ Done (inline **Confirm & Apply** panel listing exact additions per photo).
- ~~Store per-photo outcomes and enough prior metadata for undo.~~ Done (`ReviewOutcome`, `UndoStep` in `TaggerModel.applyReviewKeywords`).
- ~~Re-read Photos after applying and report partial failures accurately.~~ Done (per-photo apply with outcome tracking, selection refresh, and library refresh). Verified on the host (`PhotoTaggerTests` and `Photo TaggerUITests` passing).

**Exit criteria:** users can safely review and apply a batch with corrections and reliable, visible outcomes.

## Phase 6 — Processing Dashboard

**Status: Complete (2026-12-27).**

- ~~Show totals for selected/in-scope, not processed, analyzing, pending review, applied, skipped, and failed.~~ Done (`DashboardView.swift`).
- ~~Keep counts consistent with the underlying work set.~~ Done (`DashboardSnapshot.make` derives all counts live from selection and `ReviewBatchStore`).
- ~~Provide resume, retry, and open-review actions where appropriate.~~ Done (**Open Intelligence**, **Open Review**, **Retry Failed**, **Clear Batch**).
- ~~Make errors actionable and distinguish unavailable media from analysis failures.~~ Done (`FailureCategory` and **Needs Attention** list). Verified on the host (`PhotoTaggerTests` and `Photo TaggerUITests` passing).

**Exit criteria:** a user can tell exactly which photos have been processed and what remains.

## Phase 7 — Personalization

**Status: Complete (2026-12-27).**

- ~~Use accepted and corrected suggestions to improve future matching.~~ Done (`PersonalizationStore.apply(to:)` and `recordReviewOutcomes`).
- ~~Explain what signal was learned and how it affects proposals.~~ Done (`LearnedSignal.explanation` in **Settings** and provenance notes in **Intelligence**).
- ~~Provide disable, inspect, and reset controls.~~ Done (`SettingsView.swift`, `⌘6`).
- ~~Keep learned state app-owned and separate from Photos originals and database internals.~~ Done (`Application Support/<bundle id>/Personalization.json`). Verified on the host (`PhotoTaggerTests` and `Photo TaggerUITests` passing).

**Exit criteria:** personalization is controllable, explainable, and removable.

## Release checks for each phase

- Build the active scheme.
- Confirm existing workflows still work when the phase touches them.
- Review all Photos writes and ensure the UI states the exact effect before applying.
- Update this roadmap and `CHANGELOG.md` with completed work and known limitations.
