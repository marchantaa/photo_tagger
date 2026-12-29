# Phase 02G.1R5 — Independent Host Verification

Run id: `02G1R5HV-20261229T034355Z` (2026-12-28 MST). Verification only: no source, test, version, staging, install, launch or Photos operation.

## Repository identity
- /Users/andymarchant/Documents/Phototagger, branch main, HEAD b56336789caded50052bfc8aa3578505d4df8efd, version/build 4/1. Git index empty before and after (36 pre-existing worktree entries preserved; default.profraw present).
- Result bundle and logs: ~/Library/Logs/PhotoTagger-02G1R5HV-20261229T034355Z/ (copies in Logs/ here). Unique DerivedData: ~/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R5HV-20261229T034355Z/{Debug,Release,UnitTests}. No /private/tmp DerivedData.

## V-004 — inventory reconciliation: RESOLVED (no tests lost)
The R5 "159" is a reporting artifact of the Xcode MCP RunSomeTests summary, not a different count basis of the same kind as R4's 256. Evidence:
- Source: 152 `@Test` declarations across 14 test files (R4: 151). 21 suites.
- R5 MCP summary file lists "Total Results: 159" = 152 unique identifiers + 7 extra rows, all from one parameterized function (`FilterDraftConversionTests/exactRoundTrip(_:)`, 8 rows). Every other parameterized function appears once. It is a per-identifier row list that expanded only one function; 159 is neither a function count nor an expanded count.
- True expanded count from xcresult trees (Test Case nodes + Arguments children): R4 bundle 151 functions, 16 parameterized, 121 runs → 151−16+121 = **256**. This run: 152 functions, 17 parameterized, 126 runs → 152−17+126 = **261**. Delta +5 = the new 5-case `overflowPresentationTracksSelectionTransitions(_:)`. Other 16 parameterized functions are unchanged (121 runs).
- Configured: scheme/test plan 164 enabled = 152 unit + 12 UI (per R5 report; this run selected only PhotoTaggerTests via -only-testing). Discovered/executed/passed: 152/261/261. Skipped 0, not run 0, omitted 0.
- The earlier 3 failed cases in R5's first run (escaped interpolation typo) were already fixed by the R5 rerun; the R5 rerun bundle itself reports 152 passed / 0 failed.
- No test or expectation was changed.

## Full unit results (PhotoTaggerTests only, parallel off, no UI tests)
build-for-testing exit 0; test-without-building exit 0. Console: "Test run with 152 tests in 21 suites passed". xcresult: Passed, 152 functions, 21 suites, 152 passed / 0 failed / 0 skipped / 0 expected failures; 261 expanded cases, 261 passed (126 argument runs all Passed). Intentionally excluded: 12 Photo TaggerUITests identifiers (not executed).

## Builds
| Config | Exit | Errors | Warnings |
| --- | ---: | ---: | --- |
| Debug (`xcodebuild build -project Phototagger.xcodeproj -scheme 'Photo Tagger' -configuration Debug -destination 'platform=macOS' -derivedDataPath …/Debug`) | 0 | 0 | 1 benign: appintentsmetadataprocessor "Metadata extraction skipped, no AppIntents.framework dependency" |
| Release (same with -configuration Release …/Release) | 0 | 0 | same 1 benign |
No sandbox macro-plugin failure occurred (host execution).

## Release QA exclusion
- Source: NativeQA.swift types wholly inside `#if DEBUG` (lines 7–31 apart from the always-compiled AppIsolationMode region 31–53; 53–191, 193–456 Debug-only). PhotoTaggerApp.swift QA activation, NativeQACommands, controls window, frame name, layout probe all in `#if DEBUG`. TaggerModel QA properties and recorder inside `#if DEBUG`.
- Release executable strings (grep -c): nativeTagQA 0, qaFixture 0, NativeQAControls 0, WriteRecorder 0, "Synthetic Tag fixture" 0, "Show Isolated QA Controls" 0, "Workspace content width" 0, NativeQALaunch 0.
- Release symbols (nm -a | swift demangle): NativeQALaunch, NativeQAFixture, NativeQAControlsView, NativeQAWriteRecorder, NativeQAWidthPlanner, NativeQALayoutProbe, showNativeQAControls all 0. The 10 generic "NativeQA" matches are only the object/source filename (NativeQA.o/.swift) and coverage-profile names for `AppIsolationMode.isEnabled/preferences`, which is the non-QA, always-compiled isolation helper.
- Positive control: Debug dylib has 2184 NativeQA symbol matches and the `nativeTagQA` string.
- Release was not launched.
- **V-003 preserved/deferred:** 34 `UITestPhotosScripting` symbols and `-uiTesting` remain compiled in Release. Not modified.

## Verified Debug application (this run's fresh build)
- Path: /Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R5HV-20261229T034355Z/Debug/Build/Products/Debug/Photo Tagger.app
- Build time: 2026-12-28 20:44:10 MST (launcher), 20:44:09 (dylib); Info.plist 20:44:01.
- Bundle id devplaceholder.HTFF6JVN.Photo-Tagger; version 4 build 1.
- Launcher SHA-256: 661cdfcc02a4cfbca8f4f23e76f12196627d10e0839139a50c5fd453a2c26a07
- Debug dylib SHA-256: ec8e595861a81335336b035625ae92403a05cf512bd1c753dd8a601221a2c8c0
- Info.plist SHA-256: e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21
- Release executable (not for QA): d2b728f1736654648a9dac92340cf4ad44acc4c71a9e343a08e5e8fe37a6f617
- Note: R5's Xcode-built app (default DerivedData …/Phototagger-bctapibryioppvcbtmbvcbmcvkig/…/Debug) has launcher 08ac48f6…76dc9 and dylib 8c505bb5…9de9; Info.plist hash is identical. Launcher/dylib hashes differ from this run's because the build path is embedded; same source/HEAD. Gemini should use ONE of them consistently; this run's unique-path app is the one verified here.
- Isolated QA launch (not executed): `open -n "/Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R5HV-20261229T034355Z/Debug/Build/Products/Debug/Photo Tagger.app" --args -nativeTagQA -qaFixture sixMixed`
- Not installed.

## Remaining native verification (Gemini)
Overflow badge visibility after: (1) fresh isolated launch, (2) Reset Workspace Layout, (3) Density S/M/L, (4) fixture changes (none, one, mixed, unavailable, multi-digit overflow), (5) continuous resizing, (6) Light/Dark, (7) workspace navigation and return, (8) isolated relaunch, (9) repeated reset/resize sequences; preserve accounting, placeholders, containment and drawer safety. Host builds and unit tests do NOT prove native visual correctness. NQA-10 native root cause remains uncertain (HStack allocation is only a candidate).

## Preserved accepted evidence
Responsive matrix 22/22, width boundaries, rail clamp, pane restoration/persistence/reset, Escape, D4, recorder control, AX isolation, R4 AX naming, six navigation checks: not reopened.

## Risks and limitations
- No runtime/visual verification; Release never launched; UI tests not run.
- Launcher/dylib hashes are path-dependent across DerivedData locations.
- V-003 open (deferred).

## Changed files
This report + Logs/, plus short entries in MD/CURRENT_STATUS.md, MD/IMPLEMENTATION_ROADMAP.md, MD/PHASE_02_CORRECTIVE_FINDINGS.md, handoff.md. No source or test changes.

## Human Receipt
- Status: `BLOCKED_HUMAN` — host gates pass; independent native regression required. No acceptance; 02G.2/02G.3 unauthorized; index empty.
