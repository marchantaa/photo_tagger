# Phase 02G.2 — Keyword Presentation and Toolbar Engineering Preflight

**Date:** 2026-12-28  
**Disposition:** **PHASE 02G.2 — READY FOR IMPLEMENTATION AUTHORIZATION**  
**Implementation status:** Not authorized by this preflight; no source or test files were changed.  
**Repository checkpoint:** `main`, accepted HEAD `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`, version/build `4 / 1`. Initial index empty; tracked working tree clean. Pre-existing untracked artifacts were preserved.  
**Controlling design:** `Design/Phase02/Refined/PHASE_02_TAG_WORKSPACE_VISUAL_DESIGN_SPEC_REFINED.md` and its refined prototype/mockups; these supersede conflicting earlier proposals.

## 1. Existing implementation assessment

### Keyword tiles and state

- `KeywordPanelView.sections` builds the Recent section and category sections from the same underlying keyword strings. Recent is filtered by the currently visible set; category selection filters the grouped view. Each rendered copy uses the same `KeywordButton` and calls `model.toggle(kw)`.
- `TaggerModel.setItems` computes `selCounts: [String: Int]` once per accepted selection snapshot. `state(of:)` is O(1): no tile scans every selected item. It returns `.all`, `.some`, or `.none`; an empty selection also returns `.none`. The view separately disables buttons when `items.isEmpty`.
- `toggle` serializes through the existing busy flag, refreshes the current Photos selection before targeting it, and determines removal only when every selected item contains the exact supplied keyword string (or when force removal is requested). Thus All removes from all; Partial adds to only missing assets; None adds to all. Writes are issued once per activation from the button closure. No presentation refactor should add a second activation path or a second write.
- The grid uses `ForEach(section.keywords, id: \.self)`; Recent, Category, selection counts, and persisted Recent/extra values are string-keyed. There are no canonical keyword IDs. Retain existing grouping/umbrella behavior in `KeywordGrouping.swift` and `TaggerModel.umbrellaOf`.

### Density, label and count presentation

- `KeywordPanelView` reads/writes `@AppStorage("buttonSize")`; `TagWorkspacePreferences.densityKey` is also `buttonSize`. The 02G.1 reset therefore already controls this preference.
- Current values in `KeywordViews.swift`: S/M/L use 12/14/17 pt text, 160/190/240 pt adaptive minimum widths and 34/42/52 pt minimum heights. Tiles show a two-line keyword label and an optional library-wide photo count. They do not show selection fractions or distinct state marks.
- Current all state is an accent fill; partial state receives an accent outline; none is gray. There is no explicit non-color-redundant All/Partial/None indicator, no refined soft dashed partial border, and no explicit hover or focus treatment in `KeywordButton`. Plain native Button semantics provide keyboard activation, but the approved visible focus and spoken state/value are not expressed by this component.
- `displayLabel` may abbreviate category-prefixed names. `.help(kw)` retains the full keyword as a tooltip. Current text is capped at two lines for every density and count text is not explicitly distinguished from a selection fraction.

### Toolbar and responsive foundation

- Controls live in `KeywordPanelView.topBar` inside a `FlowLayout`: Refresh, Undo, search, New Keyword text field/Add, segmented S/M/L picker and a settings menu containing Keep on Top, Choose Library, Reload Keywords, and path. The selection heading and thumbnail strip are above them; current selection chips are below.
- Pane access buttons are in `TagWorkspaceView.drawerAccessBar`, shown when panes are not inline. They must stay accessible and contained at compact widths. The accepted 02G.1 outer geometry, drawer isolation, thumbnail accounting and count badge must remain intact.
- The current wrapping layout does not explicitly implement the refined one-row 40 pt toolbar at widths >=701 pt or two-row 70–75 pt toolbar at 600–700 pt. A control-order/compact-label refinement is needed inside the existing Tag center; do not modify shared shell or pane feasibility to achieve it.
- The persistent Scope strip and bottom feedback bar are refined-design requirements allocated to 02G.3 and 02G.4b respectively. Do not move the current selection preview into the inspector as part of this checkpoint. The inspector's existing summary and removal controls are accepted 02G.1 foundation behavior.

### Accessibility and fixtures

- Search, New Keyword and settings have accessible names; Undo is disabled without history; Refresh and Add retain standard Button roles. Density's Picker retains a title with its visible label hidden. Keyword tiles currently do not set a state-specific accessibility label/value/hint.
- Debug-only Native QA provides isolated synthetic selection, library fixtures, write recorder and layout probe. Fixtures cover no selection, one applied, six all-applied, six partial, six unapplied, unavailable thumbnails, mixed thumbnails, and 139 keywords, including long labels. Tests confirm fixture inventory and recorder isolation. The accepted QA explicitly excludes direct AX activation and automated UI tests.

