# Phase 02G.1R1 — Corrective Implementation Report

Date: 2026-12-28
Authorization: Phase 02G.1R1 corrective implementation only. Phase 02G.2 and later remain unauthorized.

## Result

Source corrections are implemented and the app builds. Focused layout regressions pass. Final checkpoint acceptance is withheld pending full unit-suite completion and independent native visual/accessibility/interaction QA. No real Photos writes, app install, UI automation, screenshots, Git staging, or commit were performed.

## Initial repository state

- Branch: `main`
- HEAD: `b56336789caded50052bfc8aa3578505d4df8efd` (matches the expected HEAD)
- Existing modified and untracked files were present. All were preserved. No version/build settings changed.
- `QA/Phase02/Phase02G1/` contains native screenshots. No independent QA report file was present in `QA/Phase02`; no report filename was inferred.

## Findings and implementation

| ID | Root cause / evidence | Corrective implementation |
| --- | --- | --- |
| D4 — BLOCKER | Temporary drawer content was layered above the workspace without a modal input boundary. Native QA reported a click reached a background keyword tile. | Added a full-workspace scrim that consumes outside clicks as dismissal, disables background hit testing, and hides background content from accessibility while open. Added synthetic interaction-policy coverage. Drawer controls remain active. |
| D1 — HIGH | `KeywordPanelView` used a single fixed-width header HStack, including 220 pt minimum selection content and multiple fixed controls. | Replaced it with a measured, wrapping control layout. Search, New Keyword/Add, Refresh, Undo, density, and settings remain available. |
| D8 — HIGH | The selection heading and thumbnails shared an unconstrained fixed-width row; thumbnails used scaled-to-fill and could occupy adjacent content during resize. | Constrained the heading to one line, put thumbnails in a bounded horizontal scroller, limited the visible strip to four, displayed overflow/unavailable counts, and used `scaledToFit` to preserve aspect ratio. Zero, single, and multiple-selection native visual checks remain for QA. |
| D2 — HIGH | Drag width was derived in a local moving coordinate context and applied as translation to state, with no pure signed calculation test. | Added a named stable coordinate space, captures width at the first drag event, computes each update from that initial width and signed displacement, and resets on drag end. Added deterministic positive/negative displacement tests and native resize cursor feedback. |
| D3 — HIGH | Drawers had no close affordance, Escape handler, safe outside dismissal, or focus restoration. | Added visible close buttons, Escape dismissal, consumed outside-click dismissal, one active drawer state, focus restoration for keyboard and accessibility, scrollable content, and clearing on responsive restoration. Drawer visibility does not modify saved pane settings. |
| D5 — MEDIUM | Divider changes only used pane min/max bounds, not available width, other inline pane width, center floor, or divider occupancy. | Added feasibility-aware active drag clamping. The 900 pt example with a 240 pt inspector resolves to a 298 pt rail maximum. Automatic collapse remains in the resolver and is not used to persist an infeasible drag width. |
| D6 — MEDIUM | Pane-access buttons floated over the center workspace. | Moved them to a dedicated 38 pt measured row above the keyword panel. Showing a hidden pane returns it inline when feasible and otherwise leaves temporary drawer access available. Existing View menu commands remain the entry point and do not change shortcuts. |
| D9 — MEDIUM | Dividers lacked useful values, adjustment actions, keyboard focus, and clear modal focus treatment. | Added pane-specific accessibility labels and point values, adjustable actions, left/right keyboard resizing, visible native focus, modal drawer traits, and focus movement/restoration. VoiceOver behavior still needs native QA. |
| D7 — INFORMATIONAL | The approved 168 pt preview reset value was mistakenly treated as a possible defect. | Preserved the reset preference and default value of 168 pt. The absent secondary Library menu Reset command remains deferred. |

## Safety incident record

Independent native QA reported that a click passed through an open Inspector drawer and removed a keyword from a real Photos asset. The keyword was reportedly reapplied. Recent ordering changed, and two Undo operations were introduced. No further Photos writes were made to investigate or clean up this incident, and existing Undo history was not manipulated. The original screenshots remain local under `QA/Phase02/Phase02G1/` and are not copied into shareable artifacts.

## Verification

- Xcode build: PASS, 0 errors. Latest log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/ABCAA4C0-0D4D-41F4-8865-3D4E3E8E7AA4/BuildProject/BuildProject-Log-20261228-063019.txt`.
- Focused `TagWorkspaceLayoutTests`: latest selected run 14 passed, 0 failed. It covered drawer event policy, signed drag math, feasible-width clamp, pane access restoration, responsive feasibility, and preferences. Summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/ABCAA4C0-0D4D-41F4-8865-3D4E3E8E7AA4/RunSomeTests/6ED5758F-98CE-49CF-9B5D-99C2CCF4B667.txt`.
- An earlier focused run found two incorrect new expectations (divider bound and 700 pt tier); both were corrected and the focused run passed afterward.
- Full unit suite: two RunAllTests attempts against the active unit-only plan did not return completion payloads after extended waits. Their waiting tool cells were stopped; no full-suite pass is claimed. Automated UI tests remain suspended and were not selected.
- No application runtime interaction occurred. All layout/UI claims beyond pure resolver and test evidence await independent native verification.

## Required independent native QA

Use an isolated QA environment with synthetic data or a mock write service; do not use real Photos assets or write metadata. Retain the native screenshots privately. Verify at 600, 699, 700, 701, 809, 859, 860, 861, 960, 961, 962, 1139, 1140, 1141, 1280, and 1440 pt, with default/custom pane widths, in Light and Dark. Repeat 1280 → 809 → 600 → 1280. Verify divider displacement and 900/240/360/2 clamp, open-drawer pointer/keyboard/accessibility isolation and consumed dismissal, drawer close/Escape/focus restoration/scrollability, menu commands, and selected-photo positioning with zero, one, several, and unavailable thumbnails. Confirm other workspaces and protected Tag behavior.

## Final state

- Version/build unchanged (configured 4/1).
- No stage, commit, push, production install, real Photos write, album change, screenshot deletion, or 02G.2 work.
- Independent QA readiness: implementation is ready for QA once full unit-suite execution is rerun and native isolated QA is scheduled; this report does not grant checkpoint acceptance.
