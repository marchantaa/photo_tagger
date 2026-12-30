# Current checkpoint — Phase 02G.5 accepted (2026-12-29)

Phase 02G.5 release readiness was approved with documented deferrals. Source and tests were committed as `ef08b8d` on main and published to `origin/main`. This is checkpoint approval, not final application release or distribution.

- Debug test build and Release build passed. Focused 49/49 and applicable regression 204/204 passed; the documented saved-filter location test and automated UI tests were excluded.
- Isolated recovery confirmation and read-only reconciliation passed. Release legacy UI-test routing is blocked by source and detection tests.
- Visual sign-off covered Light/Dark and Increased Contrast. The system setting was restored. VoiceOver remains deferred.
- One live photo's temporary keyword add and app Undo passed with independent restoration readback. The temporary keyword remains in Photos vocabulary with zero associated photos.
- Remaining deferrals include narrow drawer pointer/focus checks, exhaustive custom widths, multi-digit overflow, direct AX activation, window restoration, cross-process journal locking and live large-selection/concurrent-change behavior.

Phase 03 Filters engineering preflight is recorded in `QA/Phase03/PHASE_03_FILTERS_ENGINEERING_PREFLIGHT.md`. Design and album-action policy require approval before implementation. Earlier relay entries below are historical.

## Human Receipt

- Status: `READY_TO_COMMIT` — documentation reconciliation and Phase 03 preflight are ready for review. No staging, commit or push was performed for these documents.

# Latest relay — Phase 02G.2R2 HV2 Reconciliation and Clean Artifact (2026-12-29)

- Git remote: `origin` → `https://github.com/marchantaa/photo_tagger.git` (fetch and push); this is Andy's repository. No commit or publish performed.
- Status: `BLOCKED_HUMAN` — **NATIVE QA STILL WITHHELD pending ChatGPT adjudication.** No acceptance declared; 02G.3+ unauthorized. Addendum: `QA/Phase02/Phase02G2R2HostVerification/Independent_ClaudeHV2_20261229/HV2_RECONCILIATION_AND_ARTIFACT_REPORT.md` (original HV2 report preserved).
- V-HV2-01: hosted unit-test run was NOT isolated (no launch arguments; `TEST_HOST` = the app). Unified log shows a read-only Photos.sqlite query (`Z_1KEYWORDS`) by the test host; no osascript/write evidence; writes prevented by construction only. Same scheme/project config as every prior hosted run. Do not rerun hosted tests without an isolation mitigation.
- V-HV2-02 / clean Debug artifact: `/Users/andymarchant/Library/Developer/Xcode/DerivedData-PT-02G2R2-HV2R-CLEAN-002506/Build/Products/Debug/Photo Tagger.app` (built 00:25 MST; v4/1; launcher SHA-256 `6fbc433f…b27f`, debug dylib `f8bc9eca…1a29e`, Info.plist `e3bc4294…df21`; no test plugin). Full hashes and launch command in the addendum. Not launched or installed.
- xcresult reconciles exactly: 165 functions / 22 suites / 274 expanded cases passed, 0 failed/skipped/not-run; 12 UI identifiers excluded. Release executable Native QA functionality absent (naming residue only); V-003 deferred to 02G.5.
- H-1: pre-existing live-selection write target (baseline `toggle`/`addNewKeyword` identical), exposure widened by the modal; a pending submission can silently retarget. Fix overlaps AD-02-03/AD-02-01 (02G.4a); options in addendum. O-1: R2 moved drawer state to `ContentView`, so a drawer survives navigation (baseline cleared it). H-2/H-4 accepted; H-3 side-effect free.
- Process: PID 14124 (older isolated instance from `PhotoTagger-02G2-ClaudeHV-20261228`, started 2026-12-28 22:57:48) still running, shares bundle id, defaults suite and recorder file with the clean artifact; quit requires separate authorization. Gemini identification instructions are in the addendum.

## Human Receipt

- Status: `BLOCKED_HUMAN` — adjudicate V-HV2-01, H-1 and O-1; authorize quitting PID 14124 before native QA. No source/test change, app launch or install, unit/UI test run, real Photos operation, preference mutation, staging, commit or push occurred. Git index empty.

---

# Latest relay — Phase 02G.2R2 workspace-level modal safety (2026-12-29)

- Status: `BLOCKED_HUMAN` — **PHASE 02G.2R2 — READY FOR INDEPENDENT HOST VERIFICATION**. F-R1-1 has a static architectural correction: `ContentView` owns a single presentation state and the Tag workspace blocks/hides every background pane, toolbar control, divider and drawer access while New Keyword is open. Shared navigation clicks/commands are consumed as dismiss-only transitions. Drawer and modal are mutually exclusive; Add and Return share eligibility.
- Host Debug and Release build pass. Full unit-only test target: 165 functions / 22 suites / 274 expanded cases pass, 0 failures/skips; 12 suspended UI identifiers excluded. Release Native QA exclusion passes. Exact commands, warnings, artifact hashes and required matrix are in `QA/Phase02/Phase02G2R2/PHASE_02G2R2_IMPLEMENTATION_REPORT.md`.
- NQA-02G2-06 is closed as a static fixture limitation per the accepted determination. No app was launched, no Photos operation or normal preference mutation occurred, and no UI test was run. Architectural acceptance is not claimed; 02G.3+ remains unauthorized.

## Human Receipt

- Status: `BLOCKED_HUMAN` — independent native interaction, focus, accessibility and visual review remains required. No staging, commit or push.

---

# Latest relay — Phase 02G.2R1 targeted corrections (2026-12-28)

- Status: `BLOCKED_HUMAN` — **PHASE 02G.2R1 — READY FOR INDEPENDENT HOST VERIFICATION**. Corrections cover popover click-through, focus/submission/tier transitions, Light appearance foregrounds, compact plus sizing, and singular/plural accessibility count grammar. The top-shell count remains intentionally tied to the latest library snapshot; the static synthetic fixture does not optimistically add to that snapshot.
- Host gates: Debug and Release build pass; 163 unit functions / 22 suites / 272 expanded cases pass; Release Native QA feature exclusion passes. No UI tests were run.
- Report, exact artifact identity, logs, root cause, limitations, preserved behavior and targeted matrix: `QA/Phase02/Phase02G2R1/PHASE_02G2R1_IMPLEMENTATION_REPORT.md`.

## Human Receipt

- Status: `BLOCKED_HUMAN` — independent host verification and focused native event-routing, focus, Light/Dark, sizing, accessibility and drawer regression are required. No architectural acceptance is declared; no commit or push.

---

# Latest relay — Phase 02G.2 Independent Host Verification (2026-12-28)

