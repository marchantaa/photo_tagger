# Phase 02G.2 — Keyword Presentation and Adaptive Toolbar

**Implementation:** Complete within the authorized 02G.2 boundary.  
**Disposition:** **PHASE 02G.2 — READY FOR INDEPENDENT HOST VERIFICATION** (host gates are also recorded as passed below; independent native visual/accessibility QA remains outstanding).  
**Architectural acceptance:** Not claimed.  
**Baseline:** `main` at `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`, version/build `4 / 1`. Index was empty at start. Existing untracked artifacts and planning documents were preserved.

## Implemented requirements

- Keyword tiles now use a noninteractive state mark: check for All, minus for Partial, and an empty square for None. Empty selection uses a muted empty mark and disables tile activation. Partial tiles use the approved softened 1.25 pt dashed outline.
- Partial tiles show `applied/selected` fractions. Library-wide counts remain in a separate trailing line and remain sourced from the existing library snapshot.
- The full keyword string remains the Button's accessibility label, tooltip and model/action identity, even when `displayLabel` removes the category prefix visually. Recent and Category copies continue calling the same O(1) model state accessor and use the same tile component.
- S/M/L now use the refined targets: 34/44/58 pt minimum heights, 152/186/226 pt adaptive minimum widths, 12/13/13.5 pt label sizes, and 1/2/3 line limits. Large density adds the existing category prefix as an 11 pt subtitle.
- Tiles include hover outline, pressed opacity and a 2 pt keyboard-focus outline. VoiceOver receives the full keyword, applied/partial/unapplied/disabled state, selection fraction when partial, separate library count and an action hint.
- The Tag Action Toolbar uses one row at widths >=701 pt and two rows at 600–700 pt. Search, density, New Keyword, Undo, Refresh, Library and Settings controls remain available. The settings menu retains Keep on Top, Choose Library, reload and current path. Existing pane access stays in the accepted drawer access bar.
- At 701–960 pt, New Keyword is a compact plus control with a popover containing the existing name field and Add action. It still calls the existing `addNewKeyword` path once. At wider and minimum widths the existing entry/add controls remain inline.

## Preserved behavior and boundaries

- `TaggerModel.selCounts` remains the cached source for O(1) `state(of:)`; no per-tile selected-asset scan or separately mutable state cache was added.
- A tile remains one Button with one callback and one `model.toggle(kw)` call. All removes from all selected assets; Partial adds only to missing assets; None adds to all. Empty selection stays disabled. There is no new tile metadata-write path, optimistic state, reconciliation or Undo architecture.
- Exact String identity, grouping, Recent order, selection chips/forced removal, umbrella handling, write serialization and busy guards remain unchanged. No canonical IDs or normalization were introduced.
- Density still uses the existing `buttonSize` preference key. No second density preference was added.
- Phase 02G.1 pane thresholds, saved/effective preferences, divider behavior, manual visibility/restoration/reset, thumbnail rendering/accounting/placeholders, `+2` badge, drawer isolation, Native QA routing/recorder and non-Tag workspace source paths were not redesigned.
- No 02G.3 persistent Scope/inspector/preview work, 02G.4a write outcome/reconciliation, 02G.4b operation feedback/shared Undo, 02G.5 integration, or Intelligence/Review redesign was added.

## Modified files

- `PhotoTaggerApp/KeywordViews.swift` — density values, state presentation mapping, tile visuals and accessibility.
- `PhotoTaggerApp/KeywordPanelView.swift` — one consistent state value per rendered tile; adaptive action toolbar and compact New Keyword popover.
- `PhotoTaggerApp/TagWorkspaceView.swift` — passes the already resolved center width to the toolbar; no responsive algorithm change.
- `PhotoTaggerApp/TaggerModel.swift` — `KeywordState` conforms to `Equatable` for presentation mapping/tests; state and operation behavior unchanged.
- `PhotoTaggerTests/KeywordPresentationTests.swift` — six focused presentation/density/toolbar/exact-string tests.
- `PhotoTaggerTests/NativeQATests.swift` — isolated write recorder test now asserts exactly one attempted/accepted operation for one synthetic toggle.
- `handoff.md`, `MD/AI_HANDOFF.md`, `MD/CURRENT_STATUS.md`, `MD/IMPLEMENTATION_ROADMAP.md`, `MD/CHANGELOG.md` — current implementation/verification relay. Historical entries are preserved.
- `QA/Phase02/PHASE_02G2_IMPLEMENTATION_REPORT_20261228.md` and `QA/Phase02/Phase02G2HostVerification/Logs/` — report and host logs/count/hash inventory.

