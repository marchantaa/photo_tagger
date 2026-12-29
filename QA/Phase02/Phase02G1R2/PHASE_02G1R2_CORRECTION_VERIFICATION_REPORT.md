# Phase 02G.1R2 — Release Conditional Compilation Correction

Date: 2026-12-28
Disposition: **HOST VERIFICATION REQUIRED**. V-002 is reconciled. V-001's source correction is made, but the required build and regression gates could not complete in this sandbox. Phase 02G.1 remains on HOLD; this report grants no architectural acceptance and does not authorize 02G.2.

## 1. Executive summary

The confirmed Release compiler defect was a `NativeQAWriteRecorder?` local declared outside the `#if DEBUG` boundary that contains the QA recorder type. The local declaration is now Debug-only in `PhotoTaggerApp/TaggerModel.swift`. Inspection found no additional conditional-compilation defect requiring a source correction.

Fresh Debug and Release `xcodebuild build` attempts both stopped with exit code 65 after the sandbox Swift plugin server returned a malformed response for `SwiftUIMacros.StateMacro`. The same environment failure appeared in both configurations; therefore neither build validates this correction. Current focused QA and full unit tests were not run. The previous Claude host xcresult remains evidence for its earlier, uncorrected source snapshot only.

V-002 is explained by the test inventory: 154 enabled scheme identifiers consist of 142 unit-test identifiers and 12 UI-test identifiers. The completed host run selected only `PhotoTaggerTests`, which ran all 142 unit functions and 241 expanded cases. Fifteen parameterized functions produced 114 executions. The 12 enabled UI identifiers were not run, consistent with the restriction against automated UI tests.

## 2. Initial repository state

- Repository: `/Users/andymarchant/Documents/Phototagger`
- Branch: `main`
- HEAD: `b56336789caded50052bfc8aa3578505d4df8efd` (expected)
- Version/build: `4/1`
- Git index: empty at initial inspection; no files were staged during this assignment.
- Existing tracked modifications: `MD/ACCEPTANCE_CRITERIA.md`, `MD/AI_HANDOFF.md`, `MD/CURRENT_STATUS.md`, `MD/DESIGN_SPECIFICATION.md`, `MD/IMPLEMENTATION_ROADMAP.md`, `PhotoTaggerApp/ContentViews.swift`, `PhotoTaggerApp/KeywordPanelView.swift`, `PhotoTaggerApp/PhotoTaggerApp.swift`, `PhotoTaggerApp/TaggerModel.swift`, `QA/PHASE_01_FINAL_ACCEPTANCE.md`, and `handoff.md`.
- Existing untracked material included `.agents/`, `Design/Phase02/`, Phase 02 source/tests and QA reports, Phase 01 screenshots and archives, and `scripts/project-status/`. These artifacts were preserved.

## 3. V-001 root cause and correction

Claude's host report recorded `TaggerModel.swift:99:23: cannot find type 'NativeQAWriteRecorder' in scope` during Release compilation. `NativeQAWriteRecorder` is defined inside `#if DEBUG` in `NativeQA.swift`; `TaggerModel.init` had declared its local optional outside any conditional block.

The exact source change was to place this local inside a Debug guard:

```swift
#if DEBUG
var recorder: NativeQAWriteRecorder?
#endif
```

All assignments and uses of the local were already inside the existing Debug block. Debug QA initialization behavior is unchanged. Release still initializes normal preferences and chooses the existing live Photos service fallback. Existing explicit `-uiTesting YES` handling remains unchanged.

**V-001 disposition:** source defect corrected; acceptance criteria not met yet. The Release and Debug builds, focused QA tests, full unit regression and binary exclusion evidence must pass on the host before V-001 can be closed.

## 4. Conditional-compilation audit

The focused audit covered the launch parser and arguments, fixture generation, synthetic service routing, QA utility window, preference isolation, recorder controls, initialization errors and service fallback.

