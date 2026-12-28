# AI Handoff — D8 Diagnostic Analysis

> **Historical diagnostic handoff:** Option B was subsequently implemented and accepted by Andy (D8 6/6 PASS). For current state, use [`AI_HANDOFF.md`](AI_HANDOFF.md) and [`../QA/PHASE_01_FINAL_ACCEPTANCE.md`](../QA/PHASE_01_FINAL_ACCEPTANCE.md). This file preserves the earlier investigation and approval context.

**Project:** PhotoTagger / FrameWork Studio · **Date:** 2026-12-28 · **Relay status:** `BLOCKED_HUMAN`

## Goal and current priority

Investigate the D8 failure where Photo Tagger's visible macOS menu does not return after switching back from another app. Recommend an architecture; do not change window architecture without approval. Highest priority is to resolve the D8 architecture decision, then complete the relevant human graphical acceptance. Preserve D1 appearance work.

## Version, build, and repository state

- App `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`: **4 / 1**, recorded in `Phototagger.xcodeproj/project.xcproj` and `MD/PROJECT_CONTEXT.md`.
- Latest recorded Xcode build: **passed, 0 errors**. Latest recorded focused `AppearancePreferenceTests`: **6 passed, 0 failed** (`QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`, D1 startup correction). These are prior recorded results, not runs from this investigation. A successful build is not release approval.
- Automated UI tests are suspended; no build or tests were run during this D8 analysis.
- Branch: `main`. HEAD: `3927c11183dfe9a5914a4ce15ba984211f32f8ab`.
- Working tree already contains extensive staged, modified, and untracked Phase 01 work. Do not reset, clean, or overwrite it. Current `git status --short` includes staged/modified project files (`MD/AI_HANDOFF.md`, `MD/CURRENT_STATUS.md`, appearance/app/navigation files, tests, QA reports) and untracked `.agents/`, `Design/`, `MD/*` project docs, `QA/*`, and `scripts/project-status/`. `handoff.md` is ignored/not shown by status. Inspect status before editing. No commit or push was made.

## Authoritative files

- `handoff.md` — relay state and Human Receipt; prior handoffs are preserved.
- `MD/AI_HANDOFF.md`, `MD/CURRENT_STATUS.md`, `MD/ACCEPTANCE_CRITERIA.md`, `MD/PROJECT_CONTEXT.md`, `MD/CURRENT_ARCHITECTURE.md`, `MD/DEVELOPMENT_RULES.md` — project context and gates.
- `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`, `QA/PHASE_01_CORRECTIVE_REGRESSION_QA_REPORT.md`, `QA/PHASE_01_REPORT.md`, `QA/PHASE_01_INDEPENDENT_QA_REPORT.md`, `QA/PHASE_01_STARTUP_CRASH.md`, and preserved evidence under `QA/Phase01/`.
- `PhotoTaggerApp/PhotoTaggerApp.swift` — AppKit panel setup and lifecycle diagnostics; `PhotoTaggerApp/PhotosAutomation.swift` and `PhotoTaggerApp/TaggerModel.swift` — Photos selection/tagging; `PhotoTaggerApp/PhotosLibraryReader.swift` — read-only library queries.
- Approved FrameWork Studio source: `Design/FrameWork Studio Prototype.html` and `Design/FrameWork Studio Decision Guide.md`.

## Evidence and decisions

Human graphical results: initial launch **PASS**; switching back from System Settings, Safari, Dock, Command-Tab, and Apple Photos **FAIL** to restore the visible Photo Tagger menu. Registered menu titles persisted; activation policy remained regular. Supplied logs show panel key without a corresponding app-activation event in the excerpt and `main=false` throughout.

Key distinction: app-active state governs foreground/menu-bar ownership; key status routes keyboard events; main status identifies the app's principal window. A regular activation policy permits Dock/menu participation but does not activate the app. `NSApp.mainMenu` persistence proves in-process menu registration, not visible menu-bar ownership. The logs do not prove root cause. Phase 00 already used `.nonactivatingPanel` and `orderFrontRegardless()`.

Photos integration does not require a nonactivating panel. AppleScript reads the Photos selection and writes keywords by media-item ID; SQLite library access is read-only. Nonactivation is a workflow convenience that lets Photos remain foreground during select-and-tag cycles.

Options evaluated:

