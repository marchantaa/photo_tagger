# Current project checkpoint — 2026-12-29

Phase 00–03 are implemented, with the remaining Phase 03 acceptance limits recorded in QA/Phase03/PHASE_03_FILTERS_IMPLEMENTATION_VERIFICATION.md. Phases 04–08 are implemented in the current worktree and integrated in Phase 09. Phase 09 personal-use release decision is recorded in QA/Phase09/PHASE_09_RELEASE_READINESS.md. The installed v4/build 1 executable includes the polling cadence correction, matches the retained signed candidate at SHA-256 2ad09f4f2bf421a6a7e237119556463d5e190cb406317fdd19cdce555cdac105, and the user reports it is currently running smoothly. The polling correction's isolated regression passed 223 tests across 26 suites and a clean Release build passed.

This checkpoint supersedes older phase-status statements below. Public distribution and notarization remain deferred. VoiceOver, automated UI tests, representative multi-asset analysis accuracy, and live metadata write/Undo acceptance remain deferred or unverified. Codex's approximate live selection and preview timing checks are complete. Exact physical input-to-display latency and sub-frame flicker remain unmeasured. See MD/CURRENT_STATUS.md and the Phase 09 QA records for exact scope.

The repository is on main at e24838e, matching origin/main. Phase 04–09 and polling changes remain in a substantially dirty worktree with pre-existing staged entries. Preserve them. No commit or push was made during this reconciliation.

### Phase 02G.2R2 modal safety and host verification (2026-12-29)

F-R1-1 is corrected with a workspace-level barrier and a single owner for drawer/modal presentation. Submission eligibility is shared by Add and Return. Host Debug/Release and unit-only verification pass (165 functions / 22 suites / 274 expanded cases), while independent native verification remains required. NQA-02G2-06 is classified as a synthetic fixture limitation. See `../QA/Phase02/Phase02G2R2/PHASE_02G2R2_IMPLEMENTATION_REPORT.md`. No architectural acceptance or 02G.3+ work is authorized.

### Phase 02G.2R1 implementation and host verification (2026-12-28)

Keyword tile states/fractions, refined S/M/L density and adaptive Tag toolbar are implemented within the approved checkpoint. Final host Debug/Release builds pass; the unit target passes 158 functions / 22 suites / 267 expanded cases. Release Native QA exclusion is clean. Independent native visual/keyboard/accessibility QA remains outstanding, so this is not architectural acceptance. Compact New Keyword popover is retained for review; current add/apply semantics remain unchanged. See `../QA/Phase02/PHASE_02G2_IMPLEMENTATION_REPORT_20261228.md`. Phase 02G.3 and later checkpoints remain unauthorized.

# Implementation Roadmap

### Phase 02G.1 accepted checkpoint (2026-12-28)

**ACCEPTED — PASS WITH DEFERRALS** (architectural acceptance attributed to ChatGPT). Host gates, 22/22 default responsive matrix, customized boundaries and pane-width persistence, R5 single-digit `+2` stability, and final targeted drawer safety are accepted within documented scope. NQA-10/NQA-02B and D4 are closed within their verified coverage. Multi-digit overflow is deferred to 02G.3; NQA-09 is a low-priority investigation; V-003 is mandatory in 02G.5; direct AX activation remains unverified for 02H or when supported. Automated UI tests remain suspended. No release approval is implied. Phase 02G.2 implementation and host gates are complete, with independent Native QA pending; 02G.3 and later checkpoints remain unauthorized. See `../QA/Phase02/PHASE_02G1_ARCHITECTURAL_ACCEPTANCE.md` and `../QA/Phase02/PHASE_02G2_IMPLEMENTATION_REPORT_20261228.md`.

### Historical Phase 02G.1 final acceptance reconciliation (superseded)

See the accepted disposition above. The earlier targeted-verification hold is historical.

### Phase 02G.1R5 host verification (2026-12-28)

