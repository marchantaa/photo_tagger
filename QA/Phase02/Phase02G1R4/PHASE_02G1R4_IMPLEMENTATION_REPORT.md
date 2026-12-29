# Phase 02G.1R4 — Final Presentation and Drawer Focus Corrections

Date: 2026-12-28. Run id: `02G1R4-20261228T1840Z`.

**Disposition: PHASE 02G.1R4 — READY FOR INDEPENDENT NATIVE QA.** Phase 02G.1 remains on HOLD. No architectural acceptance is granted, and Phase 02G.2/02G.3 remain unauthorized.

## Repository identity and preservation

- Repository: `/Users/andymarchant/Documents/Phototagger`; branch `main`; HEAD `b56336789caded50052bfc8aa3578505d4df8efd` (expected); version 4 / build 1; bundle `devplaceholder.HTFF6JVN.Photo-Tagger`.
- The Git index was empty at entry and remains empty. Existing tracked modifications, untracked artifacts, previous reports, screenshots and handoffs were preserved.
- `QA/Phase02/Phase02G1R3NativeQA/d4_positive_control_light.jsonl` remains present and unchanged; SHA-256 `29617d052edaab9c7a704b65e150ef4f28b8fb84a2b7352cf096ae864a03f5b5`.
- Evidence inspected directly: `NATIVE_QA_REPORT.md`, all nine R3 screenshots, including `crop_nqa02_thumbstrip.png`, and drawer screenshots 02, 03 and 06. The report records four represented slots, six selected items, AX text `2 more selected photos`, a 13×13 pt badge frame and a 182×19 pt horizontal scrollbar frame.

## NQA-02B — overflow badge clipping

### Established root cause

The corrected selection model and accounting were right. The view appended `+2` to the same horizontal `ScrollView` content as four 40 pt tiles, then constrained that scroll view to a maximum 180 pt viewport. The four tiles plus three 4 pt gaps already use 172 pt; the badge and its gap extend beyond the viewport. The scroll view therefore clipped the trailing text and exposed a scrollbar. This matches the native crop and AX frame evidence; it is not a thumbnail accounting defect.

### Correction and disposition

- The scroll view now contains only the four thumbnail slots and suppresses the unnecessary visible scrollbar.
- The overflow badge is a sibling outside the scroll view with horizontal fixed sizing, so the complete count remains visible and its width grows for multi-digit values.
- Tile dimensions and `.scaledToFit()` remain unchanged. Unavailable slots still render placeholders. `SelectionThumbnailAccounting` remains unchanged except for a pure `+N` formatting helper.
- Added formatting coverage for zero, one, two, ten and 139 overflow items, including suppression at zero/negative counts. Existing exact selection accounting tests remain.
- **NQA-02B implementation disposition:** corrected; independent visual confirmation remains required. No screenshot from the corrected app is claimed.

## NQA-07 — drawer focus-ring bleed

### Established source cause

R3’s background stack had pointer hit testing and accessibility hidden while a drawer was open, but the `Filter…` and `New keyword` SwiftUI text fields had no shared focus binding with the parent. Setting the parent focus state to the drawer close button therefore did not explicitly transfer the AppKit text field’s first-responder focus. The 02/03/06 screenshots show the Filter field’s native ring still rendered across the top of the drawer. This establishes a retained first responder caused by a SwiftUI focus-state mismatch; native compositing is not needed to explain the observed placement. Runtime dismissal, keyboard and accessibility outcomes still need independent native verification.

### Correction and disposition

- The Tag focus state is now shared with the Filter and New Keyword fields. Opening a drawer explicitly focuses its close control; dismissal restores focus to the matching drawer access control when the pane remains collapsed.
- While open, the background stack is disabled, removed from pointer hit testing, and hidden from accessibility. The modal drawer retains its close control, `.isModal` accessibility trait and Escape dismissal path.
- Existing scrim dismissal remains in place, consumes the outside pointer event, and does not activate the underlying keyword. No app-wide or global focus-ring suppression was added.
- Added pure regression coverage for drawer open focus, category/inspector dismissal restoration, inline dismissal focus clearing, and background activation gating. These tests do not prove native AppKit compositing or native focus containment.
- **NQA-07 implementation disposition:** source-level focus mismatch corrected and explicit background gates retained/strengthened. Independent Light/Dark, keyboard traversal, AX activation, Escape, focus restoration, pointer dismissal and recorder checks remain required.