- `NativeQA.swift`: `NativeQALaunch`, fixture/outcome/event types, recorder, and `NativeQAControlsView` are within `#if DEBUG`. `AppIsolationMode` keeps the native QA preference suite lookup inside a Debug block and returns standard defaults otherwise.
- `PhotoTaggerApp.swift`: QA appearance setup, utility-window storage, QA window title, frame-name changes and control-window creation are in Debug blocks. Release uses the standard app appearance store, standard frame name and no QA control window.
- `TaggerModel.swift`: stored QA state, argument parsing, fixtures/thumbnails, fixture selection, recorder operations, synthetic service routing and the recorder local are Debug-only. Its non-Debug branches retain the normal Photos and library behavior. When QA recorder/preferences initialization fails in Debug, QA remains active but inert and does not fall through to live Photos services.
- `NativeQATests.swift`: the complete test file is Debug-only.

No further source changes were needed. This source audit is not a substitute for a successful Release build or binary inspection.

## 5. V-002 test-inventory reconciliation

Evidence used: the shared `Photo Tagger` scheme, Xcode `GetTestList` output for the active auto-created `Photo Tagger` test plan, test declarations under `PhotoTaggerTests/`, and Claude's completed xcresult summary at `~/Library/Logs/PhotoTagger-02G1R1V-20261228T141359Z/PhotoTagger-02G1R1V.xcresult` (exported summary: `QA/Phase02/Phase02G1R1HostVerification/Logs/xcresult-summary.json`).

| Inventory layer | Count | Evidence and meaning |
| --- | ---: | --- |
| Configured/enabled identifiers | 154 | Xcode `GetTestList`: 154 enabled, 0 disabled across both test targets in the shared scheme. |
| Unit identifiers / discovered unit functions | 142 | All entries for `PhotoTaggerTests`; matches the host xcresult's 142 passed test functions and the unit source declarations. |
| Enabled UI identifiers | 12 | Entries for `Photo TaggerUITests` in the scheme/test discovery list. They were not selected by the host unit-only command and were not executed. |
| Parameterized unit functions | 15 | xcresult `statistics`: 15 tests with dynamic parameters. |
| Parameterized executions | 114 | xcresult reports 114 test runs across those 15 functions. |
| Expanded unit cases passed | 241 | 127 non-parameterized functions + 114 parameterized executions; xcresult reports 241 passed. |
| Failures / skips | 0 / 0 | xcresult summary reports zero failures and zero skipped tests. |

Thus `154 = 142 unit + 12 UI` at the identifier/function layer. The `PhotoTaggerTests`-only host run covered all 142 unit functions. The 12 UI identifiers are enabled in the scheme but intentionally unexecuted under this assignment's restriction. Parameterized executions increase the expanded unit-case total to 241. No stale or duplicate identifier, missing unit function, or unexecuted unit identifier is established by the available evidence. No test declarations, expectations, scheme membership or test-plan configuration were changed.

**V-002 disposition:** reconciled by evidence. UI identifiers remain configured and intentionally unrun; the full scheme's 154 count must not be described as a unit-only count.

## 6. Verification results

Build attempts used unique DerivedData under writable `$TMPDIR` (not `/private/tmp`) and unique logs:

`/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-02G1R2-20261228T142102Z/`

- Fresh Debug build: **BLOCKED**, exit 65. The Swift compiler reported malformed `SwiftUIMacros.StateMacro` plugin responses. No Debug pass is claimed.
- Fresh Release build: **BLOCKED**, exit 65. The same sandbox plugin failure prevented the build from completing. The build did not establish V-001 resolution.
- Full `PhotoTaggerTests` unit verification: **not run** in this assignment because both compile attempts hit the known macro failure. The prior host result (142 functions / 241 cases) is recorded above as historical evidence and does not verify the corrected source.
- Focused `NativeQATests`: **not run** against this source correction for the same reason.
- Automated UI tests: **not run**.
- Interactive/native QA, Photos operations, installation and signing/security changes: **not performed**.

The build logs are `logs/debug-build.log` and `logs/release-build.log` in the run directory above. Both show SwiftUI macro service failures; they are environmental build failures, not test failures.

## 7. Release QA exclusion evidence

Source review establishes Debug-only boundaries around the native QA activation parser, synthetic fixture/control UI, recorder and QA-only model routing. The Release source path selects standard preferences, normal window configuration and live Photos service routing. Claude's prior report also found these source boundaries, but the defect in this report's scope demonstrated that source review alone cannot certify a Release binary.

