# AI Handoff — Photo Tagger, Phase 02G.2R2 HV2 reconciliation (2026-12-29)

New file. Preserved unchanged: `handoff.md` (a status block was prepended this session), `MD/AI_HANDOFF.md`, `MD/AI_HANDOFF_02G2R2_HOST_VERIFICATION_20261229.md`, `MD/AI_HANDOFF_D8_DIAGNOSTIC.md`, and the original HV2 report. Where this file and the earlier 02G2R2 handoff disagree on artifact identity, this file wins (the earlier artifact is superseded).

## Project, goal, priority
- **Project:** Photo Tagger, a macOS SwiftUI app that tags Apple Photos keywords. Repo `/Users/andymarchant/Documents/Phototagger`.
- **Phase goal:** 02G.2R2, a workspace-level modal safety barrier for the Tag view "New Keyword" popover (F-R1-1), with drawer coordination.
- **Current priority:** ChatGPT adjudication of the HV2 reconciliation items, then isolated native QA of the clean Debug artifact. Native QA is withheld until then. 02G.3+ is unauthorized; architectural acceptance is not granted.
- **Cougar Central:** a separate project (`~/Documents/Cougar Central`, referenced only by `scripts/project-status/project_status.py`). This repo has no authoritative Cougar Central design, implementation or QA specification (`MD/AI_HANDOFF_D8_DIAGNOSTIC.md` says the same). The only fact established is the user's statement that Codex performs scripted QA there; any other Cougar Central role assignment is unverified, so do not assert one without the user or that project's files. Manual acceptance gates cannot be marked passed without evidence, and a successful build is not release approval.

## Verified identity
- Branch `main`, HEAD `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa` (accepted 02G.1). Version 4, build 1. Git index empty at the end of this session.
- **Authoritative Debug artifact (clean, built, never launched or installed):** `/Users/andymarchant/Library/Developer/Xcode/DerivedData-PT-02G2R2-HV2R-CLEAN-002506/Build/Products/Debug/Photo Tagger.app`
  - Bundle `devplaceholder.HTFF6JVN.Photo-Tagger`, team P7AXYM293A, built 2026-12-29 00:25 MST, no PlugIns.
  - Launcher SHA-256 `6fbc433f337c099ae41d55f21cc24341824641b4c510c068fff92056ea70b27f`
  - `Photo Tagger.debug.dylib` `f8bc9eca69d57ba17ad3123bd2a3b5b1d322ffc69f13ba15399051677bf1a29e`
  - `Info.plist` `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21`
- Launch (direct execution only): `"<app>/Contents/MacOS/Photo Tagger" -nativeTagQA -qaFixture sixMixed -qaOutcome accepted`
- Do NOT use: `DerivedData-PT-02G2R2-HV2-001804` (modified by a hosted test run; test plugin embedded) or the older `/var/folders/...` and `PhotoTagger-02G2-ClaudeHV-20261228` builds. Release artifact, for reference only: `…/DerivedData-PT-02G2R2-HV2-001804/Build/Products/Release/Photo Tagger.app`, launcher `8712c44b…f98c`.

## Authoritative files
- Addendum (this session): `QA/Phase02/Phase02G2R2HostVerification/Independent_ClaudeHV2_20261229/HV2_RECONCILIATION_AND_ARTIFACT_REPORT.md`; logs and unified-log extract in its `Reconciliation/Logs/`. Original: `PHASE_02G2R2_INDEPENDENT_HOST_VERIFICATION_REPORT_HV2.md` and `unit-tests.xcresult` in the same folder.
- Rules/status: `AGENTS.md`, `MD/DEVELOPMENT_RULES.md`, `MD/CURRENT_STATUS.md`, `handoff.md`, `MD/PHASE_02_PRODUCT_DECISION_REGISTER.md` (AD-02-01, AD-02-03), `MD/IMPLEMENTATION_ROADMAP.md`.
- Code: `PhotoTaggerApp/{TaggerModel,TagWorkspaceView,TagWorkspaceLayout,KeywordPanelView,ContentViews,NativeQA,PhotoTaggerApp}.swift`; project config `Phototagger.xcodeproj/project.xcproj`, scheme `xcshareddata/xcschemes/Photo Tagger.xcscheme`.

## Roles and relay rules (Photo Tagger, from project files)
- ChatGPT: architect, adjudicates and grants acceptance. Claude Code: implementation/host verification; may set Status only to `NEEDS_QA` or `BLOCKED_HUMAN`. Codex: may set `NEEDS_CODING`, `READY_TO_COMMIT`, `BLOCKED_HUMAN`. Gemini: independent native QA (per prior handoffs). Update `## Human Receipt` before stopping at `READY_TO_COMMIT`/`BLOCKED_HUMAN`. Never commit or push automatically. Ignore pre-existing `.gitignore` edits for `relay.sh`, `handoff.md`, `run-task.sh`, `*.bak`. Do not use `-derivedDataPath /private/tmp/...`.

## Changes made this session (implemented)
- No production or test source changes. No app launch, install, unit/UI test run, Photos operation or preference mutation.
- Built a fresh Debug app (above); inspected the Release artifact; wrote the addendum; copied evidence into `Reconciliation/Logs/`.
- Prepended a status block to `handoff.md` and `MD/CURRENT_STATUS.md` (both previously modified, uncommitted).
- Unstaged the addendum after something outside this session staged it; index is empty. The staging source is unidentified (Codex/ChatGPT processes are running on the machine).

