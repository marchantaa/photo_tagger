# Acceptance Criteria

## Phase 02G.1 final disposition (2026-12-28)

**PHASE 02G.1 — ACCEPTED — PASS WITH DEFERRALS**, with architectural acceptance attributed to ChatGPT. NQA-10/NQA-02B are closed for verified single-digit `+2` native coverage; multi-digit overflow remains unverified and deferred to 02G.3. D4 is closed within verified pointer, keyboard-containment, and read-only AX hierarchy scope. Direct AX activation was not performed and is not passed. No release approval is implied; 02G.2 and 02G.3 remain unauthorized. See `../QA/Phase02/PHASE_02G1_ARCHITECTURAL_ACCEPTANCE.md` for evidence and the complete deferral list.

### Human Receipt

- Status: `READY_TO_COMMIT` — review the staged Phase 02G.1 checkpoint. Automated UI tests remain suspended.

## Phase 01 final disposition — 2026-12-28

**ACCEPTED — PASS WITH DEFERRALS.** The final shared-shell review has no known blockers. Accepted outcomes include the shared FrameWork Studio system, Option B standard NSWindow, D1/D2/D4/D5/D8, V1/V2/R1, read-only Photos integration, and preference persistence. Final counts: Andy menus 10/10, V1 8/8, V2 14/14; Claude appearance regression 7/7; Grok accepted all six final menu screenshots.

D6 Tag toolbar overflow is deferred to Phase 02. D7 Filters clipping is deferred to Phase 03 with attribution unresolved; test whether Open in Tag Queue increases intrinsic width pressure with active preview results. VoiceOver is waived; other unperformed accessibility checks remain unverified. Keep on Top was not independently reverified; unavailable-library visuals and production Photos writes/Undo remain untested. Automated UI tests remain suspended. See `../QA/PHASE_01_FINAL_ACCEPTANCE.md` for full limitations and distinct verification runs.

## Phase 02 — Workspace customization planning criteria (earlier baseline)

### Refined Tag workspace design gate (2026-12-28)

- The refined Phase 02 package in `../Design/Phase02/Refined/` supersedes earlier all-workspace customization planning: approved customization scope is Tag-only.
- Treat visual acceptance as distinct from native implementation acceptance. The prototype's reported 40/40 Playwright assertions are simulated prototype evidence.
- Preserve the six approved product decisions and six corrective findings in `PHASE_02_PRODUCT_DECISION_REGISTER.md` and `PHASE_02_CORRECTIVE_FINDINGS.md`.
- Native acceptance requires verified per-asset write outcomes/reconciliation, responsive feasibility using actual content width and customized pane sizes, selection scope safety, one authoritative exact-asset Undo, and native keyboard/accessibility/appearance checks.
- No production redesign begins before architectural review and separate implementation authorization. Detailed phase gates are in `PHASE_02G_0_ENGINEERING_PREFLIGHT.md`.

### Earlier approved planning direction (superseded where it conflicts)

- Reconcile the historical Phase 01 acceptance documentation with `QA/PHASE_01_FINAL_ACCEPTANCE.md` as the current verdict.
- Expand Phase 02 planning to **full workspace customization** across the Photo Tagger workspaces. This earlier direction is superseded by the refined approved Tag-only scope recorded below.
- Design the workspace model so future Intelligence integration can fit coherently into it. Phase 02 does not add or change Intelligence functionality.
- Authorization is limited to documentation and design planning. Phase 02 source implementation is not authorized and has not started.

### Earlier planning baseline (superseded where it conflicts)

- Use the accepted FrameWork Studio shell and approved design materials in `Design/`.
- Earlier planning proposed customization for all workspaces while preserving existing manual tagging behavior. The refined approved Phase 02 scope is Tag-only.
- Preserve exact-asset Undo behavior and existing error handling.
- Preserve Photos integration and do not perform production metadata writes during QA.
- Correct D6 Tag toolbar overflow across the supported minimum, compact, and normal widths without hiding or changing existing tagging actions.
- Maintain selection state and current keyword state through workspace navigation and responsive layout changes.
- Add regression coverage for single/multiple selected assets, all/partial/none keyword states, duplicate keyword presentations, keyboard interaction, and Undo.
- Specify future Intelligence integration boundaries without implementing new Intelligence functionality.
- Define detailed visual and behavioral criteria, customization persistence/reset semantics, and regression coverage in the planning deliverable. Human review is required for visual direction before implementation authorization.

---

## Historical Phase 01 criteria (superseded by final disposition above)

The following checklist preserves prior-round language and is historical where it conflicts with final acceptance.

- [x] V1 native selection checkmarks accepted independently: Andy 8/8, Claude 7/7 appearance regressions, Grok V1 PASS.
- [x] V2 compact toolbar accepted independently: Andy 14/14, Grok V2 PASS. Preserve both.
- [ ] D4 native View > Appearance and R1 toolbar Appearance open directly to System / Light / Dark with exactly one native checkmark in each menu, based on stored preference; bidirectional synchronization; System remains selected across macOS schemes; forced modes stay independent; System follows live macOS changes.
- Confirmed root cause: each labeled Picker nested inside an explicit Menu was adaptively rendered as a submenu. `.pickerStyle(.inline)` is now explicit on both Pickers in `PhotoTaggerApp/AppearanceControls.swift`, using the supported inline Picker presentation while retaining native selection behavior. Compile-only build passed with 0 errors; six relevant `PhotoTaggerTests` appearance tests passed (0 failures). Human visual verification remains pending.
- Required human evidence: six focused screenshots (both menus × System, Light, Dark) with surrounding context proving no intermediate submenu. Do not claim graphical acceptance before human Xcode-hosted verification.
- D6 remains deferred to Phase 02. D7 remains deferred to Phase 03 with unresolved attribution; investigate Open in Tag Queue width pressure with active preview results.

