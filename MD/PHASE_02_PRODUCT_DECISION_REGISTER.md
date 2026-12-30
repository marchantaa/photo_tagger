# Phase 02 Tag Workspace — Product Decision Register

## Phase 02G.2R2 corrective record (2026-12-29)

- **F-R1-1:** Corrected statically with one `TagWorkspacePresentation` owner and a full Tag-workspace modal barrier. Native pointer, keyboard, accessibility and focus confirmation remains a required QA gate.
- **Modal/drawer coordination:** New Keyword and either drawer are mutually exclusive. A drawer access interaction while New Keyword is open dismisses only; a later deliberate interaction may open the drawer. Existing saved visibility and widths remain authoritative.
- **Submission eligibility:** Modal Add and Return use one predicate requiring a non-whitespace draft and a nonempty selection. Existing `addNewKeyword` semantics remain unchanged.
- **NQA-02G2-06:** Closed per the accepted determination A. The shell pill follows the latest library snapshot, while the synthetic QA fixture snapshot is static. No count implementation change is authorized by this finding; production refresh behavior remains unverified.
- **Phase boundary:** This correction does not grant architectural acceptance or authorize Phase 02G.3+.

## Phase 02G.1 acceptance boundary (2026-12-28)

## Phase 02G.1 acceptance boundary (2026-12-28)

R5 host gates and the single-digit `+2` native regression pass within their documented scope. NQA-10/NQA-02B are closed for this verified case; multi-digit overflow remains an approved 02G.3 deferral and is not natively passed. Earlier R3/R4 drawer safety evidence remains accepted within scope, but R5 did not document repeating targeted drawer pointer/keyboard/AX checks or its synthetic positive control. Final acceptance awaits that focused R5 verification. NQA-08 is human-reported PASS; NQA-09 is an approved low-severity overall-window deferral; V-003 investigation is required in 02G.5; direct AX activation remains unverified. No 02G.2/02G.3 implementation is authorized. Full matrix: `../QA/Phase02/PHASE_02G1_FINAL_ACCEPTANCE_RECONCILIATION.md`.

Source of approved direction: `../Design/Phase02/Refined/PHASE_02_TAG_WORKSPACE_VISUAL_DESIGN_SPEC_REFINED.md`. Visual acceptance is separate from native implementation acceptance. These decisions do not authorize production source implementation.

| ID | Approved decision | Controlling requirement |
| --- | --- | --- |
| P02-D01 | Persistent Selection Scope | Keep live selection count and validity visible at every supported width and pane configuration; disable tagging when selection is invalid. |
| P02-D02 | Exact keyword-string identity | Exact strings remain identity across Recent and category presentations; no `Keyword.ID` migration or normalization. |
| P02-D03 | Responsive layout and preference restoration | Separate saved rail/inspector visibility and widths, density, and preview height from effective layout. Automatic collapse never overwrites saved choices; restore when feasible. |
| P02-D04 | Differentiated safe recovery | Distinguish selection read, library read, write failure, partial/uncertain write, and thumbnail unavailability. Never silently repeat uncertain metadata writes. |
| P02-D05 | Collapsed inspector access | Temporary inspector drawer retains removal chips, umbrella/forced-removal behavior, selection summary, and the same exact-asset Undo. |
| P02-D06 | Visual noise reduction | Soften partial borders while retaining non-color state cues; remove repetitive guidance copy. |

Additional approved customization decisions: reset Tag layout only (rail default/open, 210 pt; inspector default/open, 288 pt; Medium density; preview 168 pt) without resetting selection, search, keywords, Recent, library, Undo, or other workspaces; adjustable cached single-photo preview 110–240 pt; local thumbnail inspection never changes Photos selection or operation scope; automatic pane collapse preserves user preferences; Tag-only scope; verified-result operation feedback with shared Undo availability.

Earlier working-tree planning text describes all-workspace customization. This approved refined decision is Tag-only and governs Phase 02. Other workspaces and future Intelligence behavior remain protected.

## Architectural decisions approved for Phase 02G

