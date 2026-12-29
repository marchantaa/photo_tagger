# Phase 02G.0 — Engineering Preflight

**Status:** `PHASE 02G.0 — PREFLIGHT COMPLETE, READY FOR REVIEW`
**Authorization:** Documentation and inspection only. Production implementation is not authorized.
**Date:** 2026-12-28
**Accepted Phase 01 checkpoint:** `b56336789caded50052bfc8aa3578505d4df8efd`

## Executive summary

The refined Tag workspace package was found, preserved, and integrated under [`../Design/Phase02/Refined/`](../Design/Phase02/Refined/). The visual design is accepted as the product direction; prototype assertions remain simulated evidence and do not establish native macOS behavior. No production source, build setting, version, Photos data, or installed app was changed.

The current architecture has reusable foundations for selection polling, keyword grouping and state, serialized writes, a single in-memory Undo stack capped at 20, exact prior keyword arrays, recent/extra keyword persistence, work queues, shared appearance, and a 600 pt minimum window. It does not yet provide typed per-asset write outcomes, post-write verification, a stale-selection state, persistent pane preferences, or local thumbnail focus. A safe partial/uncertain write design therefore requires an architect-approved model change before implementation.

## 1. Repository verification

- Repository: `/Users/andymarchant/Documents/Phototagger`.
- Branch: `main`; HEAD is the accepted Phase 01 checkpoint above. No commits or pushes were made.
- Working tree at preflight start: 7 modified tracked documentation/relay files and numerous untracked Phase 01 QA artifacts, an agent skill, incident logs, screenshots, archives, and `scripts/project-status/`. These were left intact. The pre-existing edits were present before this preflight and are not attributed to it.
- Tracked modifications at start: `MD/ACCEPTANCE_CRITERIA.md`, `MD/AI_HANDOFF.md`, `MD/CURRENT_STATUS.md`, `MD/DESIGN_SPECIFICATION.md`, `MD/IMPLEMENTATION_ROADMAP.md`, `QA/PHASE_01_FINAL_ACCEPTANCE.md`, `handoff.md`.
- Phase 01 relationship: HEAD exactly equals `b56336789caded50052bfc8aa3578505d4df8efd`; there are no committed source changes after it. The listed documentation edits are uncommitted working-tree changes. No reset, checkout, stage, or commit was performed.
- App target settings from Xcode: marketing version `4`, build `1`, macOS deployment target `27.2`. No build was run. The current built product was not inspected, so these are configured target values, not a claim about an installed app.
- Existing documentation includes `MD/CURRENT_ARCHITECTURE.md`, `MD/CURRENT_STATUS.md`, `MD/DESIGN_SPECIFICATION.md`, `MD/ACCEPTANCE_CRITERIA.md`, `MD/IMPLEMENTATION_ROADMAP.md`, `MD/AI_HANDOFF.md`, `MD/UI_DEVELOPMENT_PLAN.md`, and Phase 01 QA records. The newly supplied preflight supersedes earlier broad workspace-customization planning where it conflicts: approved Phase 02 customization is Tag-only.
- Preservation requirement: all pre-existing modified and untracked files remain untouched by this preflight. The exact source archive is copied into the design hierarchy and retained alongside extracted references.

## 2. Integrated design references

Source archive: `/Users/andymarchant/Downloads/Photo_Tagger_Phase02_Visual_Design_Package_Refined.zip` (retained unchanged). Repository copy: [`../Design/Phase02/Refined/Photo_Tagger_Phase02_Visual_Design_Package_Refined.zip`](../Design/Phase02/Refined/Photo_Tagger_Phase02_Visual_Design_Package_Refined.zip).

- Refined specification: [`../Design/Phase02/Refined/PHASE_02_TAG_WORKSPACE_VISUAL_DESIGN_SPEC_REFINED.md`](../Design/Phase02/Refined/PHASE_02_TAG_WORKSPACE_VISUAL_DESIGN_SPEC_REFINED.md)
- Prototype: [`../Design/Phase02/Refined/Phase02_Tag_Workspace_Prototype_Refined.html`](../Design/Phase02/Refined/Phase02_Tag_Workspace_Prototype_Refined.html)
- 11 supplied synthetic visual references: `../Design/Phase02/Refined/mockups/01_normal_dark_1280.png` through `11_future_intelligence_concept.png`.

No artifact was missing. The archive lists 13 members: the specification, prototype, and 11 mockups. The specification's six product decisions are recorded separately in [`PHASE_02_PRODUCT_DECISION_REGISTER.md`](PHASE_02_PRODUCT_DECISION_REGISTER.md); all six are approved in the supplied design package. Its six corrective findings are recorded in [`PHASE_02_CORRECTIVE_FINDINGS.md`](PHASE_02_CORRECTIVE_FINDINGS.md).