- Status: `NEEDS_QA` — **PHASE 02G.2 — READY FOR INDEPENDENT NATIVE QA**. Claude independent Debug/Release builds pass (exit 0, 0 errors); full unit suite passes by xcresult: 158 functions / 22 suites / 267 expanded cases, 0 failed/skipped/not-run; 12 UI identifiers excluded. Release excludes all Debug-only Native QA features. Architectural acceptance NOT declared.
- Finding F-1 (not corrected): adaptive toolbar tier keys off center-column width, not window width; default panes make a 1280 pt window use the compact popover tier. Needs ChatGPT/Andy interpretation and native tier mapping.
- Authoritative Debug app: `/Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G2-ClaudeHV-20261228/Debug/Build/Products/Debug/Photo Tagger.app` (launcher SHA-256 `6a658097…b452`, dylib `91115975…dfee9`, Info.plist `e3bc4294…df21`). Full identity, launch command, matrix additions: `QA/Phase02/Phase02G2HostVerification/Independent_ClaudeHV_20261228/PHASE_02G2_INDEPENDENT_HOST_VERIFICATION_REPORT.md`.

## Human Receipt

- Status: `NEEDS_QA` — assign isolated native QA to the artifact above; decide F-1. No source change, launch, Photos operation, UI test, stage, commit or push. 02G.3+ unauthorized.

---

# Latest relay — Phase 02G.2 implementation and host verification (2026-12-28)

- Status: `BLOCKED_HUMAN` — **PHASE 02G.2 — READY FOR INDEPENDENT HOST VERIFICATION**. Implementation and host build/unit gates pass; independent isolated native visual/accessibility QA remains required. Architectural acceptance is not claimed.
- Repository: `main`, baseline HEAD `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`, version/build `4 / 1`; index was empty at start. Existing untracked artifacts and previous handoffs are preserved.
- Report: `QA/Phase02/PHASE_02G2_IMPLEMENTATION_REPORT_20261228.md`. Final host gates: Debug/Release pass, 158 unit functions / 22 suites / 267 expanded cases pass, 0 failures/skips/not-run; 12 UI identifiers excluded. Release Native QA exclusion pass.
- Exact isolated Debug app path, hashes, launch command (not run), focused Native QA matrix, source inventory, and logs are in the report and `QA/Phase02/Phase02G2HostVerification/`. No 02G.3+ implementation authorized.

## Human Receipt

- Status: `BLOCKED_HUMAN` — assign independent isolated Native QA and review the compact New Keyword popover. No app was installed/launched; no real Photos operations or automated UI tests occurred. No commit or push.

---

# Latest relay — Phase 02G.2 engineering preflight (2026-12-28)

- Status: `NEEDS_CODING` — **PHASE 02G.2 — READY FOR IMPLEMENTATION AUTHORIZATION**. The bounded preflight is complete; ChatGPT has not yet authorized source implementation.
- Repository checkpoint: `main`, accepted HEAD `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`, version/build `4 / 1`; initial index empty and tracked tree clean. Existing untracked artifacts were preserved.
- Report: `QA/Phase02/PHASE_02G2_KEYWORD_PRESENTATION_PREFLIGHT_20261228.md`. It records existing tile/state/toolbar behavior, refined-design gaps, proposed files and sequence, preservation contracts, focused tests, native acceptance matrix, risks, scope boundaries and deferrals.
- No source or test modifications, build, install, automated UI tests, Photos operation, preference mutation, version change, stage, commit, push, deletion or artifact movement. Previous handoff entries remain unchanged below.

## Human Receipt

- Status: `NEEDS_CODING` — review the Phase 02G.2 preflight and explicitly authorize implementation before source work begins. Andy visual acceptance remains required for the final native tile/toolbar presentation.

---

# Latest relay — Phase 02G.1 accepted checkpoint (2026-12-28)

- Status: `READY_TO_COMMIT` — **PHASE 02G.1 — ACCEPTED — PASS WITH DEFERRALS**, architectural acceptance attributed to ChatGPT.
- R5 host gates, responsive matrix, customized boundaries/pane persistence, single-digit `+2` native stability, and final targeted drawer safety are accepted within documented scope. NQA-10/NQA-02B and D4 are closed within verified coverage.
- Deferrals: multi-digit overflow to 02G.3; NQA-09 overall window-frame restoration (low priority); V-003 Release UI-test routing investigation in 02G.5; direct AX activation was NOT PERFORMED and remains unverified; automated UI tests remain suspended. The prior overflow clipping root cause is uncertain; no more correction is required unless regression recurs.
- No release approval and no 02G.2/02G.3 implementation authorization. Current HEAD remains `b56336789caded50052bfc8aa3578505d4df8efd`; proposed commit message: `Complete Phase 02G.1 responsive Tag workspace foundation`.
- Full acceptance record: `QA/Phase02/PHASE_02G1_ARCHITECTURAL_ACCEPTANCE.md`.

## Human Receipt

- Status: `READY_TO_COMMIT` — review the staged inventory and preflight. Do not commit without approval.

---

# Latest relay — Phase 02G.1R5 Thumbnail Presentation Stability (2026-12-28)

## Latest relay — Phase 02G.1R5 Final Targeted Safety Verification (2026-12-28)

- Status: `BLOCKED_HUMAN` — disposition **PHASE 02G.1R5 — FINAL SAFETY QA PASS** (returned to ChatGPT for Phase 02G.1 architectural acceptance review; 02G.2 and 02G.3 remain unauthorized).
- Verified on R5 Debug build (`02G1R5HV-20261229T034355Z`): Task A identity/isolation PASS; Task B 4/4 pointer safety PASS (Cat/Sel × Light/Dark, 0 bytes/0 lines recorder delta); Task C keyboard safety PASS (zero focus bleed, zero writes; physical `Escape` HUMAN-REPORTED PASS); Task D read-only AX isolation PASS (direct AX activation NOT PERFORMED due to toolset limitation); Task E synthetic positive control PASS (`QA/Phase02/Phase02G1R5FinalSafetyQA/d4_positive_control_r5.jsonl`, 2 lines / 581 bytes).
- Full report & evidence: `QA/Phase02/Phase02G1R5FinalSafetyQA/FINAL_SAFETY_QA_REPORT.md`. HEAD unchanged, empty Git index, `default.profraw` intact.

## Latest relay — Phase 02G.1 final acceptance reconciliation (2026-12-28)

- Status: `BLOCKED_HUMAN` — disposition **PHASE 02G.1 — TARGETED VERIFICATION REQUIRED**. Do not declare architectural acceptance on behalf of ChatGPT or Andy.
- R5 host gates pass: Debug/Release, 152 unit functions / 21 suites / 261 expanded cases, 12 UI identifiers excluded, Release QA exclusion pass, V-004 resolved.
- NQA-10 / NQA-02B are closed for verified single-digit `+2` native coverage. Multi-digit overflow is a fixture limitation, deferred to 02G.3; native rendering is not passed. No 02G.2/02G.3 implementation is authorized.
- R3/R4 drawer safety evidence remains accepted within scope. R5's recorder 0 bytes/0 lines does not establish a targeted drawer regression or positive control. Complete the focused isolated R5 assignment in `QA/Phase02/PHASE_02G1_FINAL_ACCEPTANCE_RECONCILIATION.md` (pointer, keyboard, read-only AX hierarchy, synthetic positive control; no real Photos).
- NQA-08 physical Escape is human-reported PASS; virtual-display delivery limitation suspected. NQA-09 overall-window restoration discrepancy is an approved low-severity deferral; pane persistence accepted. Direct AX activation remains unsupported/unverified. V-003 investigation is mandatory during 02G.5 before final Phase 02 acceptance. Prior overflow's native root cause remains uncertain.
- Git index is empty. Existing work and `default.profraw` are preserved. No source/test changes, builds, tests, install, app interaction, Photos operations, preference mutations, version change, stage, commit, push, deletion, or movement occurred.
- Full acceptance matrix, exact paths, checkpoint inventory, exclusions, and proposed commit message are in `QA/Phase02/PHASE_02G1_FINAL_ACCEPTANCE_RECONCILIATION.md`.