## Design decisions and deviations

- The approved visual spec illustrates a fuller New Keyword dialog with category selection and an apply-now option. This checkpoint retains the existing exact-string input and `addNewKeyword` behavior, using a compact popover only where the one-row toolbar needs it. It does not add category selection or alter creation/application semantics. This keeps the work inside the authorized toolbar refinement and avoids new metadata behavior. Andy should include this presentation in native review.
- Toolbar mode is resolved from the accepted effective center width, while the 600–700 pt two-row behavior follows the approved workspace-width tier. Pane thresholds and layout resolution are unchanged.
- The preflight's proposed one-snapshot lookup is unnecessary: the current `state(of:)` is already O(1) against `selCounts`; both duplicate tile copies call that same accessor. No redundant state map was introduced.
- Multi-digit overflow remains deferred to 02G.3. NQA-09 remains low priority; V-003 remains mandatory in 02G.5; direct AX activation was not performed; automated UI tests remain suspended; the prior overflow clipping cause remains uncertain.

## Host verification

Final source was verified with host Xcode commands using unique DerivedData at `/Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G2-20261228/`.

| Gate | Result | Evidence |
| --- | --- | --- |
| Debug build | PASS, exit 0, 0 errors | `Phase02G2HostVerification/Logs/debug-build-final.log` |
| Release build | PASS, exit 0, 0 errors | `Phase02G2HostVerification/Logs/release-build-final.log` |
| Full enabled unit target | PASS, exit 0 | `Phase02G2HostVerification/Logs/unit-tests-final.log` |
| Release Native QA exclusion | PASS; all queried QA strings and symbols 0 | `Phase02G2HostVerification/Logs/native-qa-readiness-final.txt` |

Each final build emitted one benign warning: `Metadata extraction skipped, no AppIntents.framework dependency found`.

- Configured test inventory: **170 enabled, 0 disabled** = 158 `PhotoTaggerTests` unit identifiers + 12 `Photo TaggerUITests` identifiers.
- Unit result: **158 unique test functions, 22 suites, 267 expanded cases passed; 0 failed, 0 skipped, 0 not run.** There are 17 parameterized functions / 126 argument runs. Baseline delta: +6 unit functions, +1 suite, +6 expanded cases, corresponding to six new non-parameterized presentation tests. Existing parameterized cases remain intact.
- The 12 excluded automated UI identifiers (suspended; not run):
  - `Photo_TaggerUITests/testDefaultLaunchIsReadyToPreview()`
  - `Photo_TaggerUITests/testBadLibraryPathShowsUnreadableLibraryState()`
  - `Photo_TaggerUITests/testNoKeywordsShowsEmptyKeywordState()`
  - `Photo_TaggerUITests/testPhotosNotRunningNoteAndAlbumConfirmation()`
  - `Photo_TaggerUITests/testMissingKeywordWarningWithLightModeScreenshot()`
  - `Photo_TaggerUITests/testToolbarAppearanceChangesKeepWorkspaceAndDraftState()`
  - `Photo_TaggerUITests/testNativeViewAppearanceMenuSharesToolbarPreference()`
  - `Photo_TaggerUITests/testAllWorkspaceNavigationRemainsAvailable()`
  - `Photo_TaggerUITests/testMissingKeywordWarningInDarkMode()`
  - `Photo_TaggerUITests/testMissingKeywordWarningWithIncreasedContrast()`
  - `Photo_TaggerUITests/testMissingKeywordWarningInDarkModeWithIncreasedContrast()`
  - `Photo_TaggerUITests/testUnreadableLibraryStateInDarkMode()`