## 2. Approved design requirements

- All, Partial, None and Disabled/no-valid-selection are distinguishable with text/icon/shape as well as color. Partial uses the refined softer dashed outline and a clear minus/partial mark. No selection disables all tile operations. Unavailable thumbnails alone do not disable tagging.
- Entire tile is one activation target; decorative state marks are not separate controls. All removes from all selected assets; Partial adds only to missing assets; None adds to all. Preserve forced removal on existing selection chips and all current umbrella semantics.
- Recent and Category presentations for one exact keyword string use identical state, presentation and behavior. Do not add canonical IDs, normalization, or alternate state sources.
- Long labels wrap/clamp using the approved S/M/L density targets. Library-wide counts remain labeled/presented as library counts; selection fractions (e.g. 3/6) are separate and must never be confused with library totals.
- S/M/L density stays persisted via the existing key and is presented consistently in Light/Dark. Hover and keyboard focus are visible; accessibility communicates keyword name, state, relevant fraction and action in the whole tile.
- Adapt the Tag Action Toolbar within the accepted center width: search, density, New Keyword, Undo, Refresh, library controls and access to collapsed panes remain usable. Preserve compact header containment and the already accepted thumbnail/title layout.
- Preserve the current single-photo/selection preview placement. Final persistent Scope preview/content decisions remain 02G.3.

## 3. Gap analysis and decisions

| Area | Current | 02G.2 gap / direction |
|---|---|---|
| State work | O(1) lookup through precomputed selection counts | Keep it O(1). If useful for consistent duplicated rendering, derive one exact-string state map per render/snapshot; do not rescan assets per tile or retain stale cache across selection changes. No new IDs. |
| State affordance | All fill, Partial outline, None neutral; no explicit marks/fractions | Add semantic state mark and partial count (selected/total); preserve non-color redundancy and refined border treatment. Keep library count distinct. |
| Disabled | View disables tile when selection is empty; model returns None | Preserve disabled native button and show disabled/no-selection affordance. Do not treat “thumbnail unavailable” as disabled. Do not invent a new Photos selection-validity architecture. |
| Shared Recent/Category state | Same model lookup/action by exact String | Retain single tile implementation. Validate equivalent rendering/action for both sections; category grouping and display-label behavior stay as-is unless a concrete approved mockup mismatch requires small presentation-only change. |
| Whole-tile activation | One `Button`; one closure launches one `Task` calling `toggle` once | Keep decoration noninteractive and preserve one Button/one callback. Model busy guard remains the serialization boundary. Do not trigger a second action from overlays, gestures, accessibility actions or state-mark taps. |
| Density | Persisted, but dimensions/typography differ from refined measurements | Align S/M/L tile dimensions, line clamps and type with approved targets, retaining existing key/default and adaptive grid behavior where feasible. |
| Toolbar | FlowLayout can wrap naturally | Define stable control grouping/order and compact labels/tooltips in the Tag view. Keep all actions reachable at 600 pt and preserve existing outer geometry. Do not move pane controls out of their safe access region. |
| Accessibility | Generic native Button behavior; no explicit tile state value/action | Add state-aware label/value/hint and visible keyboard focus/hover. Native visual/AX review remains necessary; direct AX activation stays unperformed per deferral. |
| Collection cost | `state(of:)` O(1); section derivation has repeated filtering/membership work | Avoid redundant per-tile scans. If profiling/inspection shows worthwhile, precompute a Set for section membership and one state map per published selection/library render. Keep this local and invalidated by normal model publication; 139 fixture plus larger synthetic lists validate no semantic divergence. |

**Semantic note:** The contract is exact keyword-string identity throughout the app's current String-keyed model. Do not create normalized or canonical IDs. Tests should protect distinct ordinary strings and shared Recent/Category copies. Any stronger byte-level distinction for canonically equivalent Unicode spellings is not specified by the approved product decision and must not be introduced silently.

## 4. Proposed source files