---

# Acceptance Criteria

## Phase 00 — Baseline

- [x] Identify project root, scheme, targets, app bundle identifier, deployment target, version and build.
- [x] Record Git branch/status and preserve existing untracked files.
- [x] Verify a recoverable full-tree backup and destination volume.
- [x] Inventory the six workspaces, Photos access, tagging/undo, filters, Vision/OCR, Review safeguards, Dashboard and personalization.
- [x] Verify and copy the approved FrameWork Studio HTML and Decision Guide.
- [x] Preserve existing MD documentation while adding Phase 00 records.
- [x] Run the existing build and test plan without intentionally writing production Photos metadata or resetting user personalization.
- [x] Record material risks and the Phase 01 appearance plan.

## Phase 01 — Shared shell and appearance

- [x] One persisted app preference has System, Light, and Dark modes.
- [x] Toolbar selector and native View > Appearance share one store; V1 native checkmarks and synchronization were accepted (Andy 8/8, Claude 7/7, Grok PASS). The later Grok recheck found D4/R1 extra submenu levels, which are the only outstanding visual corrections; inline Picker styling is applied and awaits human graphical confirmation.
- [x] System resolves to the system color scheme; Light and Dark request app-local overrides. **Human acceptance PASS (8/8 D1 checks, 2026-12-28).** The initially reported Light-to-System failure was an accidental selection explicitly corrected by Andy. Prior failure report is historical and superseded; see `QA/PHASE_01_FINAL_ACCEPTANCE.md`.
- [x] Appearance preference persists across relaunch (human-verified 2026-12-28): app reopened in Light while macOS was Dark.
- [x] Preference persistence and default System behavior are covered by tests.
- [x] Appearance changes preserve the active workspace and tested Tag search state; Filters remains selected through a mode change.
- [x] All six workspace navigation items remain available and functional.
- [x] Latest explicitly selected `PhotoTaggerTests`: 126 passed, 0 failed, 0 skipped (119 explicit test identifiers; parameterized cases included). The earlier unrestricted run was canceled after entering the suspended UI test target and has no result.
- [x] V1: both menus show exactly one native checkmark for each active preference and remain synchronized after selection through either menu (Andy 8/8, Claude 7/7, Grok PASS). Preserve accepted result.
- [x] V2: compact toolbar acceptance (Andy 14/14, Grok PASS). Preserve accepted result.
- [x] Shared tokens and reusable components exist without broad replacement of workspace controls.
- [ ] Capture all six workspaces in Light and Dark, expanded toolbar selector, expanded native View > Appearance menu, and compact/large windows from the accepted corrected build. Existing 55 files under `QA/Phase01/Screenshots/` are historical captures and are not current-build evidence.
- [ ] Focused Grok visual recheck after the final corrections, plus remaining accessibility review. D1 appearance regression (8/8), D2 responsive navigation (9/9), D8 activation (6/6), read-only Photos (7/7), and persistence (7/7) remain accepted. Manual VoiceOver is explicitly waived for Phase 01, not passed. Increase Contrast, Reduce Motion, Dynamic Type, Full Keyboard Access traversal, and prototype pixel comparison remain unperformed. D6 Tag overflow remains deferred to Phase 02. D7 Filters clipping remains deferred to Phase 03 with attribution unresolved; Phase 03 must check intrinsic width pressure from Open in Tag Queue when preview results are active.

- [x] **D8 — Application activation/native menu:** human acceptance PASS 6/6. Andy confirmed normal activation/native-menu behavior; the accepted checklist also included app switching and preserved access to existing workflows. Photos read-only integration separately passed 7/7. Do not infer production metadata writes or automated UI-test results. Details are in `QA/PHASE_01_FINAL_ACCEPTANCE.md`.

Phase 01 startup incident is closed as a direct-launch environment limitation. The exact underlying system failure mechanism remains unconfirmed. Do not directly invoke the app executable or launch temporary app copies. Automated UI testing remains suspended until its supported launch mechanism is verified. See [`QA/PHASE_01_REPORT.md`](../QA/PHASE_01_REPORT.md) for the independent QA handoff.

Phase 01 final acceptance is recorded in [`QA/PHASE_01_FINAL_ACCEPTANCE.md`](../QA/PHASE_01_FINAL_ACCEPTANCE.md). Compile-only build: 0 errors. Explicit unit-only test run: 186 passed, 0 failed. An unrestricted scheme run was interrupted after entering the suspended UI test target; it is not counted as passed. Phase 01 is not closed pending current-build screenshot evidence and final visual audit.

## Cross-phase product invariants

- Direct Tag behavior and exact-asset undo are preserved unless a user-approved behavior change is separately specified.
- Saved filters, filter expressions, preview semantics, and separate explicit album creation remain intact.
- Intelligence uses existing Photos keywords as its vocabulary; unmapped labels are visible and no AI writes occur without explicit Review/apply.
- Review safeguards, target scope, failure handling, and retry behavior remain intact.
- Dashboard metrics have a named source and scope.
- Personalization, aliases, and reset behavior retain their current storage and meaning.
- New productivity features are individually approved and do not silently alter existing workflows.
