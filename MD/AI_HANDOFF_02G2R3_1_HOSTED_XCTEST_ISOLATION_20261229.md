# Photo Tagger — Phase 02G.2R3.1 Hosted XCTest Isolation Handoff

**Date:** 2026-12-29  
**Repository:** `/Users/andymarchant/Documents/Phototagger`  
**Branch / HEAD:** `main` / `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`  
**Configured version/build:** `4 / 1`  
**Scope:** V-HV2-01 hosted XCTest isolation only  
**Status:** `READY_TO_COMMIT` for this authorized correction; no commit or push performed.

## Authorization and preserved history

ChatGPT adjudicated Phase 02G.2R3.0C as PASS WITH DEFERRAL for provisional engineering control and authorized corrective implementation exclusively for V-HV2-01. The original BLOCKED diagnostic remains historical evidence in `MD/AI_HANDOFF_02G2R3_NEXT_AI_20261229.md` and `QA/Phase02/Phase02G2R3Preflight/PHASE_02G2R3_ENGINEERING_PREFLIGHT.md`; neither was edited. The controlled write probe and preflight report remain untouched.

## Implementation

- Added one cached `AppExecutionMode.current` decision in `PhotoTaggerApp/NativeQA.swift`. It checks `XCTestConfigurationFilePath` and `XCTestBundlePath` by presence, including empty marker values, then evaluates explicit UI test and Debug Native QA launch modes. A normal Debug or Release launch resolves to production mode.
- Shared that mode with appearance initialization and `AppDelegate` model construction. Hosted XCTest startup automatically selects the existing in-memory UI test model and scripting fakes before any production Photos service selection.
- Preserved explicitly injected Native QA fixtures in hosted unit tests while keeping the hosted app startup isolated.
- Removed the `badLibraryPath` test fixture's call into `PhotosLibraryReader`; it now returns the coded `HOSTED_XCTEST_ISOLATION:LIBRARY_ACCESS_REJECTED` diagnostic.
- Added focused detection, injected-mode, isolated model/service, production routing, and fail-closed diagnostic coverage in `PhotoTaggerTests/NativeQATests.swift`.
- No shared scheme change or additional production file was needed.

## Verification

Xcode per-file diagnostics: no issues in the four authorized files.

Focused isolation run: **4 passed, 0 failed**:

- `NativeQATests/executionModeDetectsHostedXCTestAndCanBeInjectedWithoutGlobalEnvironmentChanges()`
- `NativeQATests/hostedExecutionModeRoutesModelToDeterministicIsolatedServices()`
- `NativeQATests/hostedFailureFixtureReturnsIsolationDiagnosticWithoutOpeningLibrary()`
- `NativeQATests/productionExecutionModeKeepsLiveServiceRoutingAvailable()`

The hosted app process itself reported `.hostedXCTest` during that run. Retained regression run: **1 passed, 0 failed** — `NativeQATests/isolatedModelRefreshAndIntentionalActivationUseSyntheticServices()`.

Xcode result bundles:

- Focused isolation: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/4F6E3CF2-A641-4757-80BF-9644C879BFFA/RunSomeTests/Test-Photo Tagger-2026.12.29_00-57-41--0700.xcresult`
- Hosted regression: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/4F6E3CF2-A641-4757-80BF-9644C879BFFA/RunSomeTests/Test-Photo Tagger-2026.12.29_00-57-48--0700.xcresult`

An initial combined run found that the automatic host fallback overrode an explicitly injected Native QA fixture. The constructor precedence was corrected, and both final runs above passed. No full unit suite, UI tests, app launch outside the hosted test runner, separate Debug/Release build, commit, or push was performed. The previously known hosted UI launch failure remains deferred evidence.

## Repository control record

Before implementation, branch/HEAD were `main` / `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`. The complete porcelain v2 baseline was captured at `/private/tmp/phototagger-02g2r3-baseline-status.txt` (5,023 entries, including 5,009 untracked paths). The post-test status was captured at `/private/tmp/phototagger-02g2r3-posttest-status.txt` before this handoff was created. The untracked path inventory matched exactly; the two additional tracked status entries were the authorized new edits to `NativeQA.swift` and `PhotoTaggerApp.swift`.

- Baseline and post-test index SHA-256: `3968f145fe9aa75f4bf6818342c609fd5899f8b29527e5f2e5041303cd02c9dc`
- Baseline and post-test staged-diff SHA-256: `e9207c458d5659690442b4bbcc34d1960d2f6bf2c539d505d9058c695a0a05ed`
- Baseline unstaged tracked-diff SHA-256: `bd845bfc906b44c93d271da8e043de871e35ed7f4b0f37ea3146ad705a97fc8a`
- Post-test unstaged tracked-diff SHA-256, before this handoff: `79760d4b306afd89bae794496e969067a0aef613852b600e0bd130a08e46f690`

The existing staged preflight addition remains staged as found; no staging, unstaging, reset, cleanup, or normalization was performed. Existing edits in `TaggerModel.swift` and `NativeQATests.swift`, as well as all other tracked and untracked work, were preserved.

## Remaining boundaries

This authorization covered V-HV2-01 only. New Keyword selection integrity (H-1), Tag drawer lifecycle (O-1), native visual/accessibility acceptance, the known hosted UI launch failure, and broader Phase 02G.2 architectural acceptance remain outside this correction and unaccepted. No production Photos boundary counters were added; isolation is enforced by the cached host mode and the model's deterministic in-memory routing.

## Human Receipt

- Status: `READY_TO_COMMIT` — the authorized V-HV2-01 correction and focused hosted verification are complete. The index and staged diff stayed unchanged; no commit or push occurred. Preserve this limited scope and retained historical BLOCKED evidence. A separate human/Claude QA gate remains appropriate before broader Phase 02G.2 acceptance.
