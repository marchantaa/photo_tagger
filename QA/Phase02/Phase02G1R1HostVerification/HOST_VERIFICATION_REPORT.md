# Phase 02G.1R1 — Host Verification (Independent QA)
Date: 2026-12-28. Disposition: **VERIFICATION BLOCKED** (Release build FAILS on a production-source defect; native interactive QA not performed).

## Identity
- HEAD b56336789caded50052bfc8aa3578505d4df8efd, branch main, index empty, version 4 / build 1, bundle devplaceholder.HTFF6JVN.Photo-Tagger.
- Fresh Debug app (not installed): /Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R1V-20261228T141359Z/Build/Products/Debug/Photo Tagger.app — executable mtime 2026-12-28 07:14:16 MST, SHA-256 3738ba924a52345df70de47a90c32082815652e0b94feea15e4b2a3b4b9fb763 (differs from the reported 27f2536a… as permitted; the earlier app is untouched and still has the reported hash/mtime).

## Unit verification (host, unique DerivedData + xcresult, PhotoTaggerTests only, parallel off, bounded 580 s)
- build-for-testing: TEST BUILD SUCCEEDED. test-without-building: TEST EXECUTE SUCCEEDED.
- xcresult: 142 test functions in 21 suites, all Passed; 15 parameterized tests ran 114 runs, so 241 expanded cases passed, 0 failed, 0 skipped. Nothing excluded or modified. UI tests not run.
- Note: Xcode inventory reported 154 identifiers vs 142 executed tests (142 @Test in source); the 12-identifier difference is not reconciled (likely suites/parameter identifiers) — for architect review.
- Logs: Logs/ in this folder; xcresult at /Users/andymarchant/Library/Logs/PhotoTagger-02G1R1V-20261228T141359Z/PhotoTagger-02G1R1V.xcresult.

## Release build — FAIL
- xcodebuild build -configuration Release (unique DerivedData /Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R1V-Release-20261228T141359Z), exit 65.
- Single error: PhotoTaggerApp/TaggerModel.swift:99:23 cannot find type 'NativeQAWriteRecorder' in scope. Line 99 (var recorder: NativeQAWriteRecorder?) in TaggerModel.init is outside the #if DEBUG block, while the type is defined inside #if DEBUG in NativeQA.swift. Debug and unit tests mask this.
- Consequently QA exclusion in a Release binary could not be verified by build output. Source review shows the launch flag, controls, fixtures and most model paths are inside #if DEBUG, but this defect shows the guards are incomplete. Production source was not modified (outside role).

## Not performed
- Tasks D–I native interactive QA (QA isolation observation, D4 recorder checks, D1/D2/D3/D5/D6/D8/D9, width matrix, relaunch, shared shell, screenshots): this session has no macOS GUI-driving/screenshot tooling, and D4 previously caused a real Photos write, so nothing was launched or guessed. No behavior is marked as passing. D7: default 168 confirmed in source (TagWorkspaceLayout.swift previewHeight default 168) and covered by passing unit tests only.
- Release/Debug string inspection for "-nativeTagQA" is inconclusive (short Swift literals are inlined), not used as evidence.

## Defect register
- V-001 (blocking): Release build fails — TaggerModel.swift:99 NativeQAWriteRecorder used outside #if DEBUG. Suggested fix for Codex: move the recorder local inside #if DEBUG.

## Impact
No Photos operations, no app launch, no preference changes, no installs. New files: this folder only (plus DerivedData/Logs under ~/Library). Git index empty; no tracked files changed by me.
