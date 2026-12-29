# Phase 02G.1R2 — Final Host Verification
Date: 2026-12-28. Run id: `02G1R2HV-20261228T142707Z`. No architectural acceptance is granted. Phase 02G.2 remains unauthorized.

## Disposition
Host build and unit gates PASS. **PHASE 02G.1R2 — READY FOR INDEPENDENT NATIVE QA** (native interactive QA not performed here).

## Identity
- Repo /Users/andymarchant/Documents/Phototagger, branch main, HEAD b56336789caded50052bfc8aa3578505d4df8efd, version 4 / build 1, bundle devplaceholder.HTFF6JVN.Photo-Tagger.
- Git index empty before and after. Worktree: pre-existing modifications and untracked artifacts preserved (see `git status`); only this directory and doc status records were added/edited.
- Xcode 27.3 (27C47).

## V-001 source verification (no source modified)
TaggerModel.swift lines 99–101: `#if DEBUG var recorder: NativeQAWriteRecorder? #endif`. Remaining references (assignment line 121, 136) are inside Debug blocks (112–127, 135–148). Stored recorder/fixture/error state (66–73) is Debug-only; NativeQALaunch, fixtures, recorder and NativeQAControlsView in NativeQA.swift are wholly inside `#if DEBUG`. Only `AppIsolationMode` is compiled in Release, and its QA branch is Debug-guarded. **Closed at compile level: Release builds with no errors.**

## V-002
Accepted reconciliation unchanged: 154 = 142 unit + 12 UI identifiers. Not reopened; this run's counts agree (below).

## Builds (native host, unique DerivedData ~/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R2HV-20261228T142707Z/{Debug,Release,UnitTests}, no /private/tmp)
| Config | Command | Exit | Errors | Warnings |
| --- | --- | ---: | ---: | --- |
| Debug | xcodebuild build -project Phototagger.xcodeproj -scheme 'Photo Tagger' -configuration Debug -destination 'platform=macOS' -derivedDataPath …/Debug | 0 | 0 | 1 (appintentsmetadataprocessor: metadata extraction skipped, no AppIntents dependency — benign) |
| Release | same, -configuration Release …/Release | 0 | 0 | same 1 benign |

- Debug app: /Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R2HV-20261228T142707Z/Debug/Build/Products/Debug/Photo Tagger.app
  - Contents/MacOS/Photo Tagger mtime 2026-12-28 07:27:21 MST, SHA-256 dd8c50f389a7f7bada61319ec332f77472276efad276525970c0255ad8ffcdbf (small stub launcher).
  - Contents/MacOS/Photo Tagger.debug.dylib (holds the app code) mtime 07:27:21, SHA-256 069fb0fa8f89fbfb8f1acedd09dd00823505d3fcf40cdb64df52dd8e470638c1.
  - Version 4 / build 1, bundle devplaceholder.HTFF6JVN.Photo-Tagger.
- Release app: /Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R2HV-20261228T142707Z/Release/Build/Products/Release/Photo Tagger.app — executable mtime 2026-12-28 07:27:42 MST, SHA-256 2d3a2a02c4d831b9b7862236eaacbec9b6c6b808d05fd576531cf72660b4dd34, 4 / 1, same bundle id. Not installed or launched.

## Unit regression (PhotoTaggerTests only, parallel off, no UI tests)
- build-for-testing exit 0 (TEST BUILD SUCCEEDED); test-without-building exit 0 (TEST EXECUTE SUCCEEDED).
- xcresult (xcresulttool summary + tests tree): result Passed; 142 test functions, 21 suites, 142 passed / 0 failed / 0 skipped; 15 parameterized tests = 114 runs → 127 + 114 = 241 expanded cases. Swift Testing console: "Test run with 142 tests in 21 suites passed".
- Includes "Native QA infrastructure" suite (9 tests) and "Tag workspace responsive layout" suite (14 tests); all passed. No tests excluded or modified.
- Nothing differs from the expected inventory. Note: the xcresult records 241 only through the 114-run parameter statistic; the summary's totalTestCount is 142.
- Result bundle: ~/Library/Logs/PhotoTagger-02G1R2HV-20261228T142707Z/PhotoTagger-02G1R2HV-UnitTests.xcresult. The separate focused NativeQATests run from Codex's command list was not repeated: those 9 tests are already inside the full run above.

## Release QA exclusion
Evidence: (1) conditional-compilation inspection above; (2) Release build success (the Release compiler would have rejected any unguarded QA type reference, which is exactly the V-001 failure mode); (3) symbol inspection with `nm | swift demangle` and `strings -a` on the Release executable versus Debug dylib:
| Pattern | Release symbols/strings | Debug symbols/strings |
| --- | --- | --- |
| NativeQALaunch / NativeQAFixture / NativeQAControls / WriteRecorder | 0 / 0 | 58–164 / 1–3 |
| "Synthetic" (fixture control text), "-nativeTagQA", recorder-reset label | 0 / 0 (no QA/recorder/synthetic strings) | present |
| "NativeQA" | 4 symbols, all coverage-profile counters for `AppIsolationMode.isEnabled`/`preferences` getters in NativeQA.swift — intentionally compiled in Release, with the QA branch guarded | 507 |
Verified excluded from Release: native QA activation parsing, fixtures/synthetic controls, QA utility window, attempted-write recorder and its controls. Release has no PhotoTaggerApp-side NativeQA window code (PhotoTaggerApp.swift guards are Debug-only per source).
Remaining uncertainty: `UITestPhotosScripting` (17 symbols) remains in Release. This is the pre-existing `-uiTesting` in-memory fake path, not native QA, and is outside what this checkpoint asked to exclude; flag for architect awareness. Release was never launched, so runtime behavior is unobserved. The Debug-only synthetic routing was verified by source guards + absence of QA symbols, not by execution.

## Native QA handoff — use this exact Debug build
- App: /Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R2HV-20261228T142707Z/Debug/Build/Products/Debug/Photo Tagger.app (do not rebuild or move it, or re-verify the hashes).
- Hashes/timestamps/version above; repo HEAD b563367…, branch main, dirty worktree with empty index.
- Launch (isolated): run the executable with `-nativeTagQA`, optionally `-qaFixture <kind>` and `-qaOutcome <kind>` (see NativeQALaunch in NativeQA.swift; fixture kinds: none, oneApplied, sixApplied, sixMixed default). Example: `open -n "<app>" --args -nativeTagQA -qaFixture sixMixed`. Confirm the "ISOLATED NATIVE QA" indicator before any interaction; if it is absent, stop.
- Fixtures: the QA utility window's "Synthetic Tag fixture" picker switches fixtures; fixtures are in-memory and use library path /synthetic/PhotoTagger-NativeQA.photoslibrary.
- Recorder: the utility window shows the attempted-write recorder file path; inspect that file for attempted writes and use "Reset attempted-write recorder" between scenarios. No write should reach real Photos.
- Preferences: QA uses defaults suite `PhotoTagger.NativeQA` only; normal app preferences must be unchanged (verify before and after with `defaults read` for the standard domain).
- Evidence: logs and result bundle in ~/Library/Logs/PhotoTagger-02G1R2HV-20261228T142707Z and copies in Logs/ here.
- Tooling: this session still has no macOS GUI-driving or screenshot capability (no change). Nothing native was verified.

## Impact
No app launch, install, Photos operation, preference change, UI test, security-setting change, version change, staging or commit. New files: this directory; DerivedData and log directories under ~/Library; scratch /tmp/qa_id_phototagger.txt.