## Accessibility naming dispositions

- **Density group:** removed the redundant explicit `Keyword density` accessibility label. The hidden Picker label remains its semantic title; this avoids the duplicate `Keyword density, Keyword density` group name while preserving the compact header.
- **New Keyword field:** added the explicit `New keyword` accessibility label.
- **Gear menu:** applied `Tag workspace settings` directly to the gear image inside the Menu label, preserving the existing Menu label/help and behavior. Native AX confirmation remains pending.
- **Workspace navigation:** removed `.accessibilityElement(children: .ignore)` from each existing Button, which could discard its native button role. Existing per-workspace labels, selected values/traits and identifiers remain. No new shortcuts or navigation architecture were added. Native confirmation that all six controls expose button role and selected state remains pending.

## Protected behavior and isolation

- No production Photos bridge, selection model, thumbnail acquisition, exact selection accounting, aspect-ratio rendering, unavailable placeholder, dismissal scrim behavior, or undo path was rewritten.
- QA launch remains Debug-only and explicit. Fixture utility window, 22 width presets, measured workspace readouts, synthetic transitions, attempted-write recorder, fail-closed routing, isolated QA preferences and reserved `PhotoTaggerPanel.NativeQA` key are unchanged.
- The R3 positive-control JSONL was preserved. Its existing native results remain historical evidence only; no new native recorder run was performed here.
- The deferred V-003 Release UI-testing path was not changed. Automated UI tests were not run. No normal application interaction, installation, real Photos operation, or normal preference mutation was performed.

## Regression test inventory and results

Xcode active plan inventory after changes: **163 enabled identifiers, 0 disabled**. Reconciliation from the full generated inventory: **151 `PhotoTaggerTests` identifiers + 12 `Photo TaggerUITests` identifiers = 163**. All 151 unit identifiers were selected; all 12 UI identifiers were excluded intentionally. There are no unexplained exclusions.

Full `PhotoTaggerTests` result: **151 functions, 21 suites, 256 expanded cases passed, 0 failed, 0 skipped, 0 not run**. Relative to R3: +2 unit functions and +2 expanded cases. The new layout suite cases cover overflow text formatting and drawer focus transitions; pre-existing selection accounting, fixture isolation, drawer dismissal and background gating tests continue to pass.

- Xcode test result bundle: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/D3447106-72C1-442B-AB16-9AF82214B6FC/RunSomeTests/Test-Photo Tagger-2026.12.28_18-38-01--0700.xcresult`.
- Complete test summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/D3447106-72C1-442B-AB16-9AF82214B6FC/RunSomeTests/F2C5EEA1-4919-4EEB-A048-8F32A7E4AD8A.txt`.
- Complete console log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/D3447106-72C1-442B-AB16-9AF82214B6FC/RunSomeTests/test-console-log-2026-12-28T18-38-01-07-00.txt`.

## Debug and Release builds

Both were built on the host with Xcode 27.3 (27C47), scheme `Photo Tagger`, destination `platform=macOS`; both succeeded with zero build errors. A first non-elevated Release attempt stopped before compilation because the sandbox could not write the configured DerivedData directory. The host retry succeeded. No `-derivedDataPath /private/tmp` was used.

- Fresh Debug: `xcodebuild -project Phototagger.xcodeproj -scheme 'Photo Tagger' -configuration Debug -destination 'platform=macOS' build` — exit 0.
- Fresh Release: `xcodebuild -project Phototagger.xcodeproj -scheme 'Photo Tagger' -configuration Release -destination 'platform=macOS' build` — exit 0.

## Release QA exclusion evidence

Static source guards continue to enclose QA launch parsing, fixtures, utility controls, recorder, QA defaults routing and native QA commands in `#if DEBUG`. On the successful Release executable, `strings -a` had **zero** hits for `nativeTagQA`, `NativeQAControls`, `WriteRecorder`, `Synthetic Tag fixture`, `Show Isolated QA Controls` and `Workspace content width`. `nm -a | swift demangle` had **zero** symbols matching `NativeQALaunch`, `NativeQAFixture`, `NativeQAControlsView`, `NativeQAWriteRecorder`, `NativeQAWidthPlanner`, `NativeQALayoutProbe` or `showNativeQAControls`. The six distinct checked strings and seven QA symbol patterns are absent. Release was not launched.