No successful Release binary was produced in this sandbox, so binary/symbol exclusion is **not established**. The string `-nativeTagQA` is not used as evidence; Claude showed that this literal can be inlined or absent in Debug as well. Host verification should combine source guard review with the successful Release build, then inspect the executable's symbol table and distinctive QA-only strings/control labels. Do not launch Release against Photos.

## 8. Changed files and protected behavior

Source changed: `PhotoTaggerApp/TaggerModel.swift` only. Its recorder local gained the `#if DEBUG` boundary. No other QA conditional, service, fixture, preference, recorder, UI, D1–D9 correction, test, scheme, plan, security setting, version or build number was changed.

Documentation changed: `MD/PHASE_02_CORRECTIVE_FINDINGS.md`, `MD/CURRENT_STATUS.md`, `MD/IMPLEMENTATION_ROADMAP.md`, and root `handoff.md`; this uniquely named report was added. The Product Decision Register was not changed because this correction introduces no product or architecture decision.

Protected D1–D9 behavior remains unchanged by the one-line source correction. Since current builds and tests did not complete, this is a scope assessment from the diff, not fresh regression evidence.

## 9. Exact host verification commands

Run from a normal host Terminal outside the coding-assistant sandbox. These commands use the existing scheme and test plan, unique DerivedData/log/result paths, and only the unit-test target. They do not select UI tests, change security settings, install the app, or launch Release.

```sh
cd /Users/andymarchant/Documents/Phototagger
set -o pipefail
qa_run_id="02G1R2-$(date -u +%Y%m%dT%H%M%SZ)"
qa_root="$HOME/Library/Developer/Xcode/DerivedData/PhotoTagger-$qa_run_id"
qa_logs="$HOME/Library/Logs/PhotoTagger-$qa_run_id"
mkdir -p "$qa_logs"

xcodebuild build -project Phototagger.xcodeproj -scheme 'Photo Tagger' \
  -configuration Debug -destination 'platform=macOS' \
  -derivedDataPath "$qa_root/Debug" 2>&1 | tee "$qa_logs/debug-build.log"
xcodebuild build -project Phototagger.xcodeproj -scheme 'Photo Tagger' \
  -configuration Release -destination 'platform=macOS' \
  -derivedDataPath "$qa_root/Release" 2>&1 | tee "$qa_logs/release-build.log"

xcodebuild build-for-testing -project Phototagger.xcodeproj -scheme 'Photo Tagger' \
  -testPlan 'Photo Tagger' -destination 'platform=macOS' \
  -only-testing:PhotoTaggerTests -parallel-testing-enabled NO \
  -derivedDataPath "$qa_root/UnitTests" 2>&1 | tee "$qa_logs/build-for-testing.log"
xcodebuild test-without-building -project Phototagger.xcodeproj -scheme 'Photo Tagger' \
  -testPlan 'Photo Tagger' -destination 'platform=macOS' \
  -only-testing:PhotoTaggerTests -parallel-testing-enabled NO \
  -derivedDataPath "$qa_root/UnitTests" \
  -resultBundlePath "$qa_logs/PhotoTagger-02G1R2-UnitTests.xcresult" \
  2>&1 | tee "$qa_logs/test-without-building.log"

xcodebuild test -project Phototagger.xcodeproj -scheme 'Photo Tagger' \
  -testPlan 'Photo Tagger' -destination 'platform=macOS' \
  -only-testing:PhotoTaggerTests/NativeQATests -parallel-testing-enabled NO \
  -derivedDataPath "$qa_root/FocusedQA" \
  -resultBundlePath "$qa_logs/PhotoTagger-02G1R2-FocusedQA.xcresult" \
  2>&1 | tee "$qa_logs/focused-qa-tests.log"
```

If the host reports a real source/compiler error rather than the sandbox macro service failure, resolve only directly necessary compile guard defects and record each change. If these gates pass, inspect the successful Release executable without launching it, then report the xcresult counts and keep all 12 UI tests unrun. Do not stage or commit.

## 10. Remaining blockers and disposition

- V-001 awaits successful host Debug and Release builds, focused QA tests, full unit verification and Release binary exclusion evidence.
- Independent native QA remains mandatory for Phase 02G.1 acceptance and was not authorized in this assignment.
- V-002 is resolved as above.
- Final Git index remains empty; existing worktree changes and untracked artifacts remain preserved.

**PHASE 02G.1R2 — HOST VERIFICATION REQUIRED**