### Human Receipt

- Status: `BLOCKED_HUMAN` — complete the focused R5 native safety verification, then return control for final architectural acceptance. Do not start 02G.2/02G.3.

- Status: `BLOCKED_HUMAN` — disposition is **PHASE 02G.1R5 — HOST VERIFICATION REQUIRED**. Phase 02G.1 remains on HOLD; no architectural acceptance and no 02G.2/02G.3 authorization.
- Scope: targeted thumbnail presentation only. `KeywordPanelView` now fixes horizontal sizing on the thumbnail-plus-badge cluster and prioritizes the actual `+N` count. Thumbnail scrolling, ratios, placeholders, accounting, compact toolbar controls, and responsive pane algorithm remain unchanged.
- Investigation: R4 showed `+2`; R4-H showed `+` from the same verified binary after reset/relaunch. No native reproduction/frame trace was available. Flexible parent-HStack allocation is a plausible source path only; actual root cause remains uncertain.
- Debug build passed. Inventory reconciled: 164 identifiers (152 unit, 12 UI); 152 unit identifiers / 159 expanded cases passed, zero failures/skips/not-run. UI tests excluded. Host Release build/static Release QA exclusion and native regression sequence remain outstanding.
- Full R5 implementation report, exact Debug app hashes, and host/native instructions: `QA/Phase02/Phase02G1R5/PHASE_02G1R5_IMPLEMENTATION_REPORT.md`.

### Human Receipt

- Status: `BLOCKED_HUMAN` — complete host Release and final Debug verification, then native regression using the exact Debug app identity in the report. Return control to ChatGPT; do not claim architectural acceptance or begin Phase 02G.2/02G.3.
- No UI tests, app launch, install, Photos operations, preference changes, version changes, staging, commit, or push.

---

## Latest relay — Phase 02G.1R4 final presentation and drawer focus corrections (2026-12-28)

- Status: `BLOCKED_HUMAN` — implementation, host verification and regression are complete; independent native QA remains required. Phase 02G.1 remains on HOLD; no architectural acceptance or Phase 02G.2/02G.3 authorization.
- Repository: `main`, HEAD `b56336789caded50052bfc8aa3578505d4df8efd` (expected), version/build 4/1, index empty. Existing modifications, artifacts, prior reports and evidence were preserved, including `d4_positive_control_light.jsonl`.
- NQA-02B root cause established from report/crop: the overflow badge was inside the 180 pt horizontal ScrollView with four 40 pt tiles, so trailing text exceeded the viewport. Badge moved outside and now sizes for multi-digit values; thumbnail model/accounting, placeholders and aspect ratios stay intact.
- NQA-07 source cause: Filter/New Keyword fields were not connected to drawer focus state, allowing the AppKit first responder/ring to persist when the parent requested drawer focus. Shared focus binding now moves focus into the drawer; background controls are disabled, removed from pointer hit testing and hidden from AX; dismissal returns focus to the drawer access button where applicable. Native containment and compositing are not claimed as passed.
- Accessibility: duplicate density name removed, New Keyword labeled, gear image labeled for Tag workspace settings, and workspace Buttons retain native role with their labels and selected state.
- Fresh host Debug and Release builds passed. Unit inventory reconciled: 163 enabled identifiers = 151 unit + 12 UI. All 151 unit functions / 21 suites / 256 expanded cases passed with zero failures/skips/not-run. UI tests were not selected. Release binary QA exclusion audit had zero targeted symbols and strings.
- Verified Debug app and complete hashes, regression evidence, limitations and native checklist: `QA/Phase02/Phase02G1R4/PHASE_02G1R4_IMPLEMENTATION_REPORT.md`.
- No normal application interaction, install, Photos operation, normal preference mutation, UI test, version/build change, stage, commit or push.

### Human Receipt

- Status: `BLOCKED_HUMAN` — hand the exact verified Debug app to independent native QA and complete the report’s remaining checklist. Do not accept 02G.1 or start 02G.2/02G.3.

---

## Latest relay — Phase 02G.1R1-V verification recovery (2026-12-28)

- Status: `BLOCKED_HUMAN` — no trustworthy full-unit result and no sufficient isolated native Tag QA harness.
- Phase 02G.1R1 remains on HOLD. No Phase 02G.2 work is authorized.
- Repository rechecked: `main`, HEAD `b56336789caded50052bfc8aa3578505d4df8efd` (expected); index was clean at start. Existing dirty worktree and QA/design artifacts were preserved.
- Active scheme/test plan: `Photo Tagger` / `Photo Tagger`. Test inventory: 145 enabled identifiers, all `PhotoTaggerTests`, none disabled; expanded case count is unresolved. Focused corrective run remains 14/14 pass. No full-suite pass or failure is claimed.
- Controlled command used: unit target only, `-parallel-testing-enabled NO`, unique `/private/tmp` result bundle and complete log. Xcode stopped before test scheduling because sandbox access to configured DerivedData was denied (`Operation not permitted`). Log: `/private/tmp/PhotoTagger-02G1R1V-20261228T133443Z.log`; bundle: `/private/tmp/PhotoTagger-02G1R1V-20261228T133443Z.xcresult`.
- One Xcode integration `RunAllTests` action then did not return after four minutes. It launched an app host with `-uiTesting YES`; no XCTest process, test completion payload, or result path was available. The tool wait was stopped without terminating an app or unrelated process. UI tests were not selected/resumed.
- Existing isolated mode prevents real Photos and AppleScript access and uses temporary settings, but it cannot synthesize Tag selection states or report attempted keyword activations. A minimal QA-only fixture plus fail-closed write-attempt recorder is proposed for architectural approval; no source implementation was authorized or made.
- Existing Debug app path, identity/hash, test findings, proposed infrastructure, and complete native checklist are in `QA/Phase02/Phase02G1R1V/VERIFICATION_RECOVERY_REPORT.md`. No fresh build is certified; no app installation or real Photos operation occurred.

### Human Receipt

- Status: `BLOCKED_HUMAN` — host-authorized full unit verification and approval of isolated QA-only fixtures/write interception are needed before independent Claude native QA.
- No production source change, version/build change, real Photos write, album, library switch, Undo manipulation, screenshot share/deletion, UI test run, Git stage, commit, or push.

---

## Latest relay — Phase 02G.1R1 corrective implementation (2026-12-28)

### Checkpoint state