## Verified Debug app identity

Use this exact app for the next independent native QA session; do not rebuild or replace it after verifying these hashes:

`/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app`

- Executable: `Contents/MacOS/Photo Tagger`; SHA-256 `52ac5b32a68cf66d6568738e039c0a323f91d36c5d5ca4cebcad5f443378f05c`.
- App code: `Contents/MacOS/Photo Tagger.debug.dylib`; SHA-256 `6f26b282f56670a0f8347b812ed78bad5ee7c12b17515af2b9360cd908659aaf`.
- `Contents/Info.plist`; SHA-256 `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21`.
- Version/build: 4 / 1; bundle `devplaceholder.HTFF6JVN.Photo-Tagger`.
- Release executable SHA-256 `fc5139fa87216c90031498c9caf307090d39e71c41132b537a824ad87b98e5b8`.
- Debug executable and dylib modification time: 2026-12-28 18:44:21 MST.
- Isolated QA launch: `open -n "/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app" --args -nativeTagQA -qaFixture sixMixed`.

## Remaining independent native acceptance

No acceptance is granted. The next native QA session must verify:

1. NQA-02B complete badge visibility, one/multi-digit overflow, resize, all thumbnail fixtures and exact accounting.
2. NQA-07 focus-ring correction in both appearances; drawer keyboard containment; background keyboard and AX activation blocked; drawer controls traversable; Escape and focus restoration.
3. D4 pointer dismissal consumes the event without click-through; zero unintended mutation attempts; D4 recorder positive control.
4. D3 complete drawer open/close/Escape/outside behavior.
5. D5 feasible-width clamps; D6 pane access; D9 keyboard and AX behavior.
6. Complete default and customized responsive width matrix; reset defaults; isolated relaunch persistence.
7. All six workspace navigation checks, including workspace labels and selected state.
8. No regressions in accepted R3 corrections (NQA-01..06, D4 Light/Dark, thumbnail fixture refresh, responsive restoration).

Checks not performed by R3 or R4 must not be reported as passing. Screenshots and synthetic recorder outputs should be collected only in the isolated QA mode.

## Changed-file inventory for R4

Implementation and tests:

- `PhotoTaggerApp/AppNavigation.swift`
- `PhotoTaggerApp/KeywordPanelView.swift`
- `PhotoTaggerApp/TagWorkspaceLayout.swift`
- `PhotoTaggerApp/TagWorkspaceView.swift`
- `PhotoTaggerTests/TagWorkspaceLayoutTests.swift`

Records:

- `QA/Phase02/Phase02G1R4/PHASE_02G1R4_IMPLEMENTATION_REPORT.md`
- `MD/CURRENT_STATUS.md`
- `MD/IMPLEMENTATION_ROADMAP.md`
- `MD/PHASE_02_CORRECTIVE_FINDINGS.md`
- `handoff.md`

## Risks and limitations

- Unit tests establish pure badge formatting, accounting and focus policy only; they do not prove native visual clipping is gone, the AppKit first responder changes as intended, modal focus traversal is contained, or the accessibility tree reports the requested roles/names.
- The R4 source correction is host-build and unit-verified, but native verification remains outstanding. The root-cause analysis is tied to the R3 screenshots and source behavior, not a live instrumentation capture of first-responder ownership.
- Existing unrelated modified and untracked work remains in the repository. It was not included in this checkpoint’s change inventory and was preserved.

## Final Git state

- Branch `main`; HEAD unchanged at expected `b56336789caded50052bfc8aa3578505d4df8efd`.
- Index empty; no staging, commit or push.
- Working tree contains this checkpoint’s five source/test files and five records, plus the pre-existing worktree changes and untracked artifacts.

## Human Receipt

- Status: `BLOCKED_HUMAN` — implementation, host builds and full unit regression are complete. Independent native QA listed above is required before 02G.1 acceptance. This does not authorize 02G.2 or 02G.3.
- No UI tests, install, production Photos operation, normal preference mutation, version/build change, stage, commit or push.
