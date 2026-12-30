# Photo Tagger — Phase 02G.2R3 Handoff

**Date:** 2026-12-29  
**Repository:** `/Users/andymarchant/Documents/Phototagger`  
**Branch / HEAD:** `main` / `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`  
**Configured version/build:** `4 / 1`  
**Current priority:** Resolve the engineering-control and hosted-test-isolation blockers before authorizing R3 source corrections. Phase 02G.2 is implemented but not accepted.

## Goal and current decision

Correct three Phase 02G.2 issues within the approved scope: hosted XCTest isolation, New Keyword selection integrity, and transient Tag drawer reset. No corrective source implementation is authorized yet. The 02G.2R3 engineering preflight proposed a corrective plan; the 02G.2R3.0C controlled write diagnostic created one authorized probe and ended **BLOCKED — insufficient evidence** because the full baseline untracked-path inventory was not retained for path-by-path comparison. The probe remains in place.

## Project and design responsibilities

Photo Tagger is the project in this repository. Keep implementation within the currently authorized phase and preserve existing behavior and previous handoffs.

Cougar Central is a separate project. Its established approved design remains the design authority; implementation must stay within its authorized scope. Codex performs scripted QA. Manual acceptance gates require supporting evidence and cannot be marked passed without it. A successful build is not release approval. Do not infer further Cougar Central role assignments from this repository.

## Authoritative files and evidence

- `QA/Phase02/Phase02G2R3Preflight/PHASE_02G2R3_ENGINEERING_PREFLIGHT.md` — investigation and proposed R3 correction plan.
- `QA/Phase02/Phase02G2R3Preflight/CONTROLLED_WRITE_PROBE_20261229.txt` — authorized diagnostic file; preserve pending separate cleanup authorization.
- `QA/Phase02/PHASE_02G2_IMPLEMENTATION_REPORT_20261228.md` — implemented 02G.2 scope and historical host verification evidence.
- `QA/Phase02/Phase02G2R2HostVerification/Independent_ClaudeHV_20261229/PHASE_02G2R2_INDEPENDENT_HOST_VERIFICATION_REPORT.md` — independent R2 host review.
- `MD/AI_HANDOFF_02G2R2_HV2_RECONCILIATION_20261229.md` — prior investigation context.
- `Phototagger.xcodeproj/project.xcproj` — configured marketing version/build; `Phototagger.xcodeproj/xcshareddata/xcschemes/Photo Tagger.xcscheme` — shared app-hosted test scheme.
- Relevant source: `PhotoTaggerApp/NativeQA.swift`, `PhotoTaggerApp/PhotoTaggerApp.swift`, `PhotoTaggerApp/TaggerModel.swift`, `PhotoTaggerApp/TagWorkspaceView.swift`, `PhotoTaggerApp/KeywordPanelView.swift`, `PhotoTaggerApp/ContentViews.swift`, `PhotoTaggerApp/TagWorkspaceLayout.swift`.
- Relevant tests: `PhotoTaggerTests/NativeQATests.swift`, `PhotoTaggerTests/KeywordPresentationTests.swift`, `PhotoTaggerTests/TagWorkspaceLayoutTests.swift`.

## Implemented versus proposed

**Implemented:** Phase 02G.2 keyword presentation and adaptive toolbar changes are present in the working tree and documented in the implementation report. The report records Debug and Release build passes and 267 expanded unit cases passed for that checkpoint. These are historical 02G.2 results, not verification of an R3 correction.

**Proposed, not implemented:** centralized fail-closed hosted-test isolation; immutable New Keyword asset-ID capture at presentation, explicit acknowledgment before recapture, final ID validation at the serialized model boundary, and a separate vocabulary-only create-without-apply operation; transient drawer reset on leaving Tag. Preserve exact-string keyword identity, saved pane preferences, and existing modal protections.

No source or test files were changed in this session. The current R3 marker contract is unverified: retained evidence does not establish that `XCTestConfigurationFilePath` is present in the supported hosted runner and absent during ordinary production launch. Do not launch an unisolated hosted test or production app to answer this.

## This session: write diagnostic and Git state

