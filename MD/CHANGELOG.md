## 2026-12-29 — Phase 09 selection polling correction and personal-use install

- Added bounded idle backoff to selection polling in PhotoTaggerApp/TaggerModel.swift; input activity, changed IDs and pending previews return to the fast cadence. Added PhotoTaggerTests/SelectionPollCadenceTests.swift.
- Isolated host regression passed 223 tests across 26 suites with zero failures or skips; clean Release build passed. The verification copy matched the edited repository files.
- Installed v4/build 1 Release candidate SHA-256 2ad09f4f2bf421a6a7e237119556463d5e190cb406317fdd19cdce555cdac105. Phase 09 personal-use acceptance is recorded. No live Photos metadata writes, commit or push occurred during reconciliation.
- The one-second fallback may delay discovery when input events are missed. Approximate live selection and preview timings were recorded, with automation and capture overhead. Exact physical input-to-display latency remains unmeasured. Public distribution, notarization, VoiceOver and automated UI tests remain deferred.

## 2026-12-29 — Phase 09 integration verification

- Verified the full unit suite, clean Release build and isolated navigation across six workspaces.
- Corrected actor-isolation warnings in the Photos scripting default and Tag layout types.
- Final human sign-off and distribution signing remain open. See `../QA/Phase09/PHASE_09_INTEGRATION_VERIFICATION.md`.

## 2026-12-29 — Phase 02G.5 acceptance and Phase 03 preflight

- Recorded Phase 02G.5 checkpoint approval with documented deferrals and publication of source/tests at `ef08b8d`.
- Verified isolated recovery, Release routing and one live app add/Undo. Visual sign-off covered Light/Dark and Increased Contrast.
- Added a read-only Filters engineering preflight covering D7, saved-filter contracts and album replacement decisions. Phase 03 implementation remains pending approval.

## 2026-12-28 — Phase 02G.2 keyword presentation and adaptive toolbar

- `PhotoTaggerApp/KeywordViews.swift`: added non-color state marks, partial fractions, separate library totals, refined S/M/L sizing, hover/pressed/focus treatment and state-aware accessibility.
- `PhotoTaggerApp/KeywordPanelView.swift` and `TagWorkspaceView.swift`: added width-tiered one/two-row Tag Action Toolbar with compact New Keyword popover while retaining existing action/model paths and accepted pane geometry.
- `PhotoTaggerTests/KeywordPresentationTests.swift` and `NativeQATests.swift`: added six presentation tests and exact single synthetic recorder-operation assertion.
- Final host Debug/Release builds and full unit-only test run pass: 158 functions, 22 suites, 267 expanded cases; 12 suspended UI identifiers excluded. Release Native QA strings/symbol exclusion passes.
- Independent isolated native visual and accessibility QA remains pending. No architectural acceptance, app launch/install, real Photos operation, UI test, staging, commit, or push. Full evidence: `../QA/Phase02/PHASE_02G2_IMPLEMENTATION_REPORT_20261228.md`.

## 2026-12-28 — Phase 01 final acceptance and checkpoint preparation

- Recorded Phase 01 as **ACCEPTED — PASS WITH DEFERRALS** after ChatGPT architect acceptance and Grok's final independent visual sign-off; no known shared-shell visual blockers remain.
- Preserved final counts: Andy menu 10/10, V1 8/8, V2 14/14; Claude appearance regression 7/7; Grok accepted all six final menu screenshots.
- Kept build and unit verification runs distinct: compile-only build 0 errors; latest targeted appearance tests 6/6; previous corrective targeted tests 126/126; earlier unit-only regression 186 cases, zero failures.
- Preserved D6 Tag overflow for Phase 02 and D7 Filters clipping for Phase 03, with D7 attribution unresolved and Open in Tag Queue width pressure called out.
- Recorded limitations without upgrading them to passes. No standalone Grok final report was available; the supplied sign-off summary is attributed accurately.
- Prepared Phase 02 Tag workspace redesign handoff. No Phase 02 implementation, remote push, production install, Photos write, or automated UI test was performed.

## 2026-12-28 — D4 / R1 inline menu hierarchy correction

- `PhotoTaggerApp/AppearanceControls.swift`: explicitly set both existing appearance Pickers to `.pickerStyle(.inline)`. This corrects the Picker's adaptive submenu presentation inside the toolbar and native View menus while retaining the shared `AppAppearanceStore`, native selection state, persistence, and accessibility labels. No other source file or design component changed.
- Root cause confirmed from source and Grok's six screenshot recheck: a labeled Picker nested inside each explicit Menu was rendered as an additional interactive submenu row.
- Previously accepted V1 checkmarks and V2 toolbar remain accepted and preserved (Andy 8/8 and 14/14, Claude 7/7, Grok V1/V2 PASS). D4/R1 graphical confirmation remains pending after this source correction.
- Compile-only Xcode build passed with 0 errors. After confirming the `PhotoTaggerTests` target, six relevant `AppearancePreferenceTests` passed, 0 failed. Automated UI tests were not selected. Human graphical verification remains pending.

# 2026-12-29 — Phase 02G.2R2 workspace-level modal safety

- Lifted Tag workspace presentation ownership into one shared `TagWorkspacePresentation` state, with mutually exclusive New Keyword and drawers.
- Added a full Tag workspace interaction/accessibility barrier and dismiss-only routing for outside clicks and shared-shell navigation. Drawer access while New Keyword is open only dismisses; the next deliberate click may open a drawer.
- Unified New Keyword Add/Return eligibility around draft validity and nonempty selection. Existing add semantics and draft retention on invalid input remain unchanged.
- Refined nominal Light contrast: `#245DD8`/white is 5.78:1; `#173F8A`/`#E9EEF8` is 8.54:1. Dark appearance remains accent-aware; actual native rendering remains for independent QA.
- Host Debug/Release pass; unit target passes 165 functions / 22 suites / 274 expanded cases. Release Native QA exclusion passes. Native event-routing and accessibility verification remain required. NQA-02G2-06 is recorded as the synthetic fixture limitation.
- Full report: `../QA/Phase02/Phase02G2R2/PHASE_02G2R2_IMPLEMENTATION_REPORT.md`.