- Run ID: `20261228-PHASE02G1R1-CORRECTIVE`
- Owner: codex
- Status: `BLOCKED_HUMAN` — full unit-suite completion and independent native QA remain pending.
- Authorization: 02G.1R1 corrections only. No 02G.2 or later work.
- Initial state: `main` at expected HEAD `b56336789caded50052bfc8aa3578505d4df8efd`. Existing dirty and untracked work preserved.

### Corrected findings

- D4 elevated to BLOCKER: scrim consumes outside click, background hit testing and accessibility are disabled while drawer is open.
- D1 responsive wrapped header keeps search, New Keyword, Refresh, Undo, density and settings accessible.
- D8 independently tracked: constrained selection heading and bounded aspect-preserving thumbnail strip.
- D2 stable named drag coordinates and start-width plus signed displacement. D5 active drag clamps to real feasible width.
- D3 close/Escape/outside dismissal, focus management and scrollable drawers. D6 dedicated pane-access row. D9 divider labels/values, keyboard and accessibility adjustment, focus.
- D7 168 pt preview-height reset remains approved.

### Verification and safety

- App build PASS, 0 errors. Focused Tag workspace tests PASS, 14/14. Full unit suite was started but the Xcode tool did not return a completion payload; no full-suite pass claimed. UI automation remains suspended.
- Native interaction and visual QA remains pending, including all specified widths, Light/Dark, resize sequence, selected-photo zero/single/multiple/unavailable states, accessibility, and mock-only drawer event isolation.
- Incident recorded: drawer click-through removed a real Photos keyword; reportedly reapplied; Recent ordering changed; two Undo operations introduced. No more real Photos writes and no Undo-history manipulation. Screenshots remain private/local.
- No production install, real Photos writes, album changes, screenshot deletion, version/build change, stage, commit, push, or later checkpoint work.
- Full report: `QA/Phase02/Phase02G1R1/IMPLEMENTATION_REPORT.md`.

### Human Receipt

- Status: `BLOCKED_HUMAN` — complete the full unit suite and independent native isolated QA before accepting 02G.1R1.

---

## Latest relay — Phase 02G.1 workspace foundation (2026-12-28)

### Checkpoint result

- Run ID: `20261228-PHASE02G1-WORKSPACE-FOUNDATION`
- Owner: codex
- Status: `BLOCKED_HUMAN` — implementation is complete; native visual/manual review remains required.
- Authorization: Phase 02G.1 only. No later checkpoint is authorized.
- Initial repository state: branch `main`; accepted Phase 01 HEAD `b56336789caded50052bfc8aa3578505d4df8efd`; pre-existing modified docs and untracked design/QA artifacts were preserved. No stage or commit.
- Architecture: Tag-only SwiftUI three-pane container around the existing `KeywordPanelView`, using a pure responsive resolver and separate Tag-specific `@AppStorage` values. This keeps automatic collapse independent from saved preferences and leaves the shared shell/workspaces outside Tag untouched.

### Implemented

- Category Rail, central existing Keyword Workspace, and Selection Inspector.
- Independently resizable rail and inspector with width clamps of 168–300 pt and 240–380 pt.
- Manual visibility controls in the native View menu and temporary drawer access to collapsed panes. Drawers share a single state, so only one opens at a time.
- Responsive feasibility uses measured Tag content width and saved widths with the 360 pt center minimum and 1 pt divider accounting. At 600–700 pt both panes use drawers; above that, the rail collapses first when both panes do not fit, and the inspector also collapses when it cannot fit independently.
- Reset restores rail 210/open, inspector 288/open, Medium density, and preview height 168. It does not touch keyword/search/selection/history/library/appearance state.
- Saved defaults and bounds: rail 210 (168–300), inspector 288 (240–380), density Medium, preview 168 (110–240).

### Verification

- Xcode build: PASS.
- `PhotoTaggerTests`: 227 passed, 0 failed. This includes 41 layout/persistence cases over all requested widths with default and customized pane widths, manual visibility, and the 1280 → 809 → 600 → 1280 restoration model.
- Automated UI tests were not run. No Photos writes were made.
- Native visual/manual verification is pending: actual divider dragging and saved width behavior, native menu interaction, temporary drawer placement/access/mutual exclusion, persistence after relaunch, reset preservation, Light/Dark appearances, 600–1440 pt app resize lifecycle, and Phase 01 shared-shell regression.
- No screenshot or QA artifact was generated. No personal Photos content was captured.

### Changed files in this checkpoint

- `PhotoTaggerApp/TagWorkspaceLayout.swift`
- `PhotoTaggerApp/TagWorkspaceView.swift`
- `PhotoTaggerApp/ContentViews.swift`
- `PhotoTaggerApp/PhotoTaggerApp.swift`
- `PhotoTaggerTests/TagWorkspaceLayoutTests.swift`
- `MD/PHASE_02_PRODUCT_DECISION_REGISTER.md`
- `MD/CURRENT_STATUS.md`
- `MD/IMPLEMENTATION_ROADMAP.md`
- `handoff.md`

### Human Receipt

- Status: `BLOCKED_HUMAN` — please perform native Xcode-hosted visual/manual review before accepting 02G.1. This is required because the authorized checkpoint's native resize, drawer, appearance, relaunch, and shared-shell behavior cannot be independently established by pure layout unit tests.
- AD-02-01 through AD-02-05 are recorded in the existing product decision register. AD-02-01 and AD-02-04 remain future work; no selection plumbing or Undo/write architecture was changed.
- No commit, push, install over production, production Photos write, suspended UI test, build identifier change, or 02G.2+ work was performed.

---

## Latest relay — Phase 02G.0 engineering preflight (2026-12-28)

### Human Receipt

- Status: `BLOCKED_HUMAN`.
- Phase 02G.0 documentation-only preflight is complete and ready for architectural review. Production source implementation is not authorized.
- The refined package in `Design/Phase02/Refined/` is the controlling Tag-only scope; earlier all-workspace planning is superseded for Phase 02.
- Architectural review is required for per-asset Photos write outcomes/reconciliation (P02-I01), plus the selection validity and Undo failure policies recorded in `MD/PHASE_02G_0_ENGINEERING_PREFLIGHT.md`.
- No build, test, installation, Photos metadata write, stage, or commit was performed. Existing dirty and untracked work was preserved.

---

## Latest relay — Phase 02 planning authorization (2026-12-28)

### Approved decisions

Andy approved: (1) reconcile the historical Phase 01 acceptance documentation; (2) include full workspace customization in Phase 02; and (3) design for future Intelligence integration without implementing new Intelligence functionality in Phase 02.

This authorizes documentation and design planning only. Phase 02 source implementation is not authorized and has not started. Plan across all Photo Tagger workspaces, include the deferred D6 Tag toolbar overflow correction, preserve existing behavior and safeguards, and document how the workspace model can accommodate future Intelligence integration. Do not add or change Intelligence functionality.

### Human Receipt

- Status: `READY_TO_COMMIT`.
- Phase 01 acceptance reconciliation and Phase 02 documentation/design planning are authorized; no Phase 02 source implementation is authorized.
- No commit, push, production Photos write, automated UI test, or installation was performed.

---

## Latest relay — Phase 01 final acceptance and local checkpoint (2026-12-28)

### Status