Visual design acceptance and native implementation acceptance are separate gates. The reported 40/40 Playwright assertions apply only to the simulated HTML prototype and are not native macOS QA evidence. All responsive dimensions and breakpoints remain native verification targets.

## 3. Existing architecture and source map

Paths are Xcode project-relative under `Phototagger/PhotoTaggerApp/`.

| Concern | Existing source and verified behavior |
| --- | --- |
| Tag workspace layout | `ContentViews.swift` selects `KeywordPanelView` for Tag; window has `minWidth: 600`, shared shell is above the workspace. There are no Tag split panes or saved pane-width preferences. |
| Category navigation/grouping | `KeywordPanelView.sections`, `buildSections`, `displayLabel`; grouping rules are in `KeywordGrouping.swift`. Recent is rendered before grouped categories. |
| Keyword grid and whole-tile state | `KeywordPanelView` builds adaptive `LazyVGrid`; `KeywordViews.swift` contains `KeywordButton` and `ButtonSize`. State is `none/some/all`, based on `TaggerModel.state(of:)`. |
| Exact keyword identity | `TagCount.id` is the keyword name; grid `ForEach` uses the exact `String`; selection counts, recent values, and extra keywords are keyed/stored as strings. No canonical keyword ID layer exists. |
| Recent/extra persistence | `TaggerModel.noteRecent`, `clearRecent`, `addNewKeyword`, `init`; `UserDefaults` keys `recent` and `extraKeywords`. `AppConfiguration.swift` owns related configuration and grouping preferences. |
| Selection refresh and thumbnails | `TaggerModel.pollLoop`, `fetchSelection`, `setItems`, `forceRefresh`; `PhotosAutomation.readSelectionScript` reads selected media IDs and keyword arrays. `ThumbnailLoader.swift` retrieves cached derivatives; `setItems` takes up to eight images. Current UI has no separate local focus selection. |
| Keyword create/apply | `KeywordPanelView` New Keyword UI calls `TaggerModel.addNewKeyword`; it persists a new exact string then invokes normal toggle/application. `toggle` refreshes selection before computing target arrays. |
| Keyword writes and operation serialization | `TaggerModel.toggle`, `apply`, `busy`, and `PhotosAutomation.runOSA`; `toggle`, `undo`, Review apply, and album creation wait on the same model busy flag. Tag write is an AppleScript batch. |
| Umbrella/forced removal | `TaggerModel.umbrellaOf` and `toggle(_:forceRemove:)`; current-tag chips invoke force removal. Existing umbrella stripping and keep-umbrella rules are configuration-backed. |
| Undo | `TaggerModel.undoStack`, `UndoStep`, `pushUndo`, `undo`; one shared in-memory stack is capped at 20 and stores exact asset IDs and prior arrays for successful writes. Review application also pushes to this stack. `KeywordPanelView` exposes the Tag Undo button; Review directs users back to Tag Undo. |
| Work-queue albums | `TaggerModel.buildQueue`, `openFilterWorkQueue`; `PhotosLibraryReader.onlyKeywordUUIDs`; `AlbumBuilder` and `PhotosScripting` create and fill Photos albums. |
| Menus and shortcuts | `AppNavigation.swift` defines Go shortcuts ⌘1–⌘6. `PhotoTaggerApp.swift` installs commands; `AppearanceControls.swift` defines appearance commands. No existing Tag-specific menu command or shortcut was found. The ordinary text-editing Undo command remains an AppKit/SwiftUI behavior to preserve and verify. |
| Appearance and persistence | `FrameWorkDesignSystem.swift` supplies shared tokens; `AppearancePreference.swift` and `AppearanceControls.swift` persist and expose System/Light/Dark. Tag density currently uses `@AppStorage("buttonSize")` in `KeywordPanelView`, with S/M/L-like existing button sizes; no Tag pane layout store exists. |
| Intelligence/Review safeguards | `IntelligenceModeView.swift`, `ReviewCenterView.swift`, `ReviewCenterModels.swift`, and `TaggerModel.applyReviewKeywords` retain the existing proposal and explicit-apply flow. New Tag layout work must not change these contracts. |

## 4. Engineering gates

### P02-I01 — Write outcome verification

**Verified today:** `TaggerModel.apply(_:)` issues one AppleScript program containing all requested asset assignments and returns a `Bool` based on stderr. It does not parse per-asset results or reread target metadata after writing. A non-empty error, including timeout, is reported as failure even though earlier statements may have changed Photos. `toggle` captures changed asset IDs and old keyword arrays before calling `apply`, but adds an Undo step only when the batch returns success. A false result is therefore not proof that zero assets changed. Review currently calls the same Boolean write separately per asset; that improves granularity but still cannot resolve timeout/uncertain outcomes. No silent retry currently exists.