# Changelog

All notable project changes are recorded here. This begins with the PhotoTagger Extreme planning and baseline work.

## 2026-12-28 — Phase 01 final targeted visual corrections

- `PhotoTaggerApp/AppearanceControls.swift`: replaced manually drawn menu checkmarks with inline native `Picker` selection in both the toolbar and View > Appearance menus. Both bindings use the existing shared `AppAppearanceStore` and `store.select(_:)`.
- `PhotoTaggerApp/FrameWorkDesignSystem.swift` and `PhotoTaggerApp/AppearanceControls.swift`: constrained the shared live status label to one line with a modest 0.85 minimum text scale and reduced its horizontal capsule padding to keep the toolbar stable at the 600 pt minimum.
- `QA/Phase01/Final/SCREENSHOT_MANIFEST.md`: verified all 30 image pixel dimensions and clarified region versus parent-window dimensions.
- Verified: Xcode compile-only build passed with 0 errors. Restricted `PhotoTaggerTests` run passed 126 cases, 0 failed, 0 skipped. Human graphical verification remains required; UI tests remain suspended.

## 2026-12-27 — Phase 7+: Custom keyword alias teaching

- `PhotoTaggerApp/IntelligenceEngine.swift`: added `aliases: [String: String] = [:]` to `VocabularyMatcher.match(...)` and `IntelligenceEngine.analyze(...)`. Matches exact keyword, then user-taught alias (only when the target keyword still exists in the Photos vocabulary), then unique grouped leaf, with `"Mapped via custom alias"` provenance.
- `PhotoTaggerApp/PersonalizationStore.swift`: added persistent `aliases` to `PersonalizationData` (backward-compatible decoding for older JSON), plus `aliasMap`, `sortedAliases`, `setAlias(rawLabel:keyword:)`, and `removeAlias(rawLabel:)`. Respects `isEnabled`; `reset()` clears both learned signals and aliases.
- `PhotoTaggerApp/IntelligenceModeView.swift`: added a **`Map…`** menu beside unmapped detections under **"Not in your Photos keywords"** to teach mappings and immediately promote matching detections into proposals.
- `PhotoTaggerApp/SettingsView.swift`: added **Custom Keyword Aliases** inspect/delete section and updated **Reset All…**.
- `PhotoTaggerTests/IntelligenceEngineTests.swift` & `PersonalizationTests.swift`: added unit tests for alias matching, deleted-target rejection, relaunch persistence, pause/enable behavior, removal, and legacy JSON decoding.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Phase 7: Personalization & Settings