- Run ID: 20261228-PHASE01-FINAL-CHECKPOINT
- Owner: codex
- Status: READY_TO_COMMIT
- Previous HEAD at preflight: `3927c11183dfe9a5914a4ce15ba984211f32f8ab` (`Phase 7+: add custom keyword alias teaching for Intelligence`)
- Authorized checkpoint message: `Complete Phase 01 FrameWork Studio foundation`

### Final acceptance

Phase 01 is **ACCEPTED — PASS WITH DEFERRALS** after ChatGPT architect acceptance and Grok final independent visual sign-off. No known Phase 01 shared-shell visual blockers remain. Preserve accepted design system, Option B standard NSWindow, D1/D2/D4/D5/D8, V1/V2/R1, read-only Photos integration, and persistence.

Final results: Andy menu 10/10, V1 8/8, V2 14/14; Claude appearance regression 7/7; Grok accepted six of six final menu screenshots. Build and test runs remain distinct: compile-only build 0 errors; latest targeted appearance tests 6/6; previous corrective targeted run 126/126; earlier unit-only run 186 cases with zero failures. No combined test total is reported.

D6 Tag toolbar overflow is deferred to Phase 02. D7 Filters clipping is deferred to Phase 03 with attribution unresolved; Phase 03 investigates Open in Tag Queue width pressure while active preview results are present. VoiceOver is waived; other unperformed accessibility checks remain unverified. Keep on Top was not independently reverified. Unavailable-library visuals, production Photos writes/Undo, binary inspection, and every appearance frame remain unverified. Automated UI tests remain suspended. Earlier app closure was intentional/user-initiated, not a crash.

No standalone Grok final report is available; preserve the supplied summary with accurate attribution in `QA/PHASE_01_FINAL_ACCEPTANCE.md`. Evidence images and ZIP remain local but excluded from Git after review found real Photos thumbnails and unrelated desktop/menu-bar context.

### Phase 02 handoff

Phase 02 is Tag workspace redesign. Preserve the accepted shell and `Design/FrameWork Studio Decision Guide.md` / `Design/FrameWork Studio Prototype.html`. Preserve manual tagging behavior, exact-asset Undo, Photos integration, and regression safeguards. Include D6 overflow correction. ChatGPT will separately approve Phase 02 requirements; implementation has not begun.

### Human Receipt

- Status: `READY_TO_COMMIT`.
- Andy authorized this local checkpoint with the exact message above.
- No push, installation, Photos production write, automated UI test, or Phase 02 implementation.

---

## Historical relay notes

Prior relay rounds and their `BLOCKED_HUMAN` / `NEEDS_QA` receipts are preserved below as historical records. They are superseded by the final acceptance and current receipt above.

## Latest relay — D4 / R1 final menu hierarchy correction (2026-12-28)

### Task and accepted results

Scope is only the confirmed D4 native View menu and R1 toolbar menu extra submenu levels. V1 native selection checkmarks and V2 compact toolbar remain accepted: Andy V1 8/8, Andy V2 14/14, Claude appearance regression 7/7, Grok V1 PASS, Grok V2 PASS. Option B standard `NSWindow` remains accepted. Grok confirmed D4 and R1 from all six corrective menu screenshots.

### Correction

Root cause: both explicit `Menu`s contain a labeled Picker using adaptive presentation, which produced another interactive submenu. Both Pickers in `PhotoTaggerApp/AppearanceControls.swift` now set `.pickerStyle(.inline)`. This should place System / Light / Dark directly in each current menu and retain native checkmarks, the shared store, persistence, and accessibility labels. No other source files or accepted toolbar/status components were changed.

### Verification and Human Receipt

- Compile-only Xcode build: PASS, 0 errors.
- Confirmed active `Photo Tagger` scheme and `PhotoTaggerTests` target. Six relevant `AppearancePreferenceTests`: 6 passed, 0 failed, 0 skipped/not run. Automated UI tests remain suspended.
- Status: `BLOCKED_HUMAN` pending human Xcode-hosted verification.
- Capture six menu states: Toolbar Appearance and View > Appearance, each with System, Light, and Dark selected. Include sufficient surrounding context to prove no intermediate submenu. Verify exactly one native checkmark, stored-preference selection (System remains selected for either resolved scheme), bidirectional synchronization, Light → System while macOS is Dark, Dark → System while macOS is Light, forced-mode independence, and immediate live System following.
- V1/V2 remain independently accepted; D4/R1 are the only confirmed outstanding visual corrections. D6 remains Phase 02, D7 remains Phase 03 with unresolved attribution; Phase 03 checks Open in Tag Queue width pressure when preview results are active.
- No graphical acceptance claimed. No direct launch, UI tests, production Photos write, resets, permission/signing changes, commit, push, install, or Phase 02 advancement.

---

## Relay State
- Run ID: 20261228-PHASE01-D4-R1
- Round: 1 / 1
- Owner: codex
- Status: BLOCKED_HUMAN
- Base Commit: 751c2f7
- Scope: confirmed D4 and R1 extra appearance submenu levels only; update Phase 01 records

## Task
Correct only the confirmed D4 and R1 menu hierarchy regressions. Preserve accepted V1/V2, the Option B standard NSWindow architecture, shared appearance store, live transitions, and approved D6/D7 deferrals. Build and relevant PhotoTaggerTests have passed. Stop for human Xcode-hosted menu verification. Do not directly launch the app, write production Photos metadata, run automated UI tests, commit, push, install, or begin Phase 02.

## QA Notes
- D1–D5 are implemented. The new D1 evidence exposed an appearance propagation split: the custom palette was resolved from AppKit while native SwiftUI controls and default foreground styles continued using the inherited SwiftUI colorScheme. `FrameWorkTheme` now injects the exact resolved scheme into the entire themed subtree alongside the palette.
- Historical D1 follow-up note: its GUI acceptance was later supplied by Andy as 8/8 PASS. The initially reported Light-to-System failure was an accidental selection explicitly corrected by Andy; see the final acceptance receipt below.
- D6 source attribution: Tag toolbar layout is unchanged from `751c2f7`; only a search-field accessibility identifier was added. Formally defer the workspace repair to Phase 02.
- D7 source attribution: three-pane layout and width constraints are unchanged, but Phase 01 added a second adjacent preview action that may increase intrinsic width. Whether it worsened clipping is unresolved. Defer workspace repair to Phase 03.
- Andy's final human acceptance results are recorded in `QA/PHASE_01_FINAL_ACCEPTANCE.md`. Current-build screenshot evidence and Grok visual audit remain outstanding. The 55 images under `QA/Phase01/Screenshots/` are historical, not current corrected-build evidence.

## Human Receipt