- **A — Keep panel, correct activation:** technically feasible via supported AppKit activation/key-window mechanisms; likely addresses the activation/menu-owner mismatch. Keeps Photos selection/tagging implementation, but activation changes the non-stealing interaction and panel main eligibility remains a concern. Narrow source scope: panel setup/presentation in `PhotoTaggerApp.swift`. Prototype and verify before adopting.
- **B — Normal activating Studio window:** feasible and most aligned with FrameWork Studio. Retain Photos scripts and library reader. Gives conventional menu, focus, Dock, and Command-Tab behavior; Photo Tagger becomes foreground on interaction, so verify the selection/tagging rhythm. Requires replacing panel lifecycle/presentation and adapting window-specific settings.
- **C — Studio window plus optional nonactivating companion:** feasible future architecture with both focus styles, but highest lifecycle/menu/state/UX cost. Not the smallest correction.

**Recommendation:** B is the smallest reliable correction consistent with the long-term Studio architecture. A is a bounded prototype only if non-stealing interaction is a hard requirement; C is future scope if both workflows are required. This is a proposal, not implementation authorization.

Diagnostic formatting: source logger in `PhotoTaggerApp.swift` emits public interpolation for timestamp, event, active/policy/key/main/menu presence, and titles. Supplied fields are expanded. `policy=0` is an unhelpful numeric rendering of `String(describing: NSApp.activationPolicy())`, not evidence of an unexpanded interpolation. The supplied excerpt omits `menuTitles`; retain a raw line if malformed output recurs. No source fix was made for logging.

## Implemented vs. proposed; acceptance still pending

- **Implemented before this investigation:** D1 appearance corrections and D8 lifecycle diagnostics are present in source; see `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`. This D8 investigation changed no app source and did not alter D1.
- **Proposed only:** Option B recommendation (A/C alternatives above). No window architecture change has been approved or implemented.
- **Manual acceptance pending:** D8 visible menu recovery and repeated switch-back behavior after the chosen design; inspect app-active/key/main/menu diagnostics, View > Appearance, appearance state, selected workspace, and Photos selection/tagging. Phase 01 also retains outstanding visual/accessibility/resizing checks listed in `MD/ACCEPTANCE_CRITERIA.md` and the QA reports. Manual gates cannot be marked passed without direct evidence.

## Constraints and risks

No direct executable launch, UI automation, production Photos writes, preference resets, signing changes, installation, commits, pushes, or Phase 02 advancement. Do not implement window architecture without approval. Preserve all historical handoffs, screenshots, reports, and D1 changes. Risks: B may disrupt the efficient Photos-frontmost workflow; A may not resolve menu ownership or main-window behavior; C adds substantial complexity. Build success alone is not a release gate.

## Cougar Central scope note

Cougar Central is a separate project (`scripts/project-status/project_status.py` maps it to `~/Documents/Cougar Central`). This PhotoTagger repository contains no authoritative Cougar Central design or implementation specification, so do not invent or restate its product design here. In Cougar Central work, preserve its established approved design, keep implementation within the authorized scope, and have Codex perform scripted QA. Manual acceptance gates stay pending until supported human evidence exists; scripted QA or a successful build does not substitute for manual acceptance.

## Prioritized next steps

1. Review the D8 evidence and approve or reject the proposed B direction; keep the current source unchanged until that decision.
2. If approved, prepare a reviewable normal-window implementation plan preserving Photos scripting, selection, tagging, appearance state, menus, and workspace state; then implement only the authorized change.
3. Run permitted scripted QA and build checks. Do not launch the app directly or run suspended UI tests.
4. Arrange human Xcode-hosted graphical acceptance for D8 and the outstanding Phase 01 checklist. Record evidence before marking any manual gate passed.
5. Update relay state and Human Receipt; do not commit, push, install, or advance Phase 02 unless separately authorized.

## Resume prompt

Resume PhotoTagger D8 from this handoff and the existing `handoff.md`. First inspect current Git state and authoritative QA records without disturbing existing work. Treat the normal activating Studio window (Option B) as a recommendation awaiting approval, not as implemented. Preserve D1. Do not launch, automate UI, write to production Photos, reset preferences, change signing, install, commit, push, or advance Phase 02. Clearly separate scripted evidence from manual acceptance and leave manual gates pending until evidence is supplied.

## Human Receipt

- Verdict: `BLOCKED_HUMAN` pending the architecture decision and graphical acceptance of the chosen window behavior.
- Current deliverable: source-based D8 analysis and Option B recommendation only. No window architecture change was made.
- D1 appearance corrections and prior handoffs remain preserved; no release approval is implied by prior successful builds.