- `PhotoTaggerApp/PersonalizationStore.swift`: added app-owned JSON store (`Application Support/<bundle id>/Personalization.json`, in-memory under `-uiTesting`), `LearnedSignal` with conservative clamped confidence deltas (`+0.08` per net accept up to `+0.20`, `-0.08` per net reject down to `-0.25`) and plain-English explanations, `recordReviewOutcomes(for:outcomes:)` learning only from applied Review items, `apply(to:)`, `setEnabled(_:)`, `removeSignal(id:)`, and `reset()`.
- `PhotoTaggerApp/SettingsView.swift`: added enable/disable toggle, explanation, inspectable learned signals list with per-signal delete, and inline **Reset…** confirmation.
- `PhotoTaggerApp/AppNavigation.swift`, `ContentViews.swift`, `IntelligenceModeView.swift`, `ReviewCenterView.swift`: enabled **Settings (`⌘6`)** (all six tabs are now live), owned `PersonalizationStore` in `ContentView`, applied learned adjustments in Intelligence, and recorded applied Review decisions.
- `PhotoTaggerTests/PersonalizationTests.swift`: added unit tests for clamping, relaunch persistence, disable/pause, reset, and applied-only learning.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`. All 7 roadmap phases are complete.

## 2026-12-27 — Phase 6: Processing Dashboard

- `PhotoTaggerApp/DashboardView.swift`: added `DashboardSnapshot.make(selectedIDs:reviewItems:)` deriving live, reconciled totals straight from Photos selection and `ReviewBatchStore` (`In Scope`, `Not Processed`, `Pending Review`, `Applied`, `Skipped`, `Failed`), `FailureCategory` distinguishing **Media unavailable** from **Analysis / apply error**, metric grid, action row (**Open Intelligence**, **Open Review**, **Retry Failed**, **Clear Batch**), and **Needs Attention** failure list.
- `PhotoTaggerApp/ReviewCenterModels.swift`: added `retryFailed()` resetting failed items back to `.pending`.
- `PhotoTaggerApp/AppNavigation.swift` & `ContentViews.swift`: enabled **Dashboard (`⌘5`)** and routed it to `DashboardView`.
- `PhotoTaggerTests/DashboardTests.swift`: added unit tests for count reconciliation, failure categorization, and `retryFailed()`.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Phase 5: Review Center

- `PhotoTaggerApp/ReviewCenterModels.swift`: added `ReviewDecision`, `ReviewOutcome`, `KeywordDecision`, `ReviewItem`, `ReviewKeywordChange`, and observable `ReviewBatchStore`. High-confidence proposals start accepted while medium/low stay `pending`; existing keywords are always preserved in `resultingKeywords` / `keywordsToAdd`.
- `PhotoTaggerApp/ReviewCenterView.swift`: added batch toolbar (`Accept High`, `Apply`), inline **Confirm & Apply** panel showing exact keyword additions per photo, and per-photo cards with thumbnail, outcome badge, **All / None / Skip**, per-keyword accept/reject toggles, and editable title/caption fields.
- `PhotoTaggerApp/TaggerModel.swift`: added `applyReviewKeywords(_:)` applying per photo for accurate partial-failure reporting, recording all succeeded items' prior keywords in a single `UndoStep`, and refreshing Photos selection and library afterwards. Refuses writes under `-uiTesting`.
- `PhotoTaggerApp/AppNavigation.swift`, `ContentViews.swift`, `IntelligenceModeView.swift`: enabled **Review (`⌘4`)**, owned `ReviewBatchStore` in `ContentView`, and added **Send to Review** in `IntelligenceModeView`.
- `PhotoTaggerTests/ReviewCenterTests.swift`: added unit tests for initial confidence defaults, existing-keyword preservation, batch actions, skip, and outcome tracking.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Phase 4+: On-device Vision OCR and composite provider

- `PhotoTaggerApp/IntelligenceEngine.swift`: added `VisionOCRProvider` (`VNRecognizeTextRequest`, `.accurate`, language correction enabled) with a pure `detections(from:)` helper that emits deduplicated full lines and word tokens (`>= 2` chars, filtering standalone 1-char lines too) with OCR line provenance. Added `CompositeRecognitionProvider` to merge multiple providers and tolerate partial failures.
- `PhotoTaggerApp/IntelligenceModeView.swift`: switched the default engine to `CompositeRecognitionProvider(providers: [AppleVisionProvider(), VisionOCRProvider()])` and updated the subtitle.
- `PhotoTaggerTests/IntelligenceEngineTests.swift`: added unit tests for OCR tokenization/deduplication and composite partial-failure handling.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Phase 4: Recognition provider evaluation

- Added `MD/INTELLIGENCE_PROVIDERS.md` comparing Apple Vision classification, Vision OCR, on-device Core ML / CLIP, on-device Foundation Models, and opt-in cloud multimodal APIs across macOS support, privacy, latency, keyword-matching quality, and title/caption suitability.
- Updated `MD/DEVELOPMENT_ROADMAP.md` to mark Phase 4 complete (editable title/caption generation flows into Phase 5 — Review Center).

## 2026-12-27 — Phase 4: Read-only Intelligence tab

- `PhotoTaggerApp/AppNavigation.swift`: enabled `.intelligence` in `AppSection.isAvailable` and assigned shortcut `⌘3` in the **Go** menu.
- `PhotoTaggerApp/TaggerModel.swift`: added `cgImage(for:)` alongside `thumbnail(for:)` for on-device Vision analysis (returns `nil` under `-uiTesting`).
- `PhotoTaggerApp/IntelligenceModeView.swift`: added read-only preview UI (`On-Device · Read-Only` badge, **Analyze Selection** button, empty/ready/stale-selection states, per-photo proposal cards with matched existing Photos keywords, provenance, `High` / `Review` badges, confidence %, and collapsible unmapped detections). Nothing is written to Photos or uploaded off the Mac.
- `PhotoTaggerApp/ContentViews.swift`: routed `case .intelligence:` to `IntelligenceModeView()`.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Phase 4: Intelligence Engine foundation

- `PhotoTaggerApp/IntelligenceEngine.swift`: added read-only, provider-based Phase 4 domain models (`ConfidenceLevel`, `SignalProvenance`, `RawDetection`, `RawRecognitionResult`, `KeywordProposal`, `TextProposal`, `PhotoAnalysisProposal`), `RecognitionProvider` protocol, `VocabularyMatcher` (exact Photos keyword spelling, unique grouped leaf matching, unmapped detections kept separate, deduplication with merged provenance, confidence thresholds), on-device `AppleVisionProvider` (`VNClassifyImageRequest`), and `IntelligenceEngine` coordinator. Nothing writes to Photos or uploads media.
- `PhotoTaggerTests/IntelligenceEngineTests.swift`: added unit tests covering exact spelling and leaf matching, ambiguous leaf rejection, deduplication/provenance merging, confidence classification, and optional editable title/caption proposals using a fake provider.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Step 8: Open saved filter matches in Tag-mode work queue

- `TaggerModel.swift`: added `openFilterWorkQueue(named:filter:)` and `workQueueAlbumName(for:)` reusing `AlbumBuilder`, the `busy` lock, and the `uiTest` seam to build/replace a `"To Tag – <name>"` Photos album with every matching photo, reveal it in Photos, report counts/skipped IDs in `status`, and return `true` on success (zero matches leaves Photos untouched).
- `SavedFiltersSidebar.swift`: added **"Open in Tag Queue"** to the row context menu and loaded-filter `…` menu (disabled when invalid).
- `FiltersModeView.swift` & `ContentViews.swift`: added **"Open in Tag Queue"** beside **"Create Album in Photos…"** in the preview pane (when `matchCount > 0`) and switched straight to Tag mode when the queue opens.
- `AlbumBuilderTests.swift`: added unit tests for `workQueueAlbumName(for:)` and `openFilterWorkQueue(named:filter:)`.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`. Phase 3 (Smart Filters, including all Step 8 items) is complete.

## 2026-12-27 — Step 8: Favorites and collapsible folders in saved-filters sidebar

- `SavedFilter` (`SmartFilter.swift`): added optional `isFavorite: Bool?` and `folder: String?` fields so existing `SavedFilters.json` files decode cleanly.
- `SavedFilterLibrary.swift`: added `toggleFavorite(_:now:)` and `setFolder(_:to:now:)` (trims names, clears on blank/`nil`, preserves cached match counts). `duplicate` keeps the original's folder and starts unfavorited. Normalized both sides in `recordPreview` comparison so callers can pass raw or draft-normalized expressions.
- `SavedFiltersSidebar.swift`: added Favorites / Folder actions to the row context menu and loaded-filter `…` menu, inline folder editing, a **Favorites** section, **All Filters**, and alphabetically sorted collapsible folder sections (keeping the list flat when unused). Added star indicator and folder/favorite VoiceOver labels.
- `SavedFilterLibraryTests.swift` & `SavedFilterStoreTests.swift`: added tests for favorites/folder persistence, trimming/clearing, duplicate behavior, and legacy JSON decoding; updated `toleratesUnknownExtraFields` to use `futureUnknownField` now that `isFavorite` is a real field.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — Step 8: Saved-filter cached match counts and updated timestamps