- Latest corrective receipt: `BLOCKED_HUMAN` pending Xcode-hosted graphical verification and Grok's focused screenshot recheck. The final independent audit supersedes prior D4 checkmark acceptance (V1 failed for all tested menu selections) and identified V2 healthy-status wrapping/toolbar jitter at 600 pt in Intelligence and Dashboard.
- Confirmed causes: the menus used ordinary Button rows with hand-drawn checkmark labels instead of native selection state; the shared status label could wrap while its capsule used medium horizontal padding. Both corrections are implemented in `PhotoTaggerApp/AppearanceControls.swift` with the existing store and no window lifecycle changes.
- Build: final compile-only Xcode build passed, 0 errors. Unit test target was verified before execution; 119 explicit `PhotoTaggerTests` identifiers produced 126 passing cases, 0 failures, 0 skips, 0 not run. No UI tests were selected.
- P3: verified all 30 screenshot PNG dimensions with `sips`; clarified region and parent-window sizes in the manifest.
- Required human checks: each menu's exact one-checkmark state for System/Light/Dark and synchronization; both forced-to-System transitions from each menu; live macOS following; all six workspaces at 600 pt in Light/Dark; single-line live status, stable toolbar height, tooltip, full selected label, no overlap/clipping/overflow; larger count and alternate library states where available.
- Grok recheck: six menu-state captures, twelve 600 pt workspace captures, status tooltip capture, and exact dimensions. Check native checkmarks, synchronization, line count, toolbar height, legibility, green indicator, tooltip, and shell fit. Keep D6 deferred to Phase 02 and D7 deferred to Phase 03 with unresolved attribution; Phase 03 must assess Open in Tag Queue intrinsic width during active preview results.
- No direct launch, production Photos metadata write, preference/personalization reset, signing/permission change, automated UI test, commit, push, installation, or Phase 02 work.

- Latest D8 receipt (Codex, 2026-12-28): no material Photos integration dependency on nonactivation was found. Implemented a standard `NSWindow`, retained Photos integrations, frame autosave/sizing, Keep on Top, shared D1 appearance handling, and workspace state ownership. Human acceptance: D8 6/6 PASS, Photos read-only integration 7/7 PASS, D4 menu structure/checkmarks/synchronization/System PASS, D5 status/tooltip PASS, D1 8/8 PASS (earlier Light-to-System failure was an accidental selection explicitly corrected by Andy), D2 9/9 PASS, persistence 7/7 PASS. Manual VoiceOver was explicitly waived, not passed. Compile-only build passed with 0 errors; explicit `PhotoTaggerTests` passed 186/186. Unrestricted UI-test entry was canceled and is not a pass.
- Verdict: `BLOCKED_HUMAN` pending current corrected-build screenshots and consolidated visual audit. Do not count historical screenshots as current.
- Root cause: `AppAppearanceStore.init` dereferenced implicitly unwrapped `NSApp` while SwiftUI was still constructing `PhotoTaggerApp`; at that point `NSApp` was nil. This was an initialization-order failure, not a system appearance mapping failure.
- Correction: store initialization uses a safe `.light` fallback when no appearance was supplied. `AppDelegate.applicationDidFinishLaunching` resolves the actual appearance from the hosting view; `FirstMouseHostingView.viewDidChangeEffectiveAppearance()` continues publishing later changes through the same shared store.
- Verification: Xcode build passed (0 errors). Focused `AppearancePreferenceTests` passed 6/6, including unavailable-appearance fallback and subsequent Dark appearance resolution. UI tests were not run; no app was launched.
- Remaining action: perform a normal Xcode Command-R launch and confirm no startup crash, then verify System follows macOS and forced Light/Dark remain independent. Continue the prior regression checklist as scheduled.
- Details: `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`; changelog: `MD/CHANGELOG.md`.
- No app launch, UI tests, preference reset, Photos data changes, commit, push, install, signing/permission/bundle-identifier changes, or Phase 02 work was performed.

## D8 — Application activation/native menu

- Human-confirmed finding: after switching to System Settings, clicking the Photo Tagger panel does not restore its native menu; restart restores it.
- Phase 00 already used `.nonactivatingPanel` and `orderFrontRegardless()`. Phase 01 added no activation-policy override, activation call, menu replacement, or menu lifecycle code. The appearance observer only forwards effective-appearance updates.
- Cause remains unresolved. The nonactivating panel is a hypothesis, not a confirmed cause. No behavior change was made because activating the panel could alter its established interaction with Photos.
- Historical D4/D5 findings in this D8 diagnostic section were later accepted PASS by Andy. D7 clipping attribution remains unresolved; see the final acceptance receipt below.
- Added `ApplicationLifecycle` diagnostics for app activation/deactivation, active state, policy, panel key/main state, and native menu presence/titles.
- Verification: supported Xcode build passed (0 errors); `AppearancePreferenceTests` passed 6/6. UI tests were not run and the app was not launched.
- **Historical Human Receipt:** superseded by Andy's final D8 6/6 PASS, recorded in `QA/PHASE_01_FINAL_ACCEPTANCE.md`. Keep the D8 diagnosis and prior observations as historical context.

## D8 diagnostic analysis (2026-12-28)

- Human graphical verification: initial launch passed; return from System Settings, Safari, Dock, Command-Tab, and Apple Photos failed to restore the app's visible menu. Registered top-level menu titles persisted. Activation policy remained regular. The panel became key without an app-activation notification in the supplied excerpt and never reported main. Phase 00 already used `.nonactivatingPanel` and `orderFrontRegardless()`.
- Interpretation: key status is keyboard-event routing to a window; main status is the app's principal-window role; application active status controls foreground ownership. A regular activation policy makes the app eligible for Dock/menu-bar presence but does not itself activate it. A nonactivating panel can become key while leaving another app active. `NSApp.mainMenu` being non-nil and retaining titles proves registration in this process, not that Photo Tagger currently owns the visible system menu bar. The supplied data does not establish why the visible menu fails to switch.
- Photos integration inspection: selection reads and tagging use AppleScript against Photos by media-item IDs; library reads are read-only SQLite. No operation requires a nonactivating panel. Nonactivation is a convenience for the established select-in-Photos/click-tag/repeat workflow, since it lets Photos remain frontmost while the panel accepts first mouse. Normal activation should retain Photos selection and scripting access, but changes foreground/focus behavior and must be verified with the live workflow.
- Architecture options: A is feasible as a narrow experiment using supported AppKit activation/key-window APIs, but activation from the click path needs careful timing and may leave the panel ineligible to become main; it addresses the likely activation/menu-owner mismatch while retaining panel UI and Photos selection/tagging APIs. Risk is continued split semantics around key/main and loss of non-stealing behavior. B is feasible as a normal activating Studio window and most directly aligns with Studio menus, Dock, Command-Tab and keyboard focus; Photos scripting/selection/tagging code can remain, though Photo Tagger becomes frontmost on interaction. Risk is regression to the rapid tagging workflow and any assumptions that Photos stays foreground. C is feasible as a later two-window design: normal Studio window for reliable app identity and an optional nonactivating companion for the Photos workflow. It preserves both workflows but has the largest state, menu, lifecycle, and UX surface; it is not the smallest correction.
- Recommendation: do not treat the current evidence as proof that a menu call alone is the fix. The smallest reliable correction consistent with long-term FrameWork Studio is B: use the normal activating Studio window and retain the existing Photos scripting and read-only library paths. A should be a bounded prototype only if preserving the current panel interaction is a hard requirement; C belongs in a future phase if users require both focus models. The investigation does not authorize implementation.
- Diagnostic formatting: the supplied lines are consistent with the new `ApplicationLifecycle` logger in `PhotoTaggerApp.swift`. Its public interpolation emits timestamp, event, active/policy/key/main/menu-presence fields, and menu titles. `policy=0` is an unhelpful numeric rendering from `String(describing: NSApp.activationPolicy())`, not an unexpanded Swift interpolation. The quoted excerpt shows the other fields expanded and `menuAvailable=true`; it does not include `menuTitles`, so the actual menu-title payload cannot be checked from this excerpt. No evidence here ties malformed/unexpanded output to the logger; preserve the raw log line if such output is observed to distinguish Console formatting/export artifacts from the emitted message.
- Verification restrictions honored: source and Apple documentation inspected only. No executable launch, UI automation, Photos write, preference reset, signing change, installation, commit, push, or Phase 02 advancement. D1 appearance corrections remain untouched.