## Evidence and findings
- **Test host not isolated (V-HV2-01).** `PhotoTaggerTests` has `TEST_HOST` = the app; the scheme and command pass no `-uiTesting`/`-nativeTagQA`. Unified log for host PID 20200 shows a background `Z_1KEYWORDS` SQLite query (real Photos.sqlite read, read-only) plus TCC requests. No osascript process or write evidence; writes prevented only by construction. Same project/scheme config as all earlier hosted runs (`git diff 31cdb6b -- Phototagger.xcodeproj` empty). Historical Photos activity was not investigated.
- **xcresult reconciles:** 165 functions, 22 suites, 274 expanded cases (17 parameterized, 126 argument runs), all passed, 0 failed/skipped/not-run; 165 `@Test` in source; 12 UI tests excluded by `-only-testing`.
- **Release:** zero Native QA launch/fixture/controls/recorder/probe strings; only naming residue (`NativeQA.swift` object reference, `TaggerModel.init` labels, one `Isolated QA:` string reachable only under `-uiTesting`). V-003 deferred to 02G.5.
- **H-1 (selection retarget), class B:** pre-existing. `toggle` re-reads the live selection at write time; `addNewKeyword`/`toggle` identical to baseline; modal does not snapshot or revalidate selection; the poll keeps running behind the modal. If the new selection already has the keyword, it is removed. Requirement "must not silently retarget" is not satisfied.
- **O-1:** R2 moved drawer state into `ContentView.tagPresentation`, so a drawer persists across navigation (baseline cleared it); on return at ≤700 pt it reopens without a focus move. Static analysis only. Saved pane preferences unaffected; no metadata action enabled.
- H-2 (QA window outside barrier) accepted as a QA limitation; H-3 (status summary, appearance selector) side-effect free; H-4 (Go menu dismisses without navigating) accepted.

## Decisions and constraints
- Accepted: H-2, H-4; H-3 acceptable if side-effect free (confirmed statically).
- Do not run hosted `PhotoTaggerTests` again without an isolation mitigation (proposed, not applied: pass `-uiTesting YES` to the host via scheme/test plan arguments, or detect the XCTest host at startup). The scheme TestAction still includes the UI test target un-skipped.
- No real Photos access, no suspended UI tests, no installs, no version changes, no staging/commits/pushes without approval. Native QA must not change fixtures or reset the recorder while a modal is open.
- Old isolated instance PID 14124 (started 2026-12-28 22:57:48, `PhotoTagger-02G2-ClaudeHV-20261228` build) was still running. It shares the bundle id, `PhotoTagger.NativeQA` defaults suite and `$TMPDIR/PhotoTagger-NativeQA/keyword-write-events.jsonl` recorder with the clean artifact. Quitting it needs separate authorization; do not `pkill` by name. Identify instances by executable path, start time and hashes, never by bundle id or title.

## Acceptance criteria and pending manual gates (all UNVERIFIED; none passed)
Outside-click matrix, AX isolation while modal, Return/Escape, focus restoration, drawer coordination, Light/Dark contrast, width boundaries, density persistence, popover/tier behavior, O-1 focus on return. Needs evidence from isolated native QA. A successful build or unit pass is not release approval.

## Known issues, blockers, risks
- Blockers: ChatGPT adjudication of V-HV2-01, H-1, O-1; authorization to quit PID 14124.
- Risks: shared recorder/suite between concurrent instances; hosted tests touch real library read-only; unresolved O-2 (focus timing), O-3 (contrast estimates), O-4; Release build contains PGO/coverage counters (not investigated).

## Uncommitted work
13 tracked files modified (the 02G.2R2 source/test/doc changes: `ContentViews`, `KeywordPanelView`, `KeywordViews`, `TagWorkspaceLayout`, `TagWorkspaceView`, `TaggerModel`, `NativeQATests`, and `MD/*`, `handoff.md`) plus many untracked QA/Design artifacts and `PhotoTaggerTests/KeywordPresentationTests.swift`. Nothing staged, committed or pushed.

## Next steps (priority order)
1. ChatGPT: rule on V-HV2-01 mitigation, H-1 scope and O-1 (all proposed only, not implemented):
   - H-1: view-layer selection-ID snapshot that disables Add on change, or a narrow `addNewKeyword(_:expectedIDs:)` guard in `toggle`; the latter overlaps AD-02-03/AD-02-01 (02G.4a).
   - O-1: clear the drawer when `section` leaves `.tag`.
2. User/ChatGPT: authorize quitting PID 14124.
3. Gemini: isolated native QA of the clean artifact (verify hashes first, record them after).
4. Codex: scripted QA per its assigned role; results do not replace manual gates.
5. ChatGPT: acceptance decision; only then consider 02G.3+.

## Resume prompt
"You are continuing Photo Tagger Phase 02G.2R2 in `/Users/andymarchant/Documents/Phototagger` (branch `main`, HEAD 31cdb6b, v4 build 1). Read `MD/AI_HANDOFF_02G2R2_HV2_RECONCILIATION_20261229.md`, `AGENTS.md`, and the HV2 reconciliation addendum. Do not change source, launch apps, run hosted tests, touch real Photos, stage or commit. Wait for ChatGPT's rulings on V-HV2-01, H-1 and O-1 before any code work. For native QA, use only the clean Debug artifact whose hashes are listed, launched by direct execution after PID 14124 is quit with authorization. Do not mark any manual gate passed without evidence, and do not treat a successful build as release approval. Do not assume Cougar Central roles beyond the user's statement that Codex performs scripted QA."