- `SavedFilter` (`SmartFilter.swift`): added optional `updatedAt`, `lastMatchCount`, and `lastPreviewedAt` fields so existing `SavedFilters.json` files decode cleanly with no migration.
- `SavedFilterLibrary.swift`: updates `updatedAt` on `saveNew`, `update`, `rename`, and `duplicate`. Added `recordPreview(_:matchCount:expression:now:)` to persist preview counts only when the expression matches the saved filter (normalized through `FilterDraft`) without bumping `updatedAt`. Expression edits clear any stale cached count.
- `FiltersModeView.swift`: records the cached match count when a preview succeeds for the currently loaded saved filter.
- `SavedFiltersSidebar.swift`: added a compact footer row showing the cached match count (monospaced digits, tooltip with preview timestamp, `savedFilterRowCount.<name>` identifier) and `Updated <relative time>` (falling back to `createdAt`), and included both in the row's VoiceOver label.
- `SavedFilterLibraryTests.swift`: added tests for `recordPreview` persistence, normalized-expression matching, `updatedAt` preservation, clearing stale counts on edit, and legacy JSON decoding.
- **Verified (2026-12-27):** `PhotoTaggerTests` and `Photo TaggerUITests` passed on the host under scheme `'Photo Tagger'`.

## 2026-12-27 — UI tests: Dark Mode and Increase Contrast pass

- UI test seam: under `-uiTesting YES`, `-uiAppearance dark` now pins Dark Mode and the new `-uiContrast increased` pins Increase Contrast. Both can be combined. `UITestAppearance` (in `PhotoTaggerApp.swift`) sets the panel's own `NSAppearance` (`darkAqua`, `accessibilityHighContrastAqua` or `accessibilityHighContrastDarkAqua`). Sheets inherit it, and it takes precedence over the existing app-wide `-uiAppearance light` pin. Production launches, and plain `-uiAppearance light` runs, are unchanged.
- Filters mode has an invisible probe (`uiAppearanceProbe`), shown only under `-uiTesting`. It reports the color scheme and contrast that SwiftUI actually resolved ("dark, increased" and so on), so the tests check that the override took effect and don't just trust the launch argument.
- New UI tests: the missing-keyword warning in Dark Mode, in Light Mode with Increase Contrast, and in Dark Mode with Increase Contrast, plus the unreadable-library state in Dark Mode. Each one attaches a best-effort screenshot (`PhotoTagger-…-DarkMode`, `…-IncreasedContrast`). The existing tests are unchanged and still launch in Light Mode. Nothing touches the real Photos library.
- **Verified (2026-12-27):** Made `attachScreenshot(named:)` opt-in via `PHOTOTAGGER_UI_SCREENSHOTS=1` (`1`/`yes`/`true`) because calling `screenshot()` on `@MainActor` without Screen Recording permission failed image creation and stalled `tearDown`. Re-ran `Photo TaggerUITests` on the host with Xcode at `/Volumes/X9 Pro/Applications/Xcode.app`: **Test succeeded**. Dark Mode missing-keyword warning contrast and the manual keyboard, VoiceOver, and Increase Contrast walkthrough were confirmed by the user. Step 7 is complete.

## 2026-12-26 — UI plan Step 7: Filters empty and loading states, accessibility pass, UI tests

- Added `FiltersLibraryState` (`loading`, `unavailable(reason:)`, `noKeywords`, `ready`), worked out from the model's library read state. The Filters preview pane now shows "Reading the Photos library…" with a spinner until the first read finishes. If the library can't be read, it shows "Can't read the Photos library" with the reader's reason. If the library has no keywords, it shows "No keywords in this library". The last two offer a "Choose Library…" button. Preview is disabled in every state except `ready`. An earlier good read wins over a later failed refresh, because the model keeps the last snapshot.
- `TaggerModel` now publishes `hasAttemptedLibraryRead`, `libraryReadError` and `isPhotosRunning` (updated on each selection poll). When Photos isn't open, the Filters preview shows "Photos isn't open. Creating an album will open it." under Create Album. Previews read the database directly and don't need Photos running.
- Accessibility (code-level): the sample thumbnail grid is now one VoiceOver element ("N sample matching photos") instead of one "Matching photo" stop per tile. Saved-filter rows can now take keyboard focus (with full keyboard access on) and load on Return or Space. Before this they could only be clicked. They aren't focusable while their rename field or delete confirmation is showing.
- Tests: `FiltersLibraryStateTests` (loading, failure with and without a reason, no keywords, ready, an earlier good read beating a later failure, and text and a symbol for every state).
- Contrast: orange warning text was about 2.2:1 on a light background. Warning text in the builder (including `FilterGroupCard` group issues, fixed in `a450966`), the saved-filter sidebar notices and the album sheet now uses `.primary`. Orange stays only on the warning icon and the outline.
- The empty and loading states are a plain `VStack` (icon, title, message, optional "Choose Library…") rather than `ContentUnavailableView`. On macOS that view flattened its children, so the title and message weren't reachable under their own accessibility identifiers (`filtersEmptyStateTitle`, `filtersEmptyStateMessage`, `filtersChooseLibraryButton`, inside `filtersEmptyState`).
- UI test seam: launching with `-uiTesting YES` swaps in fakes. Photos, AppleScript and the library database are in-memory, settings go to the `PhotoTagger.UITests` defaults suite, and saved filters go to a fresh temporary folder, so nothing real is read or written. `-uiScenario` picks `badLibraryPath`, `noKeywords`, `photosNotRunning` or `missingKeywordWarning`. `-uiAppearance light` forces light mode. Production launches don't use any of this.
- UI tests (`Photo_TaggerUITests`): default launch is ready to preview, unreadable library, no keywords, Photos-not-open note plus the album confirmation sheet, and the missing-keyword warning with a light-mode screenshot. They pass on the host.
- `FiltersLibraryState.swift` and `FiltersLibraryStateTests.swift` are now tracked in Git (`a450966`). Before this they existed only in the working tree.
- **Not yet verified:** the manual keyboard, VoiceOver, text-size and light/dark/Increase Contrast walkthrough. macOS has no system Dynamic Type, but every Filters view uses semantic text styles; nothing uses fixed point sizes.

## 2026-12-26 — UI plan Step 6: create an album from a filter