## Human Receipt

- Verdict: `BLOCKED_HUMAN` pending a human decision on the window-architecture direction and a follow-up graphical verification plan. This investigation is recommendation-only; no window changes were made.
- Evidence received: launch passed; all five return/activation paths failed; native menu registration persisted; regular activation policy persisted; panel became key but not main in supplied diagnostics.
- Recommendation for review: B (normal activating Studio window with existing Photos scripting) is the smallest reliable correction aligned with FrameWork Studio. A remains an experiment if non-stealing interaction is mandatory; C is a future dual-workflow architecture.
- D1 appearance corrections are preserved. No app launch, UI automation, production Photos write, preference reset, signing change, installation, commit, push, or Phase 02 work was performed.

## D1 graphical follow-up (2026-12-28)

- Confirmed cause: `FrameWorkTheme` independently selected the custom palette from `NSApp.effectiveAppearance` while SwiftUI descendants retained their own inherited `colorScheme`. During Light → System with macOS Dark, the palette and workspace background could update to dark while default SwiftUI text and native SwiftUI fields still rendered as light.
- Correction: the theme now injects its single resolved `ColorScheme` into the complete workspace subtree, together with the matching `FrameWorkPalette`. This applies through the shared root for Tag, Filters, Intelligence, Review, Dashboard, and Settings. No per-field foreground colors or local workspace appearance overrides were added.
- Verification: Xcode build passed (0 errors); focused `AppearancePreferenceTests` passed (5/5); live diagnostics reported no issues in `FrameWorkDesignSystem.swift`. No app launch or UI tests.
- Human review: required for Light → System while macOS is Dark and Dark → System while macOS is Light, then inspect all six workspaces for native controls, section headings, toolbar labels, keyword tiles and counts. Status remains `BLOCKED_HUMAN` until that visual check is complete.

## D1 live-following delay follow-up (2026-12-28)

- Additional evidence: in System mode, both macOS appearance directions eventually reached the correct Photo Tagger theme after about 30 seconds.
- Investigation: the shared theme read `NSApp.effectiveAppearance` only while SwiftUI recomputed, with no observable appearance invalidation. `TaggerModel.pollLoop()` refreshes library counts every 30 ticks (about 30 seconds), matching the observed delay and providing an unrelated later recompute. This is consistent with the timing evidence; it is not used as the fix.
- Correction: `FirstMouseHostingView.viewDidChangeEffectiveAppearance()` now forwards AppKit's effective appearance to the shared `AppAppearanceStore`. The store publishes only when the resolved system scheme changes, causing `FrameWorkTheme` to update the unified palette and SwiftUI color scheme immediately. There is no appearance polling or delay. Forced Light and Dark continue to resolve from the preference and ignore system changes.
- Diagnostics: timestamped unified logs now record store initialization, preference selection, AppKit effective-appearance callbacks, resolved system schemes, and published state changes.
- Verification: Xcode build passed (0 errors); live diagnostics found no issues in `AppearancePreference.swift`, `FrameWorkDesignSystem.swift`, or `PhotoTaggerApp.swift`. No app launch or UI tests were run under the existing host GUI restriction.
- Human receipt: `BLOCKED_HUMAN` pending runtime measurement of both system transition directions (target under one second) and visual confirmation of no mixed appearance across all six workspaces. The shared root theme and AppKit callback serve all six workspaces; runtime confirmation remains outstanding.

## D1 startup lifecycle correction (2026-12-28)

- Confirmed runtime crash: `AppAppearanceStore.init` accessed `NSApp.effectiveAppearance` before SwiftUI had completed AppKit application initialization. `NSApp` is implicitly unwrapped, so the early access trapped.
- The store now starts with `.light` when no appearance is available, without accessing `NSApp`. Once `applicationDidFinishLaunching` has attached the hosting view, it resolves the actual appearance. The existing event-driven `viewDidChangeEffectiveAppearance()` callback remains in place for live updates.
- Added focused tests for unavailable-appearance fallback and subsequent Dark Aqua resolution. Forced modes and persistence continue to use the same shared store/preference path.
- Verification: Xcode build passed (0 errors); focused appearance tests passed 6/6. No application launch or UI tests.
- Human receipt: `BLOCKED_HUMAN` until a normal Xcode Command-R startup succeeds. See `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`.

## Final acceptance reconciliation (2026-12-28)

See `QA/PHASE_01_FINAL_ACCEPTANCE.md` for the single current verdict. Andy accepted D8 6/6, read-only Photos 7/7, D4/D5 PASS, D1 8/8, D2 9/9, and persistence 7/7. The initially reported Light-to-System failure was an accidental selection and has been explicitly corrected; prior failure reports are historical. VoiceOver is explicitly waived, not passed. The compile-only build had 0 errors and explicit `PhotoTaggerTests` had 186/186 pass. The interrupted unrestricted test run is not a pass. D6 is deferred to Phase 02 based on unchanged Tag layout; D7 is deferred to Phase 03 with possible Phase 01 intrinsic-width contribution unresolved. Current corrected-build screenshots are missing; the existing 55 captures are historical. Relay remains `BLOCKED_HUMAN` pending the screenshot-backed visual audit. No commit, push, install, or Phase 02 work.
## Latest relay — Phase 02G.1R1-QA isolated infrastructure (2026-12-28)

- Status: `BLOCKED_HUMAN` — isolated QA infrastructure and focused tests are complete, but full unit completion, Release build, and independent native QA remain outstanding.
- Repository remains `main` at expected HEAD `b56336789caded50052bfc8aa3578505d4df8efd`; the final Git index is empty. Existing worktree changes were preserved. Version/build remain 4/1.
- Debug build passed; focused `NativeQATests` passed 9/9. The full unit-only run used verified writable `$TMPDIR` DerivedData and stopped before test scheduling due sandbox Swift macro plugin failures. Current inventory is 154 enabled unit identifiers; expanded cases unknown. Release build encountered the same sandbox failure.
- Debug QA launches only with `-nativeTagQA`; it uses synthetic fixtures, a separate preferences suite and transient state, no live Photos/AppleScript route, and an inspectable JSONL attempted-write recorder. Exact procedure and evidence: `QA/Phase02/Phase02G1R1QA/ISOLATED_QA_INFRASTRUCTURE_REPORT.md`.
- Do not accept the checkpoint. After host full-unit and Release gates pass, provide the synthetic Debug app to Claude for independent native QA. No UI automation, production installation, stage, commit, push, or Phase 02G.2 work.