**Safe proposed reconciliation:** freeze the exact target IDs and old arrays before the write; represent each result as confirmed, failed, or uncertain; after any error/timeout read current keyword arrays for those exact IDs; classify desired arrays as verified success, unchanged old arrays as verified unchanged, and unreadable/other values as uncertain. Do not retry a write automatically. Add Undo only for verified changed assets, storing their exact original arrays. Keep uncertain IDs visible and block unsafe follow-up writes until reconciliation. Never equate zero confirmed writes with zero changed assets.

This requires a typed model-level outcome and targeted metadata-read path, likely in `TaggerModel.swift` and `PhotosAutomation.swift`. Approval of that architecture is required before implementation. The current design's partial/uncertain recovery UI must not imply the existing Boolean bridge already supports it.

### P02-I02 — Responsive layout

**Verified today:** the shared window minimum is 600 pt. The Tag view is one adaptive keyword panel; native split panes, rail/inspector sizing, collapse state, and layout restoration do not exist.

**Approved targets:** rail 210 pt (168–300), inspector 288 pt (240–380), keyword usable minimum 360 pt, single-photo cached preview 168 pt (110–240), Medium density. Keep saved user preferences separate from effective layout. Automatic collapse changes effective presentation only, never stored preferences; expansion restores the saved configuration when feasible. Collapsed panes need temporary drawers and an explicit restore path.

**Feasibility:** calculate from actual available workspace width after shell, horizontal insets/padding, and dividers. For inline rail + center + inspector, require `effectiveAvailableWidth >= railWidth + inspectorWidth + 360 + dividerWidths`. With 1 pt dividers and defaults this is 860 pt before outer insets; at 701 pt a 380 pt preferred inspector plus 360 pt center plus divider already needs 741 pt before padding, so it cannot remain inline. At 1280 pt, the raw default center remainder is 780 pt before outer padding. At 809 pt, an inline default inspector leaves 520 pt raw for the center after one divider. Treat these as examples, not universal breakpoints; recompute from actual customized widths and measured insets. Do not encode fixed width thresholds as universal pane-feasibility rules.

### P02-I03 — Selection safety

**Verified today:** selection is polled about once per second; failed reads clear the displayed selection instead of preserving stale IDs as usable. `toggle` serializes with the model busy flag, refreshes immediately before deriving updates, then captures IDs and arrays into local operation values. A selection change after target capture does not redirect that write because the captured IDs are sent. Refresh and operations serialize by waiting on `busy`.

**Gaps/risks:** there is no explicit refreshing/invalid/partial-snapshot state or revision token. Selection may change during the AppleScript read and the returned snapshot can already be stale when displayed. Parsing drops malformed records with `compactMap`, potentially yielding a partial set without a validity marker. New Keyword does not retain a selection snapshot while its sheet is open; its apply action uses the current refreshed selection when invoked. Thumbnail display is positional `[NSImage]` with no asset IDs, so adding local focus requires a separate ID-backed focus value and must never feed operation scope. Undo targets the original IDs (good) but does not reconcile them before restoring. Proposed guard: expose valid snapshot identity/revision and read status; capture a stable operation target after refresh; disable writes for invalid/incomplete reads; make sheet wording explicitly use the live selection at apply time or invalidate/refresh its confirmation on change; keep preview focus independent; reconcile Undo against captured IDs and report uncertainty.

### P02-I04 — Authoritative Undo

**Verified today:** one `TaggerModel.undoStack` is the source for availability and all current Undo UI; the stack has a 20-step cap and stores exact IDs and original arrays. Undo uses these IDs irrespective of current Photos selection. Review applies into the same stack. Normal text-editing Undo must retain precedence over metadata Undo.

**Risks:** `undo()` removes the step before waiting for `busy`; failure does not restore it. Boolean write outcomes can make Undo unavailable after partial/uncertain changes. Keep one history and one availability source across any new toolbar, menu, drawer, or feedback affordance. Serialize before consuming the history entry, retain/reconcile an entry when outcome is uncertain, and only report completion after verification. Do not add a second history.

### P02-I05 — Native accessibility and toolbar audit

**Verified today:** Go menu owns ⌘1–⌘6; appearance has its own View commands; Tag Undo is currently a button. No proposed Tag shortcuts are registered, so reserve and test new shortcuts against Go, appearance, and standard text-editing commands. Preserve the existing six-workspace navigation.

**Native acceptance still required:** 600 pt minimum; dynamic pane math and resizing; toolbar overflow/tooltip labels; full New Keyword flow at narrow width; long names; keyboard focus/activation; VoiceOver; Increase Contrast; temporary drawer focus, Escape/outside dismissal, and focus return; Light/Dark appearance; all All/Partial/None/disabled states; and system Undo precedence. Prototype assertions do not satisfy these checks.

## 5. Controlled implementation checkpoints