At baseline (2026-12-29 07:44:23Z), branch and HEAD matched above; index SHA-256 was `3968f145fe9aa75f4bf6818342c609fd5899f8b29527e5f2e5041303cd02c9dc`; staged-diff SHA-256 was `e9207c458d5659690442b4bbcc34d1960d2f6bf2c539d505d9058c695a0a05ed`; unstaged tracked-diff SHA-256 was `bd845bfc906b44c93d271da8e043de871e35ed7f4b0f37ea3146ad705a97fc8a`. The preflight report was already `AM`, as expected.

The authorized probe was created once with exclusive-create semantics and exact requested payload. Immediate, roughly 30-second, and roughly 120-second checks kept HEAD and all three hashes unchanged; the preflight report stayed `AM`; the probe stayed untracked with exact contents. Status count increased by one and the probe was observed as the only additional untracked path. The baseline recorded untracked count and an inventory fingerprint but not the full path list, so it cannot prove every old path was unchanged. Therefore classify **BLOCKED**, not PASS. The index hash is unchanged from the previous 0B report; this does not establish the historical cause of auto-staging or guarantee future write safety.

## Acceptance criteria and manual checks pending

Before any R3 hosted test execution, establish a fail-closed host marker contract and prove fake services are injected before model construction. Verify zero production Photos, SQLite, AppleScript, album, and metadata service construction/access with boundary counters. Ambiguous marker states must fail closed.

For New Keyword, capture immutable selected asset IDs when the modal opens; changed selection must retain the draft and block submission until explicit acknowledgment recaptures IDs. Validate final IDs after serialized model acquisition and before persistence or metadata mutation. Vocabulary-only creation must remain independent and make no metadata calls.

When leaving Tag, clear only transient drawer presentation; retain saved pane preferences and existing modal protections.

Manual native visual, keyboard, accessibility, and drawer acceptance remain pending. Do not mark them passed without evidence. A successful build or unit test pass is not architectural acceptance or release approval.

## Constraints and known risks

- No commits or pushes automatically. Preserve existing staged, modified, and untracked work. Do not stage, unstage, reset, delete, or normalize the index.
- No production Photos access, unisolated hosted tests, process termination, settings changes, or Phase 02G.3 work.
- Treat prior R2 build/test artifacts as historical; they do not represent future R3 source.
- Git index behavior was previously anomalous; available evidence does not identify the staging actor. Do not infer a cause.
- Do not delete the probe without separate authorization.
- If an Xcode sandbox build later fails solely on signing certificate `P7AXYM293A` or `swift-plugin-server`/`StateMacro`, document it under Verification and defer the final build/test gate to the host fallback. Do not use `-derivedDataPath /private/tmp/...` for `xcodebuild`.

## Uncommitted work

The worktree is extensively dirty. It includes modified Phase 02G.2 Swift sources/tests and relay documents, the preflight report staged as an addition with unstaged corrections (`AM`), the controlled probe, this newly created untracked handoff, prior handoffs, and many QA screenshots, archives, logs, and artifacts. Preserve all of it. Current branch/HEAD remain the expected baseline; no commit or push occurred.

## Prioritized next steps

1. Submit the 0C result for ChatGPT adjudication; keep the probe and all existing work untouched.
2. If authorized, obtain a baseline that retains the complete porcelain/path inventory and repeat only the needed controlled verification; do not clean up the current probe without separate authorization.
3. Obtain explicit authorization for R3 source implementation and settle the hosted marker contract before running hosted tests.
4. Implement the centralized isolation boundary first, then ID-safe New Keyword behavior and the transient drawer reset in the proposed file scope.
5. Add focused tests and zero-live-service probes; run only after isolation is established and authorized.
6. Build and perform independent scripted/native QA as authorized; keep manual acceptance gates pending until evidence is reviewed.

## Resume prompt

> Continue Photo Tagger Phase 02G.2R3 in `/Users/andymarchant/Documents/Phototagger`, branch `main`, HEAD `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`, configured v4/build 1. Read this handoff, `AGENTS.md`, and the authoritative R3 preflight. Preserve all dirty work and the untracked controlled-write probe. The 0C diagnostic is BLOCKED for insufficient path-by-path baseline evidence; do not clean it up, stage, or normalize the index. No R3 source implementation is authorized. First obtain ChatGPT adjudication and explicit implementation authorization. Establish hosted XCTest isolation before any hosted run; do not launch an unisolated test or production app or access real Photos. Codex performs scripted QA; manual gates require evidence. A successful build is not release approval. Do not commit or push.