### Human Receipt

- Status: `BLOCKED_HUMAN` — complete the host verification in the report, then conduct independent native QA against its checklist. No acceptance is granted here.
- Details, app identity, fixtures, recorder, preference reset, isolation, limitations, and exact host commands are in the linked QA infrastructure report.

## Latest relay — Phase 02G.1R2 Release conditional compilation correction (2026-12-28)

- Status: `BLOCKED_HUMAN` — the compiler defect's minimal source correction is made, but sandbox Swift macro plugin failures blocked both fresh builds before they could validate it. Phase 02G.1R1 remains on HOLD.
- V-001: moved `var recorder: NativeQAWriteRecorder?` inside `#if DEBUG` in `PhotoTaggerApp/TaggerModel.swift`. No other source change. Host Debug/Release builds and tests are required to close it.
- V-002: reconciled. The active scheme/test discovery has 154 enabled identifiers: 142 unit identifiers and 12 UI identifiers. The Claude host run selected `PhotoTaggerTests` only and passed its 142 functions / 241 expanded cases (15 parameterized functions, 114 parameterized executions), with zero failures/skips. UI tests were not run, as required. No stale/duplicate test identifier or missing unit test was found.
- Release QA source audit: QA types, launch parser, synthetic fixture/control UI, isolated QA preference selection, and model QA routing are conditionally compiled for Debug. A Release binary is not available because the build was blocked, so binary exclusion is not certified yet. The prior string-only `-nativeTagQA` check is not used as proof.
- No UI tests, app launch, real Photos operations, install, security setting changes, version/build change, staging, commit, push, or Phase 02G.2 work occurred.
- Report: `QA/Phase02/Phase02G1R2/PHASE_02G1R2_CORRECTION_VERIFICATION_REPORT.md` contains exact host commands and evidence requirements.

### Human Receipt

- Status: `BLOCKED_HUMAN` — run the report's host Debug/Release builds, focused NativeQATests, and complete unit-only verification, then establish Release QA exclusion from the successful binary. Preserve the index as empty. No architectural acceptance or 02G.2 work is authorized.


## Latest relay — Phase 02G.1R2 Final Host Verification (2026-12-28)

- Status: `BLOCKED_HUMAN` — all host gates passed, but independent native interactive QA is still required before any acceptance.
- Debug and Release host builds succeeded (exit 0, no errors). V-001 is closed at compile level. Full PhotoTaggerTests: 142 functions / 21 suites / 241 expanded cases, 0 failed, 0 skipped. Release binary has no NativeQA launch, fixture, recorder, or control symbols.
- Verified Debug app and hashes: see `QA/Phase02/Phase02G1R2HostVerification/HOST_VERIFICATION_REPORT.md`.
- No acceptance granted; Phase 02G.2 unauthorized.

### Human Receipt

- Status: `BLOCKED_HUMAN` — assign independent native QA against the verified Debug app named in the report. Preserve the empty index.

## Latest relay — Phase 02G.1R3 native layout corrections (2026-12-28)

- Status: `BLOCKED_HUMAN` — corrections and QA tooling are implemented and host-verified (Debug/Release build, 149 unit functions / 254 expanded cases pass), but visual/native behavior needs independent native QA. D4 drawer click-through remains a BLOCKER.
- NQA-01: segmented picker's label gave 224 pt ideal height → `.labelsHidden()`. NQA-02: unavailable thumbnails dropped → slot-based strip with placeholders + `SelectionThumbnailAccounting`. NQA-03: inspector content centred → leading `maxWidth: .infinity` frame. NQA-04: divider focus released after pointer drag (unverified). NQA-05: label removed; accessible name explicit.
- Debug QA: Window ▸ Show Isolated QA Controls (⌃⌥⌘Q); width presets/readouts in the QA window.
- Report: `QA/Phase02/Phase02G1R3/PHASE_02G1R3_IMPLEMENTATION_REPORT.md`.

### Human Receipt

- Status: `BLOCKED_HUMAN` — assign independent native QA to the Debug app named in the report. No acceptance; 02G.2 unauthorized; index empty.

## Latest relay — Phase 02G.1R5 Independent Host Verification (2026-12-28)

- Status: `BLOCKED_HUMAN` — host gates pass; independent native regression of NQA-10 (overflow badge) is required.
- V-004 resolved: 159 was the MCP summary row count (152 + 7 rows from one parameterized test); xcresult expanded count is 261 (R4 256 + 5 new). Full unit: 152 functions / 21 suites / 261 cases pass. Debug/Release builds pass; Release excludes native QA; V-003 deferred.
- Report and verified Debug app identity/hashes/launch command: `QA/Phase02/Phase02G1R5HostVerification/PHASE_02G1R5_HOST_VERIFICATION_REPORT.md`. No acceptance; 02G.2/02G.3 unauthorized.

### Human Receipt

- Status: `BLOCKED_HUMAN` — assign native QA to the verified Debug app. Index empty.

## Latest relay — Phase 02G.2R1 Independent Host Verification (2026-12-28)

- Status: `NEEDS_QA` — host gates pass (Debug/Release exit 0; 163 functions / 22 suites / 272 expanded cases pass; Release excludes native QA). Independent native QA required. No acceptance; 02G.3+ unauthorized; index empty.
- Static finding F-R1-1 for ChatGPT adjudication: the New Keyword modal scrim is panel-scoped, so the inspector chip-remove (metadata write), category rail, dividers and drawer access bar stay live while the modal is open. NQA-02G2-01 remains open pending native QA. NQA-02G2-06 determined A (synthetic fixture limitation), pending adjudication.
- Report and verified Debug app identity/hashes/launch command: `QA/Phase02/Phase02G2R1HostVerification/Independent_ClaudeHV_20261228/PHASE_02G2R1_INDEPENDENT_HOST_VERIFICATION_REPORT.md`.

### Human Receipt

- Status: `NEEDS_QA` — assign native QA to the verified Debug app with the report's additions (outside-region clicks while the modal is open). Index empty.

## Phase 02G.2R2 — Independent Host Verification (Claude, 2026-12-29)
- Disposition: PHASE 02G.2R2 — READY FOR INDEPENDENT NATIVE QA (no acceptance declared; 02G.3+ unauthorized).
- Debug/Release builds exit 0; 165 unit functions / 22 suites / 274 cases pass (xcresult); Release has 0 Native QA strings.
- Observations: O-1 stale drawer presentation survives section navigation (≤700 pt); O-2 focus timing native-only; O-3 secondary-text/outline contrast not addressed (nominal ~2.8–3.9:1); O-4 log lacks final TEST SUCCEEDED line.
- New authoritative Debug artifact hashes and full report: QA/Phase02/Phase02G2R2HostVerification/Independent_ClaudeHV_20261229/PHASE_02G2R2_INDEPENDENT_HOST_VERIFICATION_REPORT.md
- No staging, commit or push performed.