- `PhotoTaggerApp/KeywordViews.swift`: tile state mark, fraction vs library count styling, density sizing, label wrapping, hover/focus and accessibility presentation.
- `PhotoTaggerApp/KeywordPanelView.swift`: one precomputed state lookup for visible keywords if needed; stable toolbar grouping/labels; pass explicit state and selection total to the tile. Preserve single closure and toolbar actions.
- `PhotoTaggerApp/TagWorkspaceView.swift`: only if necessary to keep pane access controls reachable/aligned with the adaptive toolbar at existing responsive boundaries. Avoid changes to layout resolver, pane persistence, dividers and drawers absent a demonstrated dependency.
- `PhotoTaggerApp/TagWorkspaceLayout.swift`: only if density presentation mapping needs a small pure helper. Retain current preference key and defaults.
- Tests: likely new `PhotoTaggerTests/KeywordPresentationTests.swift`; extend `NativeQATests.swift` only for isolated fixture/state/action assertions. No automated UI tests.

Do not change `TaggerModel.swift` unless an observed correctness issue requires a presentation-facing O(1) state accessor. Existing model semantics already meet the add/remove contract. No need to modify PhotosAutomation, thumbnail accounting, shared shell, Review, Intelligence, or acceptance-deferred architecture.

## 5. Proposed implementation sequence

1. Capture existing contracts in focused unit tests: all/partial/none state, disabled empty selection, exact-string lookup, Recent/Category consistency, library count versus selected fraction, and one activation dispatch.
2. Add a pure presentation mapping for state and density if this reduces SwiftUI branching. Keep `KeywordState` and `TaggerModel.toggle` semantics unchanged.
3. Update the single `KeywordButton` component with whole-tile state affordances, long-label handling, library count/fraction hierarchy, and keyboard/hover treatment.
4. Supply one consistent state/count snapshot to Recent and Category tile copies. Optimize section membership only if it remains a small local change and is covered by the 139/larger-list test.
5. Refine only the Tag Action Toolbar arrangement: preserve the existing controls, standard operation paths, shortcut ownership (no new shortcut in this authorization), and pane access. Maintain one-row/compact and minimum-width wrapping without changing accepted responsive thresholds.
6. Review Light/Dark screenshots and full keyboard traversal; address visual issues in this scope, then rerun focused unit tests and relevant isolated Native QA. Recheck affected 02G.1 safety invariants only where the touched view overlaps them.

## 6. State and interaction preservation plan

- Keep `selCounts` as the authoritative cached aggregate updated with `setItems`; a view-level state dictionary is derived from the same `items.count` and `selCounts`, never independently mutable.
- Render library count from `libraryCount(kw)` and selection fraction from `selCounts[kw]` / selected count using separate labels or hierarchy.
- Leave `toggle` as the sole tile write entry point. A tile action calls it exactly once. Preserve immediate pre-write refresh, busy serialization, exact-string membership, partial-add behavior, force-remove path and current Undo handling.
- Keep empty selection disabled in the View. Do not equate UI disabled state with a new model state or with thumbnail availability.
- Keep selection refresh ownership, current selection chips, drawers and accepted 02G.1 layout preferences unchanged. Do not implement persistent scope/status, per-asset outcomes, reconciliation, shared Undo feedback or preview relocation.

## 7. Focused unit-test plan

- Pure state presentation: All, Partial, None and Disabled maps to expected semantic mark, spoken value, color-independent border/shape and action label.
- Fractions: partial count reports (k/n), All reports all/optional no fraction per approved board, None has no stale fraction; library count remains independently sourced and worded.
- Exact keyword strings and repeated copies: Recent and Category entries with the same string resolve to equal state/count/presentation; different strings do not alias through a new normalization layer.
- Activation semantics: state-to-target intent map is All → remove; Partial/None → add. An isolated recorder test confirms one accepted/rejected record for one tile action; no direct accessibility activation and no real Photos write.
- Density mapping: S/M/L target line clamp, minimum height/width and typography values; persistence continues across view recreation/reset through `buttonSize`.
- Long labels/counts: normal, long, multiword and large library counts remain legible at S/M/L, and selected fractions remain visually distinct.
- Collection fixture: 139 keywords and a larger synthetic collection resolve consistent states with one snapshot map and no per-item selection scan. Selection change invalidates/replaces the snapshot immediately after `setItems`.
- Do not run automated UI tests. Existing Tag workspace geometry, pane restore, divider, thumbnails and recorder suites are not repeated wholesale.

## 8. Native visual and safety acceptance matrix