- Added a "Create Album in Photos…" button to the Filters preview. It appears only when the preview has at least one match and is disabled while an album is being built. It opens `AlbumConfirmationSheet`, which has an editable name (the loaded saved filter's name, otherwise the filter summary cut to 60 characters), the match count, the filter summary, and a replace warning. While the sheet is open, nothing is written to Photos. The only call it makes is a read-only `exists album` check, sent 350 ms after typing stops. When an album with the name already exists, the button reads "Replace Album".
- Added `AlbumBuilder` and the `PhotosScripting` seam (`LivePhotosScripting` uses `osascript`), so tests make no real Photos writes. `build` deletes any top-level album with that name, makes a new empty one, and adds items in chunks of 100. If a chunk fails, its items are retried one at a time, and the ones that still fail are counted. The Tag-mode work queue (`buildQueue`) now uses the same builder.
- `TaggerModel.createAlbum` runs only after Create is pressed. It re-reads every match with the new `PhotosLibraryReader.matchingUUIDs` (no 12-item cap, oldest first) and builds the album. It shows progress in the shared status line, opens the album in Photos, and then reports the final count. The report also covers items Photos refused, matches with no Photos ID that were skipped, and any change in the match count since the preview ("N matched then, M now"). If nothing matches now, no album is created.
- Fix (`c0b9937`): `createAlbum` holds `busy` for the whole build. Before this, the selection poll timed out while Photos showed its "Add N photos?" prompts and replaced the progress or result text with "Photos isn't responding".
- `previewFilter` and `matchingUUIDs` now share one evaluation path. Added `FilterMatches` / `FilterMatchResult`. `runOSA`, `asQuote` and `friendlyError` are now `nonisolated`.
- Tests: `AlbumBuilderTests` (reset then chunked adds, one-by-one retry with failure counts, stopping before any add when the album can't be made, AppleScript quoting, empty list, `albumExists` parsing and the nil case, status text) and three `matchingUUIDs` cases in `PreviewFilterTests`.
- **Verified on the real library.** Album creation, preview-to-Photos count match, and Cancel/no-premature-write checks passed; unblocking Step 7.

## 2026-12-26 — UI plan Step 4: saved filters list

- Added `SavedFilterLibrary` (`@Observable`, owned by `ContentView`), which sits on top of `SavedFilterStore`. Save As, Save, rename, duplicate and delete are each written to disk before the list changes. If a write fails, the list stays as it was and the error is shown. If the file exists but can't be read, saving is switched off for the session so the file isn't overwritten. A damaged file is moved aside by the store and the backup's name is shown. Only the app's own JSON is written; Photos is never touched. Names are trimmed, a blank name is rejected, and a name already in use (ignoring case) gets " 2", " 3" and so on.
- Added `SavedFiltersSidebar` on the left of `FiltersModeView`. It has New, Save, Save As… and a "…" menu (Revert to Saved, Rename, Duplicate, Delete…), plus the same actions on each row's context menu. Each row shows the name (tooltip if truncated) and the summary. The unsaved-changes dot appears in the header and on the loaded row. Rows that use a keyword no longer in the library show an orange warning with the keyword names, and still load. Renaming and the delete and discard-changes confirmations happen inline rather than in sheets or alerts. The missing-keyword check is skipped until the library has been read.
- Column minimum widths are now sidebar 170, editor 280 (was 320) and preview 180 (was 220).
- Added `FilterExpression.keywords` / `missingKeywords(in:)` and `SavedFilterLibraryTests`.
- Not done in this round: the Favourites/folders sidebar, icons, cached counts and the "updated" time from the Step 4 plan text.

## 2026-12-26 — Go menu, builder walkthrough, preview timing

- Added a **Go** menu (Tag ⌘1, Filters ⌘2) in the menu bar. It posts a notification that `ContentView` handles, so the shortcuts work whether or not the non-activating panel is key (QA finding 1). The old per-button shortcuts were removed to avoid double handling. Verified: both menu items switch sections in the running app.
- Builder walkthrough on the real library (Debug build): Filters opens from the menu; the empty condition shows an orange outline, the warning and a disabled Preview; choosing "AI Generated" clears all three and enables Preview; Preview shows "64 of 41,791 photos match". Not exercised: groups, none/not-all, removing and wrapping rows, the Tag round trip after editing.
- Added accessibility labels to the three builder pickers (they were unlabelled "pop up button").
- Step 5 timing (read-only, `previewFilter`, 41,791 assets, 3 runs each, steady): has 0.10 s, missing 0.10 s, and+missing 0.10 s, or of 5 keywords 0.115 s. No keyword-index cache is needed yet.
- Observed: the summary line shows `has ""` for an empty condition. Cosmetic.
- Tooling note: System Events lists every button in the panel as nameless, even those with explicit labels. Treat QA finding 2 as unconfirmed; verify with VoiceOver or the Accessibility Inspector.

## 2026-12-26 — UI plan Step 2: FilterDraft and builder

- Added `FilterDraft` (four group operators all/any/none/notAll, conditions has/missing, stable node ids, add/remove/wrap/update helpers) and `FilterDraft.issues()` for per-node validation. Expressions with no direct draft shape (e.g. `.not(.not(x))`, a bare top-level condition) load through a documented fallback that keeps their meaning but not their exact shape.
- Rebuilt `FiltersModeView` as nested group cards and condition rows with orange outlines on offending rows, a live summary, and Preview disabled while invalid.
- The draft and preview now live in `ContentView`, so they survive switching to Tag and back.
- Added `FilterDraftTests` (conversion round-trips, fallback equivalence, validation parity with `validate()`, editing). Full suite: 112 tests pass.
- Not done: runtime walkthrough of the builder, and the focus-restore, ⌘1/⌘2 and Keep-on-top QA items. The nav buttons already carry `accessibilityLabel(item.title)` in code, so QA finding 2 needs re-checking at runtime rather than a code change.

## 2026-12-26 — QA notes: UI plan Step 1 runtime walkthrough

Method: Debug build launched from DerivedData (pid 39958), real Photos library, driven with macOS Accessibility (System Events), real mouse events (a small CGEvent helper) and screenshots. Test subject: one BYU football photo with no keywords. The panel was moved left to uncover Photos and put back at its original position. Keep on top was switched on for the on-top check and restored to off (the stored setting on this machine). The clipboard text was restored. No code was changed.

**Passed (observed)**
- Navigation: six sections. Tag and Filters enabled; Intelligence, Review, Dashboard and Settings are dimmed and disabled (visually checked, tooltips "…: coming later"). Tag is the default on launch.
- Section switching by click, and ⌘1 / ⌘2 when the panel is key. Filters switched in and Tag switched back; the Filter text "zq", the selection and the status line survived the round trip.
- Selection: selecting one photo in Photos showed "1 selected", its thumbnail, "No keywords yet", and enabled the keyword buttons within a few seconds.
- Click-to-tag: "Sports - Football" applied. Photos showed the keyword, the chip appeared, the count went 1,997 to 1,998, and the entry moved to the front of Recent.
- Undo: removed the keyword (Photos showed none, count back to 1,997, Undo disabled). Repeated with a real click while Photos was frontmost.
- Chip ✕ removal: removed the keyword in Photos, status "Removed … on 1 item(s)". The count lagged about 10 s, then settled at 1,997.
- Recents: ordering updates on tagging. Undo and removal leave the entry in Recent.
- S/M/L: 5, 4 and 3 columns respectively; M restored.
- Right-click menu on a keyword button: "Work queue: photos with only "Sports - Football" (13)" and "Copy keyword name". Copy keyword name put the keyword on the clipboard.
- Choose Library: the file picker opens (at Documents); cancelled, library unchanged.
- Keep on top ON: the panel stays above Photos while Photos is the frontmost app.
- Focus: with Photos frontmost, clicking a keyword, clicking Undo and focusing the Filter field all left Photos as the frontmost app, kept the Photos selection, and still tagged correctly. The panel becomes key (focus ring, typing works) without activating Photo Tagger.

**Not performed**
- Work-queue action itself. It creates or replaces an album in the real Photos library, so only the menu was inspected.
- Selecting a library through Choose Library (cancelled).
- Multi-photo selection (one photo used); photos that already had keywords; the Add button and new-keyword field.
- Whether `pollLoop` keeps running during Filters mode. Only the displayed state surviving a switch was seen.
- Whether the nav row's extra 36 pt hurts everyday use (a judgement call).

**Findings**
1. ⌘1/⌘2 do nothing unless the panel is key. With Photo Tagger frontmost but the panel not key, ⌘2 was ignored (typing also goes nowhere). After a real click in the Filter field they work. Matches the plan's caveat; decide whether shortcuts need a global or menu-bar route.
2. The six nav buttons expose only the generic accessibility description "button"; the name is only in the tooltip. Add `accessibilityLabel`s (Step 7).
3. The Filters placeholder is a blank dark area with no text. Consider a "Filters coming soon" label.
4. Returning from Filters to Tag keeps the text but not the focus in the Filter field.
5. Keep on top is off on this machine (`keepOnTop = 0`) although the code default is on, so the panel falls behind Photos until it is toggled. Expected, but confirm the setting was intentional.
6. Counts in the grid can take up to about 10 s to update after a change (cosmetic).
7. Earlier scripted reads of the accessibility tree were intermittently empty after mode switches (the 83-element Tag tree against 16 for Filters were seen at other times). Likely a scripting artifact for large trees; not reproduced visually.
8. Two Debug instances were running at the start of QA, which made the first attempt drive the wrong window. Both had exited by the second session.

Test photo left with no keywords (verified in Photos). Step 1 remains open for the not-performed items. Step 2 is not started.

## 2026-12-26 — UI upgrade: planning, design mockup, test target

- Added `MD/UI_DEVELOPMENT_PLAN.md` (Filters mode inside the existing panel, macOS 27 minimum, Swift Testing, album creation as the only write step).
- Added `FilterMockup.swift`: Debug-only, sample-data design mockup of Filters mode (Xcode previews). Approved as the visual reference; to be removed or replaced as real views land.
- UI plan Step 0 done: added the `PhotoTaggerTests` unit test target (Swift Testing, hosted by Photo Tagger, macOS 27.2 to match the app) and its `PhotoTaggerTests` scheme. 37 tests in 5 suites pass (75 cases, counting each argument of a parameterised test separately; Xcode reports the 37), covering `FilterExpression` truth tables, validation, `Codable`, `summary`, and `previewFilter`/`readLibrary` against a generated SQLite fixture. Replaces the earlier throwaway snippet checks. No test touches a real Photos library.
- UI plan Step 1 (built, not yet walked through at runtime): split `ContentViews.swift` into `KeywordPanelView.swift` (Tag mode, same code), `KeywordViews.swift` (`ButtonSize`, `TagChip`, `FlowLayout`, `KeywordButton`), `AppNavigation.swift` (`AppSection` with all six sections, `AppNavBar`, ⌘1/⌘2), and `FiltersModeView.swift` (placeholder). `ContentView` is now the root: it owns the poll loop and the Tag panel's typed text so a mode switch doesn't reset them. Tag is the default on launch; release builds show only Tag and Filters.
- Test setup notes: the app builds with `ENABLE_DEBUG_DYLIB`, so the test target links the app's `.debug.dylib` through `OTHER_LDFLAGS` (`BUNDLE_LOADER` alone fails to link). That works for Debug builds only. Tests are not yet part of the `Photo Tagger` scheme; run them from the `PhotoTaggerTests` scheme.

## 2026-12-26 — Smart filters: core (in progress)

- Added `SmartFilter.swift`: `FilterExpression` (has / missing / AND / OR / NOT), validation (empty groups and blank keywords are invalid and never evaluated), and plain-English summaries.
- Added read-only `PhotosLibraryReader.previewFilter` that counts matches across all non-trashed photos, including untagged ones, and returns sample UUIDs (oldest first, capped at 12 by default).
- `previewFilter` returns `FilterPreviewResult`: `.success(FilterPreview)` (a real zero-match result is `.success` with `matchCount == 0`), `.invalidFilter([Issue])` (validation issues, database not opened), or `.failure(FilterFailure)` (`.libraryNotFound`, `.databaseUnreadable`, `.unrecognizedLayout`, or `.queryFailed(what)`, each with a user-facing `message`).
- Validation trims whitespace and newlines, so a tab/newline-only keyword is `.blankKeyword`. Matching itself stays exact and case-sensitive.
- `readLibrary` keyword counts use `COUNT(DISTINCT a.Z_PK)` so they cannot exceed a `.has(k)` preview. Not yet checked against a real library.
- Built successfully; semantics checked with 107 passing code-snippet checks (not saved as tests). No UI yet and no Photos writes.
- Known limits: `previewFilter` loads all asset and keyword rows, so call it from a detached task; performance on 100k+ libraries is unmeasured. `.tooDeep` stops validation below the depth limit, so deeper issues appear only after it is fixed. A missing library folder is `.libraryNotFound`; a library whose database can't be opened (permissions, lock, or no database file) is `.databaseUnreadable`. macOS can report a permission block as a missing file, so a protected library may still surface as `.libraryNotFound`.

## 2026-12-26 — Architecture extraction

- Split the original app source into app setup, configuration, keyword grouping, model/integrations, and view files.
- Moved read-only SQLite queries to `PhotosLibraryReader` and AppleScript execution and selection parsing to `PhotosAutomation`.
- Preserved existing behavior and built the `Photo Tagger` scheme successfully.
- Updated the architecture snapshot and marked the architecture phase complete.
- Recorded as Git commit `c0a75c4` (`Separate Photo Tagger architecture components`).
- Marked `PhotosLibraryReader` as `nonisolated` so detached tasks call it without main-actor warnings, and removed an unused `SQLite3` import from `TaggerModel.swift`.

## 2026-12-26 — Foundation

- Added the PhotoTagger Extreme master plan, current architecture snapshot, and development roadmap.
- Recorded the planning documents as Git commit `334f260` (`Add PhotoTagger Extreme development plan`).
- Recorded the existing app as Git baseline commit `8308e33` (`Baseline existing Photo Tagger app`).
- Added `.gitignore` rules for Xcode user state, build products, and Finder metadata.
- Built the existing `Photo Tagger` scheme successfully. No application source code was changed.

## 2026-12-27 — Phase 00 FrameWork Studio baseline

- Recorded verified project, Git, architecture, backup, build and test baseline in `MD/` and `QA/`.
- Copied the approved FrameWork Studio HTML prototype and Decision Guide into `Design/`.
- Added the phased modernization roadmap and Phase 01 shared appearance plan.
- No production source behavior changed; no commit or push.

## 2026-12-27 — Phase 01 shared shell and appearance

- Added centralized FrameWork Studio light/dark palettes, typography, spacing, radii, semantic states, button styles, navigation styles, status indicators, count badges, section headers, cards, and a reusable search field.
- Added a persisted System/Light/Dark app appearance preference shared by the application toolbar and native View > Appearance menu.
- Styled the shared top navigation, added a live keyword-count status and review-ready badge, and kept all six workspaces in the existing content/state tree.
- Added four appearance preference tests and three shell/navigation UI tests. Full suite: 196 passed.

## 2026-12-27 — Startup crash investigation

- Preserved two AppKit startup crash reports and the unified log for incident `9120BBDC-4DA0-4397-9596-854B5E19959E` in `QA/Phase01/Incidents/`.
- Confirmed both crashes followed direct execution of the app's Mach-O executable from the Codex command environment. The first was the Phase 01 Debug build with `-uiTesting YES -uiAppearance light`; the second was an isolated Phase 00 baseline Debug build with the same arguments. Both aborted during AppKit/LaunchServices registration before SwiftUI app initialization. Phase 00 reproduces, so Phase 01 changes are not required to trigger this failure.
- Unified log records `_RegisterApplication(), unable to get application ASN from launchservicesd ... aborting.` `open -na` returned `kLSNoExecutableErr` in this environment. Diagnosis: high confidence that this automated launch context lacks a valid LaunchServices app registration; no source change is supported by the evidence.
- Per development rules, direct app invocation, temporary app launches and UI tests are suspended pending Andy's manual Xcode Command-R result. Existing automated results (196 passed, including UI tests) are pre-suspension and are not visual acceptance. See `QA/PHASE_01_STARTUP_CRASH.md`.
- Build passed. Required desktop screenshots and final visual comparison remain blocked by the headless macOS capture environment; see `QA/PHASE_01_REPORT.md`.

## 2026-12-27 — Phase 01 resume and startup incident closure

- Andy performed five independent cold launches through Xcode Command-R: 5 passed, 0 failed, 0 crashes. Closed the startup incident as a direct-launch environment limitation. The two Codex direct-executable failures and isolated Phase 00 reproduction remain evidence of that launch-path limitation; the exact underlying system failure mechanism is unconfirmed. No crash-driven source repair or rollback was made.
- Latest Xcode compile-only build passed with 0 errors. Fresh isolated Phase 01 appearance unit tests: 4 passed, 0 failed, 0 skipped. UI tests were not run.
- Preserved the earlier 196/196 test result as historical evidence only; it is not a fresh test result.
- Updated acceptance status, QA report, current status, startup incident disposition, and independent QA handoff. Remaining work is screenshot capture plus visual, resizing, keyboard/focus, VoiceOver, contrast, System-following, and persistence review. Automated UI testing remains suspended until a supported UI-test launch mechanism is verified.
- No production Photos metadata, personalization, or saved user data was intentionally changed. No commit, push, install, or Phase 02 work.

## 2026-12-28 — Phase 01 corrective implementation

- Corrected System palette resolution using the current effective AppKit appearance, with SwiftUI environment fallback and unit coverage for Aqua/Dark Aqua mapping.
- Kept the selected compact navigation label at intrinsic width, made workspace/selection accessibility semantics explicit, and retained library status in the compact shell.
- Flattened the toolbar and native appearance choices so each mode is a direct menu item with the active choice marked.
- Compared Tag and Filters layout changes with baseline `751c2f7`; Tag toolbar controls and Filters pane sizing are unchanged, while a new side-by-side Filters preview action could affect intrinsic width. D6/D7 remain deferred to their dedicated workspace phases.

## 2026-12-28 — Phase 01 final acceptance reconciliation

- Recorded Andy's completed human acceptance: D8 activation 6/6, read-only Photos integration 7/7, D4 native appearance menu structure/checkmarks/synchronization/System selection PASS, D5 healthy status visibility/tooltip PASS, D1 appearance regression 8/8, D2 responsive navigation 9/9, and persistence 7/7. The initially reported Light-to-System failure was an accidental selection and was explicitly corrected. Earlier D1 failure evidence remains historical and is superseded by this acceptance result.
- Manual VoiceOver was explicitly waived for Phase 01; it is not reported as passed. Increase Contrast, Reduce Motion, Dynamic Type, and Full Keyboard Access checks remain unperformed.
- Latest compile-only build: 0 errors. Explicit `PhotoTaggerTests` execution: 186 passed, 0 failed, 0 skipped. An unrestricted scheme run was canceled after entering the suspended UI test target and is not a completed test result.
- D6 source comparison to `751c2f7`: `KeywordPanelView.swift` has only the search accessibility identifier; Tag toolbar layout is unchanged. Formally defer Tag overflow repair to Phase 02. D7 Filters three-pane structure and width constraints are unchanged, but Phase 01 adds a second adjacent preview action that may increase intrinsic width. Attribute remains unresolved; defer Filters repair to Phase 03 pending before/after comparison.
- Historical screenshots remain in `QA/Phase01/Screenshots/` (55 captures). No current corrected-build screenshots were supplied. See `QA/PHASE_01_FINAL_ACCEPTANCE.md` for missing evidence and the consolidated Grok audit brief. Phase 01 remains `BLOCKED_HUMAN` until that review is complete.
- Xcode build passed with 0 errors; focused appearance tests passed 5/5. UI tests were not run. See `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`.
- Preserved historical QA and screenshot evidence. No app launch, commit, push, install, or Phase 02 work.

## 2026-12-28 — Phase 01 corrective follow-up

- View menu: single "Appearance" submenu with System/Light/Dark and checkmarks; the toolbar selector is unchanged.
- Library status: tooltips for healthy and loading states (unavailable already had one).
- Static review of R1/R3/R4 found no concrete defect. Build passed; 5 appearance tests passed.

## 2026-12-28 — D8 application activation/native menu investigation

- Recorded the human-confirmed failure to restore Photo Tagger's native menu after returning from another app as D8.
- Compared `PhotoTaggerApp.swift` to Phase 00 baseline `751c2f7`: the `.nonactivatingPanel` style and `orderFrontRegardless()` presentation predate Phase 01. No Phase 01 activation-policy override, explicit activation call, menu replacement, or menu lifecycle change was found. The appearance bridge only publishes effective appearance and does not manipulate activation.
- Added targeted unified logging for app activation/deactivation, panel key status, activation policy, app active state, and native main-menu presence/titles. No behavioral workaround was applied because runtime activation and menu registration remain unverified and the existing non-stealing panel behavior must be preserved.
- Supported Xcode build passed with 0 errors; focused `AppearancePreferenceTests` passed 6/6. UI tests were not run and the app was not launched.
- Related D4 checkmark/System selection and D5 tooltip observations remain open; D7 attribution remains unresolved. D8 was prioritized and none of those findings was modified here.
- Cause remains unresolved pending Xcode-hosted graphical verification. D1 appearance behavior and workspace state remain acceptance requirements.


## 2026-12-28 — D1 startup lifecycle correction

- `PhotoTaggerApp/AppearancePreference.swift`: removed the early `NSApp.effectiveAppearance` dereference from `AppAppearanceStore.init`; the store uses a safe Light fallback when no AppKit appearance is available.
- `PhotoTaggerApp/PhotoTaggerApp.swift`: after the hosting view is attached during `applicationDidFinishLaunching`, seeds the shared store from the view's effective appearance. Preserved the event-driven `viewDidChangeEffectiveAppearance()` update path.
- `PhotoTaggerTests/AppearancePreferenceTests.swift`: added unavailable-appearance fallback and subsequent appearance-resolution coverage.
- **Verified:** Xcode build passed (0 errors); focused appearance tests passed 6/6. No app launch or UI tests. Human Xcode Command-R startup verification remains required; see `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`.

## 2026-12-28 — D8 normal activating window

- Confirmed Photos selection, tagging, and read-only library access do not depend on a nonactivating panel; nonactivation only supported the previous Photos-frontmost workflow.
- Replaced the nonactivating panel configuration with a standard titled `NSWindow`; launch and Dock reopen bring it key and forward through normal window behavior. Preserved the SwiftUI root, Photos integrations, frame autosave name, sizing, Keep on Top preference, appearance store, and workspace state owners.
- Corrected confirmed double-escaped Swift interpolation in appearance lifecycle diagnostics.
- Xcode compile-only build passed with 0 errors. An initial unrestricted scheme run entered `Photo TaggerUITests` and was canceled; that interrupted run has no completed result. The follow-up explicitly selected only `PhotoTaggerTests` and passed 186 cases (0 failures). Human graphical acceptance is required before closing D8.
- No app launch, production Photos metadata write, commit, push, install, or Phase 02 work.
# 2026-12-28 — Phase 02G.2R1 targeted safety and presentation corrections

- Replaced the compact New Keyword native popover with an in-panel modal barrier that consumes outside clicks, blocks background keyboard activation, excludes background controls from accessibility, and restores focus by current toolbar tier. Invalid Return preserves draft; tier changes close the modal without clearing nonempty draft text.
- Corrected Light appearance all-applied tile foregrounds and selected density segment styling. Added visible density keyboard focus and left/right navigation. Aligned compact New Keyword button content to 24 pt height.
- Added localized singular/plural library-count grammar and focused policy/recorder tests. NQA-02G2-06 remains unchanged because the shell pill is sourced from the authoritative latest Photos library snapshot and the isolated fixture snapshot is static.
- Host Debug/Release builds and full enabled unit suite pass: 163 functions / 22 suites / 272 expanded cases. Release Native QA feature markers are excluded. Independent native QA remains required; no acceptance, commit, or push.
- Full report and evidence: `../QA/Phase02/Phase02G2R1/PHASE_02G2R1_IMPLEMENTATION_REPORT.md`.