| ID | Decision | Phase boundary |
| --- | --- | --- |
| AD-02-01 | Verified write outcomes: capture exact target IDs, original keyword arrays, and intended arrays; classify verified changed, verified unchanged, already satisfied, unexpected metadata state, and unverified by targeted readback. AppleScript Boolean success is insufficient. Never silently repeat uncertain writes, discard recovery information, retarget current selection, or write directly to the Photos database. | Approved for 02G.4a. Not implemented in 02G.1. |
| AD-02-02 | Responsive layout: saved pane preferences remain independent from effective responsive layout. Compute feasibility from measured available content width, customized pane widths, dividers, and insets; auto-collapse rail first, then inspector when needed; restore saved visibility and widths as space permits. | Approved and implemented as the 02G.1 layout foundation. Native interaction remains pending review. |
| AD-02-03 | Selection validity: distinguish valid nonempty, valid empty, refreshing, invalid, and incomplete selection. Only valid nonempty allows tagging. Preserve New Keyword input on selection changes and require explicit reconfirmation before apply; allow create without apply. Freeze IDs once a metadata operation starts. | Approved for subsequent selection work. No new selection plumbing in 02G.1. Existing risks remain in the preflight. |
| AD-02-04 | Undo reliability: retain one shared 20-step exact-asset history including Review; consume entries only after verified restoration; preserve recovery data for failed, partial, or uncertain restoration; detect external conflicts; retain normal text-editing Undo precedence. | Approved for 02G.4a/02G.4b. No Undo architecture changes in 02G.1. |
| AD-02-05 | Native commands and accessibility: preserve Command+1 through Command+6 navigation; scope Tag commands correctly and audit shortcut conflicts before adding shortcuts. | Approved as native design targets. 02G.1 adds no Tag keyboard shortcuts. |

## Phase 02G.1 implementation record

Codex implemented the Tag-only three-pane foundation in `PhotoTaggerApp/TagWorkspaceLayout.swift` and `PhotoTaggerApp/TagWorkspaceView.swift`, integrated it through `ContentViews.swift`, and added native View menu controls in `PhotoTaggerApp.swift`. Saved widths and visibility use Tag-specific `@AppStorage` keys; density reuses the existing Tag-only `buttonSize` preference; effective responsive visibility is calculated separately. Focused layout and lifecycle tests are in `PhotoTaggerTests/TagWorkspaceLayoutTests.swift`. The Xcode build passed and all 227 unit-test cases passed. Native visual/manual checks, including actual divider dragging, drawer interaction, Light/Dark appearance, relaunch, and shared-shell review, remain pending. No Photos writes or UI automation were run.


## Phase 02G.1 native QA and corrective record

Independent native QA rejected 02G.1 acceptance. D4 is elevated to BLOCKER after a drawer click-through removed a real Photos keyword; the keyword was reportedly reapplied, Recent ordering changed, and two Undo operations were introduced. No further real Photos writes or Undo-history manipulation were performed. D1 header overflow and D8 selected-photo positioning are separately tracked high-severity findings. D9 accessibility is a corrective finding. D7's 168 pt reset default is informational and remains approved.

02G.1R1 source corrections, tests, verification limitations, and independent QA requirements are recorded in `../QA/Phase02/Phase02G1R1/IMPLEMENTATION_REPORT.md`. D4's safe event path has synthetic regression coverage only. No Phase 02G.2 work is authorized.

## Phase 02G.1R1-QA isolated infrastructure record

The authorized implementation adds Debug-only synthetic Tag fixtures, fail-closed QA routing at the model/service boundary, a JSONL attempted-keyword-write recorder, and separate QA preferences/transient state. It extends existing production Tag UI paths and preserves existing `-uiTesting YES` behavior. This decision does not authorize changes to production Photos services, keyword identity, selection validity, write outcomes, reconciliation, or shared Undo. The complete implementation and verification evidence is in `../QA/Phase02/Phase02G1R1QA/ISOLATED_QA_INFRASTRUCTURE_REPORT.md`. Focused tests pass 9/9 and Debug builds; the full unit suite and Release build remain blocked by sandbox Swift macro plugin errors. Independent native QA and acceptance remain outstanding. No Phase 02G.2 work is authorized.
