# Phase 02 Tag Workspace — Corrective Findings Register

## Phase 02G.1 final disposition (2026-12-28)

- **Accepted — PASS WITH DEFERRALS**, architectural acceptance attributed to ChatGPT. Full acceptance record: `../QA/Phase02/PHASE_02G1_ARCHITECTURAL_ACCEPTANCE.md`.
- NQA-10 / NQA-02B closed within verified native single-digit `+2` coverage; R5 did not reproduce previous R4-H clipping. Prior overflow root cause remains uncertain; no further correction is required unless regression recurs.
- D4 closed within verified scope: 4/4 pointer cases, tested keyboard containment, and read-only AX hierarchy isolation. Direct AX activation was not performed and remains unverified.
- Deferred: multi-digit overflow to 02G.3; NQA-09 overall window-frame restoration (low priority); V-003 Release UI-test routing investigation to 02G.5; direct AX activation to 02H or when supported. Automated UI tests remain suspended.
- Host acceptance: Debug/Release PASS; 152 functions / 21 suites / 261 expanded cases PASS; 12 UI identifiers excluded; Release Native QA exclusion PASS.

## Phase 02G.1R5 host verification (2026-12-28)

- **V-004 resolved:** R5's "159 expanded" was the MCP summary's row count (152 identifiers + 7 extra rows from one parameterized function), not a lost-test count. xcresult-derived expanded counts: R4 256 (151 functions/16 parameterized/121 runs) → R5 261 (152/17/126); +5 from the new parameterized overflow test. No tests lost.
- Host: Debug and Release builds pass (0 errors); full PhotoTaggerTests 152 functions / 21 suites / 261 expanded cases pass, 0 failed/skipped/not run; 12 UI identifiers excluded. Release excludes native QA symbols/strings; V-003 (`UITestPhotosScripting`, `-uiTesting`) remains deferred.
- NQA-10 native verification and root cause remain open. Report: `../QA/Phase02/Phase02G1R5HostVerification/PHASE_02G1R5_HOST_VERIFICATION_REPORT.md`. No acceptance; 02G.2/02G.3 unauthorized.

## Phase 02G.1R5 dispositions (2026-12-28)

- **NQA-10 / reopened NQA-02B — root cause uncertain:** R4 and R4-H show a complete `+2` and clipped `+` from the same verified binary after relaunch/reset. Evidence shows unused overall window space and the count reaching the center pane edge, but no native frame trace or reproduction was available. Source contains a plausible flexible parent-HStack allocation path; this is not an established native cause.
- **Correction:** the thumbnail viewport and badge are held together at horizontal content size, and the badge receives layout priority. The badge remains outside thumbnail scrolling and sizes by its actual `+N` content. No arbitrary fixed width, header redesign, pane algorithm change, or density behavior change.
- **Coverage:** zero/single/multi-digit formatting and accounting transition counts 0, 1, 5, 14, 139; existing fixture transition coverage remains. Full unit run: 152 identifiers / 159 expanded cases pass, zero failures/skips/not-run. Debug build pass; Release and static QA exclusion are outstanding.
- **Disposition:** independent native rendering sequence required. Full record: `../QA/Phase02/Phase02G1R5/PHASE_02G1R5_IMPLEMENTATION_REPORT.md`.

No 02G.1 architectural acceptance is granted and no later phase is authorized.

## Phase 02G.1R4 dispositions (2026-12-28)

- **NQA-02B — MEDIUM:** Root cause is presentation-only: the `+N` label was the final child in the same 180 pt horizontal ScrollView as four 40 pt thumbnail slots and was clipped by that viewport. The badge is now outside the scroll view and intrinsically sized. Accounting/model behavior, placeholders and aspect ratios are preserved. Formatting and accounting unit tests pass; native visual confirmation is pending.
- **NQA-07 — HIGH pending native investigation:** R3 screenshots show an AppKit Filter focus ring over each drawer. The background Filter and New Keyword fields were not connected to TagWorkspaceView's focus state, so the drawer's requested focus change could not explicitly resign the text field. They now share focus state, modal opening moves focus to the drawer close control, and the background is disabled, excluded from pointer hit testing and hidden from accessibility. Unit focus policy tests pass; native responder/compositing and containment checks remain required.
- **Narrow AX cleanup:** duplicate density label removed; New Keyword field labeled; gear image labeled `Tag workspace settings`; workspace Buttons retain their native role, labels and selected state. Native AX confirmation is pending.
- Host result: Debug/Release builds pass; 151 unit functions / 21 suites / 256 expanded cases pass. No UI test ran. Full report: `../QA/Phase02/Phase02G1R4/PHASE_02G1R4_IMPLEMENTATION_REPORT.md`.

No 02G.1 acceptance is granted and no later phase is authorized.

Visual design findings are resolved in the approved prototype and mockups; this is not evidence of native implementation or QA. Architecture findings requiring source support remain open for implementation review.