Host Debug/Release builds pass; full unit run 152 functions / 261 expanded cases pass (V-004 resolved: the reported 159 was an MCP row count, R4's 256 → 261 is +5 from the new parameterized test). Release QA exclusion confirmed; V-003 deferred. Independent native QA of NQA-10 remains required. See `../QA/Phase02/Phase02G1R5HostVerification/PHASE_02G1R5_HOST_VERIFICATION_REPORT.md`.

### Phase 02G.1R5 status (2026-12-28)

The overflow cluster now requests its intrinsic horizontal content width and gives the full `+N` badge layout priority. R4-H and R4 evidence establishes an identical-binary presentation difference, but no native reproduction or allocation trace was available; the root cause remains uncertain. Debug build passed; 152 unit identifiers / 159 expanded cases passed, with 12 UI identifiers excluded. Host Release/static exclusion verification and independent native regression remain required. Phase 02G.1 stays on HOLD; no architectural acceptance or 02G.2/02G.3 authorization. See `../QA/Phase02/Phase02G1R5/PHASE_02G1R5_IMPLEMENTATION_REPORT.md`.

### Phase 02G.1R4 status (2026-12-28)

R4 corrected NQA-02B overflow-badge clipping, established and corrected the Tag drawer first-responder/focus-state mismatch behind NQA-07, and applied narrow accessibility naming/role fixes. Fresh host Debug and Release builds passed. The complete unit inventory is 151 functions / 21 suites / 256 expanded cases, zero failures/skips; 12 UI identifiers were intentionally not run. Release QA exclusion was verified statically and in the Release binary. **Ready for independent native QA; no 02G.1 acceptance, 02G.2 or 02G.3 authorization.** See `../QA/Phase02/Phase02G1R4/PHASE_02G1R4_IMPLEMENTATION_REPORT.md`.

Sequence work in small, reviewable phases. Preserve the current application and its data contracts; this is a modernization, not a replacement app.

| Phase | Scope | Exit evidence | Status |
| --- | --- | --- | --- |
| 00 — Baseline and preparation | Inventory project/Git, verify backup and approved references, document architecture/risks, run baseline build and tests. | Complete Phase 00 docs and reference copies; no app source behavior changed. | Complete |
| 01 — Shared design system and shell | Add shared semantic design tokens and native shell/navigation; implement persistent System/Light/Dark state shared by toolbar selector and View > Appearance commands. | Build and UI evidence in both appearances; settings survive relaunch; switching preserves workspace state; existing navigation and tests remain valid; required screenshots and visual review. | ACCEPTED — PASS WITH DEFERRALS (2026-12-28) |
| 02 — Tag workspace customization | Implement the approved Tag-only refined design in separately authorized checkpoints. Preserve current behavior, exact-asset Undo, Photos integration, and safeguards. | Native responsive and accessibility acceptance; no lost actions; persistence/reset scope; state and batch coverage; exact-target Undo; verified write outcomes; no production Photos writes in QA. | 02G.5 ACCEPTED — PASS WITH DEFERRALS; source published at ef08b8d |
| 03 — Filters | Modernize saved filters, rule builder, query summary, preview/contact sheet and explicit album action. | Existing expression/preview/store semantics preserved; album creation remains an explicit confirmed operation. | Implemented; isolated layout, album safety, native keyboard and scoped live album checks recorded. VoiceOver deferred. |
| 04 — Intelligence | Modernize selected-photo analysis and compact evidence presentation. | On-device Vision/OCR provenance and confidence remain distinct; vocabulary mapping/unmapped detections and privacy boundaries verified. | Implemented in current worktree; integrated in Phase 09. Multi-asset accuracy remains unverified. |
| 05 — Review | Modernize review queue, per-proposal actions, outcome handling and apply confirmation. | No automatic AI writes; explicit apply scope, failures, retries and zero-proposal states verified. | Implemented in current worktree; isolated proposal and apply safety verified. Live write/Undo acceptance deferred. |
| 06 — Dashboard | Modernize library context, audit strip, review next action and verified metrics. | Metrics reconcile to their defined scope and source. | Implemented in current worktree; Phase 09 integration tests and navigation passed. |
| 07 — Settings | Modernize personalization, alias and storage/reset presentation. | Persistence and reset scope remain exact; destructive actions remain confirmed. | Implemented in current worktree; Phase 09 integration passed. VoiceOver deferred. |
| 08 — Approved productivity enhancements | Implement only individually approved additions from the prototype/decision process. | Each addition has an acceptance decision, stated scope and regression coverage. | Approved Filters thumbnail sizing implemented and integrated in Phase 09. |
| 09 — Final integration | Cross-workspace integration, regression, accessibility, responsive and visual QA; resolve release/signing prerequisites. | All acceptance criteria met and final human visual/product review complete. | Personal-use release acceptance approved and polling update installed with documented limits. Not notarized or approved for public distribution. |

## Phase 01 implementation decisions

- `AppAppearanceStore` is created once by `PhotoTaggerApp`, injected into the existing panel's `ContentView`, and passed into native scene commands. Both appearance controls therefore share the same observable source of truth and storage key.
- System mode uses SwiftUI's `preferredColorScheme(nil)` behavior; Light and Dark request an app presentation scheme. No system-wide preference is changed.
- The `FrameWorkTheme` wrapper supplies a resolved light/dark palette from the active SwiftUI color scheme, so System tracks macOS appearance changes.
- `ContentView` retains its state identity across preference changes. The existing workspace switch and state ownership remain intact.
- The shell shows the actual keyword count from the existing library snapshot and the actual review ready-to-apply count. It does not show prototype/demo totals.
- UI-test appearance overrides use a separate `UserDefaults` suite. No production appearance preference is reset by UI tests.

Phase 01 is **ACCEPTED — PASS WITH DEFERRALS**. D6 Tag overflow is deferred to Phase 02. D7 Filters clipping is deferred to Phase 03, attribution unresolved; investigate Open in Tag Queue intrinsic width with active preview results. VoiceOver was waived; other unperformed accessibility checks remain unverified. See `../QA/PHASE_01_FINAL_ACCEPTANCE.md`. Phase 02 implementation has not started.

Phase 01 source implementation and final acceptance are complete. Historical launch and test counts remain recorded in their original QA reports and are not combined with the final verification runs. Automated UI tests remain suspended. The final acceptance and remaining limitations are recorded in `../QA/PHASE_01_FINAL_ACCEPTANCE.md`.

### Refined Phase 02G.0 direction

The approved refined design package is integrated in `../Design/Phase02/Refined/`. Its approved scope is Tag-only and supersedes the earlier all-workspace customization direction above. Phase 02G.0 preflight and 02G.1 were completed, then independent native QA rejected 02G.1. The specifically authorized 02G.1R1-QA work added Debug-only fixtures, fail-closed Photos/AppleScript isolation, attempted-write recording, and isolated preferences. Phase 02G.1R2 moved the recorder local into its Debug conditional compilation block. V-002 is reconciled: the 154 scheme identifiers consist of 142 unit identifiers and 12 enabled UI identifiers; the host unit-only result covers all 142 functions and 241 expanded cases, with no failure or skip. Fresh Debug and Release attempts here both stopped at the sandbox Swift macro plugin error, so the source correction and regression gates still require host verification. See `../QA/Phase02/Phase02G1R2/PHASE_02G1R2_CORRECTION_VERIFICATION_REPORT.md`. Independent native QA remains pending; no 02G.2 work is authorized.

### Phase 02G.1R2 host verification status (2026-12-28)

Host build and unit gates passed; Phase 02G.1 stays on HOLD pending independent native QA. 02G.2 is unauthorized. See `QA/Phase02/Phase02G1R2HostVerification/HOST_VERIFICATION_REPORT.md`.

### Phase 02G.1R3 status (2026-12-28)

Layout/accessibility corrections and Debug QA width tooling implemented; awaiting independent native QA. 02G.2 and 02G.3 inspector redesign unauthorized.