Each checkpoint remains proposed and unauthorized until architectural review and separate implementation authorization.

| Checkpoint | Expected files and dependencies | Protected behavior and proposed verification | Manual acceptance, risks, rollback, decisions |
| --- | --- | --- | --- |
| **02G.1 Workspace foundation and persistence** | New Tag-only layout state/store; `ContentViews.swift`; `KeywordPanelView.swift`; possibly `FrameWorkDesignSystem.swift`. Depends on approved responsive algorithm. | Preserve shared shell and other workspaces; test preference persistence, reset scope, customized widths, pane feasibility, restore after temporary collapse. | Human-resize/collapse/expand and relaunch at 600/701/809/859/861/1280 pt plus customized extremes. Risk: starving center or changing global shell. Roll back Tag-only container/store. Decide effective-width measurement, insets, collapse priority, drawer placement, storage keys and reset defaults. |
| **02G.2 Keyword presentation, search, density and toolbar** | `KeywordPanelView.swift`, `KeywordViews.swift`, possibly `KeywordGrouping.swift`, new Tag toolbar components. Depends on 02G.1 geometry. | Preserve exact string identity, grouping, whole-tile activation, All/Partial/None semantics, search, recent sync, work queue and New Keyword. Test long/duplicate presentation, S/M/L, keyboard, 600 pt toolbar overflow. | Verify visible labels and tooltips in Light/Dark; full keyboard and VoiceOver traversal. Risk: accidental semantics changes from duplicate Recent/category presentations. Roll back presentation components. Decide shortcuts, overflow grouping and localized labels. |
| **02G.3 Selection inspector, local preview and persistent scope** | `KeywordPanelView.swift`, `TaggerModel.swift` read-only state exposure, `ThumbnailLoader.swift`, new inspector components. Depends on stable layout and selection validity design. | Preserve refreshed selection, current-tag removal/umbrella semantics, operation scope, no preview-to-tag selection coupling. Test selection refresh races, New Keyword open/change, thumbnail focus versus target IDs. | Manually switch Photos selection during refresh, sheet, preview and before Undo. Risk: stale or unintended target. Roll back inspector/preview UI. Decide snapshot validity/revision API and sheet behavior on selection change. |
| **02G.4 Operation feedback, Undo synchronization and safe error recovery** | `TaggerModel.swift`, `PhotosAutomation.swift`, `KeywordPanelView.swift`, Review Undo messaging and tests. Requires P02-I01 architectural approval before coding. | Preserve serialized writes, busy safeguards, exact-ID Undo, 20 limit, Review shared history; add verified per-asset outcomes and reconciliation without silent retry. Test success, known unchanged, partial, timeout, read failure, Undo failure, selection switch. | Native test harness must simulate partial write and timeout without Photos. Risk: lying about write results or losing Undo. Roll back new outcome/feedback UI while retaining verified model contract. Decision: approved outcome enum, targeted reread, uncertainty policy, retry authorization. |
| **02G.5 Integration and regression verification** | All above plus Tag tests and relevant `Photo_TaggerUITests`. Dependencies 02G.1–.4. | Run focused unit and UI coverage only when authorized; preserve Phase 01 shared shell, Filters, Intelligence, Review, album creation, and read-only database access. | Native 600 pt, responsive transition, accessibility, menu, Light/Dark, persistence, and error scenarios. Risks: cross-workspace regression and host-specific Photos permissions. Rollback by checkpoint/revert of Phase 02 source only after review. Decide release acceptance evidence and whether suspended automation can resume. |

**Recommended subdivision:** split 02G.4 into 02G.4a typed write outcomes + targeted reconciliation, then 02G.4b feedback UI + shared Undo availability. The model gate must be approved and independently testable before presenting outcome-specific UI.

## 6. Required architectural decisions and blockers

1. Approve or revise the per-asset write result and targeted post-write reconciliation model (P02-I01). This is the primary implementation blocker.
2. Approve selection validity/revision semantics, partial parse handling, and New Keyword behavior when the live Photos selection changes (P02-I03).
3. Approve Undo failure/uncertainty behavior while retaining one authoritative 20-step history (P02-I04).
4. Confirm native layout priority and effective-width formula using actual insets, customizable rail/inspector dimensions, and drawer restoration (P02-I02).
5. Approve Tag shortcut assignments and native accessibility acceptance evidence (P02-I05).

No source implementation was authorized by this preflight. Await architectural review before proceeding.

## 7. Verification and final state

- Verified by source inspection through Xcode project tools and by inspecting the supplied archive manifest.
- No tests, builds, UI automation, installation, Photos writes, settings changes, stage, or commit were performed.
- New docs and references are the only changes made by this preflight. Existing dirty/untracked work was preserved.
- Final Git status should be read from the final report/working tree; user-originated pre-existing files remain distinct from files added here.