| Area | Focused native coverage after implementation | Acceptance |
|---|---|---|
| State and appearance | All / Partial / None / no selection in Light and Dark, with both ordinary and long keywords | State is clear without color; partial dash/mark and fraction are legible; disabled tile cannot activate. |
| Counts | Library count present; partial selection fraction present; count values large | User can identify library-wide total vs selection fraction; no clipping. |
| Density | S/M/L at 1280 pt; S/M/L at compact 809/701 pt and 600 pt | Tiles match refined relative density, labels/clamps work, toolbar remains contained. |
| Recent/Category | Same keyword visible through Recent and grouped Category; change selection then re-check | Both copies update together and invoke identical semantics. |
| Interaction | Pointer activation once for All, Partial, None; hover; Tab/Shift-Tab/Space keyboard | One intended operation per activation; state mark is not a separate target; visible focus stays in Tag workspace. Use synthetic QA recorder only. |
| Toolbar | 1280, 809, 701, 600 pt; search, New Keyword, Undo enabled/disabled, Refresh, library menu, pane access | Every control reachable; no overflow, thumbnail overlap or lost drawer entry; no new shared-shell regressions. |
| Responsive safety | Accepted 600/701/809/default and 860 boundary; one representative customized pane width | Center remains >=360 pt and prior compact header containment remains; run only affected pane/drawer checks. |
| QA isolation | Existing NQA valid/negative launch routes and recorder positive control | Only debug Native QA route reaches fixtures/recorder; negative control remains inert; no real Photos operations. |
| Keyboard/AX | Full Tab and Shift-Tab traversal, Space activation, spoken tile state/value, drawer containment when toolbar changes | No focus loss or bleed. Direct AX activation remains explicitly NOT PERFORMED; automated UI tests remain suspended. |
| Regression | One non-Tag workspace smoke visual in Light/Dark; thumbnail strip and +2 badge in a touched compact header | No visible effect outside Tag; accepted badge/accounting and drawer isolation remain intact. |

This is a targeted 02G.2 matrix, not a repeat of the complete 02G.1 verification matrix. Multi-digit overflow remains deferred to 02G.3.

## 9. Risks and dependencies

- **Visual review is a gate:** the refined tile state language and spacing cannot be accepted from unit tests alone. Native Light/Dark review is required before closing this checkpoint.
- **Toolbar crowding:** new state detail increases tile height/content while the action header already shares compact width with selection heading/thumbnails. Keep tile work inside the scrollable Keyword Workspace; keep toolbar compact and avoid altering 02G.1 geometry without evidence.
- **Meaning of “exact”:** retain String-based identity and do not add canonical IDs/normalization. Product decision does not separately resolve Unicode normalization distinctions.
- **Accessibility semantics:** native Button may supply activation, but state-specific Value/Hint and focus appearance need deliberate review. Direct AX activation is deferred/unverified.
- **Model scope:** existing batch Bool write ambiguity is outside this checkpoint; do not solve or obscure it. 02G.4a owns typed outcomes/reconciliation.
- **State invalidation:** any derived lookup must follow published selection/library updates and must not introduce a separately mutated cache that can go stale.
- **Suspended UI automation:** validation depends on focused unit tests and isolated Native QA; automated UI tests stay suspended.

## 10. Decisions requiring ChatGPT or Andy

No product behavior decision is required to begin the bounded presentation work. Keep current keyboard shortcut set (no proposed ⌘F/⌘N/⌘R additions) unless separately authorized. Keep exact String identity, current grouping, toolbar action set, existing count source and all write semantics.

ChatGPT must explicitly authorize source implementation after reviewing this preflight. Andy's native visual acceptance is needed for polished tile states, toolbar containment and Light/Dark appearance. If implementation reveals that the toolbar cannot meet the approved 600 pt layout while preserving the 02G.1 center/header containment, stop and return a concrete conflict for decision rather than moving preview or Scope work into 02G.2.

## 11. Implementation boundary

**In scope:** keyword tile states and presentation; counts/fractions; S/M/L visual density; long labels; hover/focus/accessibility presentation; Recent/Category consistency; bounded adaptive Tag toolbar refinement.

**Out of scope:** 02G.3 persistent selection Scope, inspector/preview redesign or relocation; 02G.4a typed write outcomes/reconciliation; 02G.4b feedback/shared Undo; 02G.5 integration architecture; Intelligence/Review redesign; unrelated shared-shell redesign; new shortcuts; canonical keyword IDs; direct AX activation; automated UI tests.

Preserved deferrals: multi-digit overflow to 02G.3; NQA-09 low-priority investigation; V-003 mandatory 02G.5 investigation; direct AX activation not performed; automated UI tests suspended.

## Human Receipt

- Status: `NEEDS_CODING` — preflight report is ready for ChatGPT implementation authorization. Source implementation has not begun and is not authorized by this report.
- No source/test change, build, install, UI test, Photos operation, preference mutation, version change, stage, commit, push, deletion or artifact movement was performed.