| ID | Severity | Finding and design resolution | Native status |
| --- | --- | --- | --- |
| P02-D01 / D1 | High | Keyword header overflowed its measured center width. Fixed-width HStack was replaced with a wrapping control layout; all existing controls remain available. | Corrected in 02G.1R1 source; native containment still requires verification. |
| P02-D02 | High | Exact keyword-string identity remains unchanged. | Protected behavior; no identity migration. |
| P02-D03 / D2, D5 | Medium / High | Saved and effective layout remain separate. Divider calculations now use stable signed displacement and feasible width clamps. | Pure regression coverage passes; native drag tracking remains pending. |
| P02-D04 / D4 | **BLOCKER** | Drawer overlays lacked an input boundary and a background keyword received activation. Scrim consumes outside dismissal; background hit testing/accessibility are disabled while open. | Synthetic policy regression passes. Isolated native event testing remains required; no real Photos writes are permitted. |
| P02-D05 / D3, D6 | Medium / High | Drawers now have close/Escape/outside dismissal, focus handling, scrollable content and a dedicated pane-access row. | Source and pure layout tests updated; native focus/access behavior remains pending. |
| P02-D06 / D8 | High | Selected count and thumbnail row were not constrained during resize. Heading and bounded aspect-preserving thumbnail strip are now contained in the center. | Source corrected; zero/single/multiple/unavailable states require native verification. |
| P02-D07 | Informational | 168 pt Tag preview reset is approved; absent secondary Library Reset stays deferred. | Preserved. |
| P02-D09 | Medium | Divider semantics and keyboard adjustment were missing. Added meaningful labels/values, keyboard and accessibility adjustment, focus, and drawer focus isolation/return. | Native accessibility verification remains pending. |

Prototype's 40/40 Playwright assertions are simulated prototype evidence. They do not close any native implementation or QA item above.


## Phase 02G.1R1 disposition

The native 02G.1 review found the D4 drawer click-through blocker, D1 center header overflow, and the independently tracked D8 selected-photo overlap. D2, D3, D5, D6 and D9 also require correction. See `QA/Phase02/Phase02G1R1/IMPLEMENTATION_REPORT.md` for the implementation, safety incident, verification, and independent QA requirements. No final acceptance is granted here.

## Phase 02G.1R2 verification findings (2026-12-28)

- **V-001 — Release compilation defect:** Confirmed in the host report. `TaggerModel.init` declared a `NativeQAWriteRecorder?` local outside `#if DEBUG`, although the type and all uses are Debug-only. The local declaration is now inside `#if DEBUG`; no other source correction was needed. Both attempted fresh builds in this sandbox stopped at the known malformed `SwiftUIMacros.StateMacro` plugin response before validating the correction. V-001 remains open pending host Debug and Release builds, focused QA tests, and full unit verification.
- **V-002 — test inventory discrepancy:** Reconciled from the active shared scheme, Xcode test discovery inventory, source declarations, and host xcresult. The scheme's 154 enabled identifiers are 142 `PhotoTaggerTests` identifiers plus 12 enabled `Photo TaggerUITests` identifiers. The host run selected only `PhotoTaggerTests`, so 142 functions ran; the 12 UI identifiers were not selected, as required. Fifteen parameterized unit functions account for 114 parameterized executions; 127 non-parameterized functions plus those 114 executions equals 241 expanded unit cases. The xcresult reports 241 passed, zero failed, and zero skipped. No stale or duplicate identifiers and no missing unit tests are established. The 12 enabled UI identifiers remain intentionally unexecuted; no test-plan or scheme membership was changed.

The correction report and sandbox limitation are recorded in `QA/Phase02/Phase02G1R2/PHASE_02G1R2_CORRECTION_VERIFICATION_REPORT.md`. Neither finding grants 02G.1 acceptance or authorizes 02G.2.

## Phase 02G.1R2 host verification result (2026-12-28)

- **V-001:** Release build now succeeds on the host; Debug build and full unit tests also pass. Release binary contains no native QA types/controls. Verified at compile and symbol level; native QA still pending.
- **V-002:** unchanged, reconciled; this run reproduced 142 functions / 21 suites / 241 expanded cases.

## Phase 02G.1R3 dispositions (2026-12-28)

- **NQA-01** corrected (picker label inflated ideal height to 224 pt). **NQA-02** corrected (unavailable thumbnails dropped from accounting; stale thumbnails on identical-item fixture switches). **NQA-03** corrected (inspector content centred in fixed frame). **NQA-04** corrected by inspection (focus ring retained after drag), native check pending. **NQA-05** resolved by removing the visible label; AX re-check pending. **D4** remains a blocker pending native narrow-width drawer test. Details: `QA/Phase02/Phase02G1R3/PHASE_02G1R3_IMPLEMENTATION_REPORT.md`.