The sandboxed shell attempt using the pre-existing DerivedData folder failed before compilation because that folder was not writable and `swift-plugin-server` returned a malformed `StateMacro` response. This was followed by successful final host Debug/Release builds and the full host unit suite. An Xcode MCP RunSomeTests attempt was not used as the final gate: it reported one parameterized case as “No result”; the full host `xcodebuild test -only-testing:PhotoTaggerTests` run passed all expanded cases.

## Native QA readiness

- App: `/Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G2-20261228/Debug/Build/Products/Debug/Photo Tagger.app`
- Bundle ID: `devplaceholder.HTFF6JVN.Photo-Tagger`; version/build `4 / 1`.
- Launcher SHA-256: `bcbe8b1b3c49a17e7e676a93287039cfd74118d271c7f7b1da943ff435d2a4ab`
- Debug dylib SHA-256: `576d5e23b450d645bff6075245e6e6226d039909cdd9b8767e3734f3caac6c44`
- Info.plist SHA-256: `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21`
- Build timestamp: `2026-12-28 22:39:25 MST`.
- Isolated launch command (not run):

  `open -n "/Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G2-20261228/Debug/Build/Products/Debug/Photo Tagger.app" --args -nativeTagQA -qaFixture sixMixed`

- Debug positive control contains the `nativeTagQA` marker. Release has zero queried `nativeTagQA`, `qaFixture`, NativeQA control/recorder/fixture strings or NativeQA symbols.
- Neither app was launched or installed. No normal preference mutation, real Photos operation, or UI automation occurred.

### Independent native acceptance matrix

| Area | Fixtures / widths | Verify |
| --- | --- | --- |
| Appearance and states | Light and Dark; `sixApplied`, `sixPartial`, `sixUnapplied`, `none` | Check, minus/fraction/dashed outline, empty mark, disabled state; state remains clear without color. |
| Selection counts | `none`, `oneApplied`, `sixApplied`, `sixPartial`, `sixUnapplied` | No-selection tagging disabled; counts/fractions never confused; one and six selection layouts readable. |
| Recent/Category | `sixPartial`, then `representative139` | Same exact keyword state in Recent and Category; Recent order preserved; one pointer activation records one intended operation. |
| Density and labels | S/M/L; long synthetic labels; `representative139` | Tile sizing/line limits, category subtitle, count/fraction fit and keyboard focus remain legible. |
| Toolbar | workspace 1280, 809, 701 and 600 pt | One-row containment above 700, two-row containment at 600–700; search, New Keyword, Undo, Refresh, Library/Settings and pane access reachable; no thumbnail/title overlap. |
| Keyboard/accessibility | all states and compact widths | Tab/Shift-Tab and Space; visible focus; spoken full keyword/state/fraction/library count; disabled activation does not record. Direct AX activation remains NOT PERFORMED. |
| Drawer isolation | Categories/Selection at 600/701 where available | Existing modal pointer/keyboard containment and read-only AX hierarchy isolation remain intact. |
| Recorder controls | isolated QA negative launch and explicit `sixUnapplied` positive control | Negative route leaves recorder inert; one tile action yields one attempted then accepted/rejected operation with synthetic asset IDs. |
| Regression | one non-Tag workspace; single-digit `+2` at a touched compact width | No non-Tag visual effect; accepted thumbnail accounting and full `+2` badge remain visible. Multi-digit badge is not part of this checkpoint. |

## Remaining blockers and risks

- Independent native visual/keyboard/accessibility QA is still required. The source and unit suite cannot establish final native appearance, toolbar fit or focus feel. No architectural acceptance is asserted.
- Compact New Keyword popover should be reviewed by Andy against the refined toolbar/long-keyword mockups. It keeps current create/apply semantics and does not implement the design document's category/apply-now dialog.
- Native QA must use only the exact isolated command above and synthetic fixtures. Existing safety/deferral limits remain in force.
- Phase 02G.3 and all later implementation remain unauthorized. Do not stage, commit or push.

## Human Receipt

- Status: `BLOCKED_HUMAN` — implementation and host gates are complete. Please assign independent isolated Native QA and review the compact New Keyword presentation. This report does not claim architectural acceptance or release approval.
- No app installation or launch, real Photos write, normal preference mutation, version change, automated UI test, stage, commit, push or artifact deletion was performed.
