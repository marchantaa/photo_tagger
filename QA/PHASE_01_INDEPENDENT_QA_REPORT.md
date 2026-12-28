# Phase 01 — Independent Functional and Visual QA Report

> **Historical finding status:** The D1 failure and D2–D5 findings below predate Andy's final acceptance reconciliation in [`PHASE_01_FINAL_ACCEPTANCE.md`](PHASE_01_FINAL_ACCEPTANCE.md). D1 is superseded by human acceptance 8/8 PASS; D2–D5 have accepted results recorded there. The screenshots in `Phase01/Screenshots/` are historical and are not current corrected-build evidence. Preserve this report as the original QA record, not the current verdict.

Date: 2026-12-27 · Role: Independent QA (Claude) · Scope: QA only. No source, permission, commit, push, install or Phase 02 changes.
Build under test: Xcode Debug build launched by the human via Command-R (process was running; I never launched it).
Method: real GUI driving (System Events accessibility, real mouse events), window-level `screencapture`, `defaults` reads. App window on the secondary display.

## Overall recommendation: FAIL (one confirmed High defect), with remaining items BLOCKED

Phase 01 fails its own acceptance criterion *"System resolves to the system color scheme"* because of a reproducible defect (D1). D1 is now independently confirmed by both Claude and Andy, including after a relaunch (see "Human relaunch verification" below). Several manual accessibility checks are still open (see "Remaining human requirements"). All 16+ required screenshots were captured.

## Human relaunch verification (Andy, 2026-12-28 update)

| Check | Result |
|---|---|
| Appearance persistence after relaunch (stored Light, macOS Dark) | **PASS**: Photo Tagger reopened in Light while macOS was Dark. |
| Switching Light → System after relaunch | **FAIL**: D1 reproduces after a fresh launch, so relaunch does not clear it. |
| D1 confirmation | Independently confirmed by Claude (earlier GUI pass) and Andy (human relaunch). |
| Additional crash report | Duplicate of the second Codex direct-launch incident. Not evidence of a new crash. No new crash. |

Acceptance objective 6 (persistence after relaunch) moves from BLOCKED to PASS. Objective 7 remains FAIL. The overall Phase 01 recommendation is unchanged: **FAIL**. No screenshot evidence or earlier finding was removed or altered.

## Confirmed defects (each reproduced and screenshotted)

| ID | Severity | Summary |
|---|---|---|
| D1 | **High** | Switching an explicit appearance to **System** does not restore system following. Content palette stays on the previous forced scheme while window chrome flips. |
| D2 | Medium | At the 600 pt minimum width the selected navigation label is truncated to one letter ("T", "F"). |
| D3 | Low–Medium | Accessibility tree: nav buttons expose no name (AXTitle/AXDescription absent; only AXHelp). Appearance menu's AXDescription is the symbol name, not "Appearance". |
| D4 | Low | Appearance choices are buried in redundant nested submenus. |

### D1 — System mode stale palette (High)
Repro A (macOS Dark): toolbar > Appearance > Light, then Appearance > System. Result: selector reads "System", title bar and traffic lights turn dark, **content stays light**. Evidence: `evidence_R1a_…`, `evidence_R1b_toolbar_light_to_system_macDark.png`.
Repro B (macOS Light): Dark, then System. Result: content stays **dark** under a light title bar. Evidence: `evidence_R2a_…`, `evidence_R2b_toolbar_dark_to_system_macLight.png`.
Repro C: same as B through View > Appearance menu. Evidence: `evidence_R2c_native_dark_to_system_macLight.png`.
Behavior: the mismatch persists until macOS appearance changes next. When I toggled macOS Light/Dark while in System mode, the app then followed correctly (`evidence_R3a`, `evidence_R3b`). So live following works, but the transition into System is wrong.
Likely cause (assumption, consistent with my static review R1): `FrameWorkTheme` reads `@Environment(\.colorScheme)` above `.preferredColorScheme`, so after a forced mode that value is stale. Not confirmed in code at runtime.
Whether a relaunch clears it: **No.** Andy relaunched (app reopened in Light while macOS was Dark), then switched Light → System and D1 reproduced (2026-12-28). Independently confirmed by Claude and Andy.

### D2 — Nav label clipped at minimum width (Medium)
At 600 pt, selected item shows "T" (Tag) or "F" (Filters) rather than its label. Design guidance says top tabs must remain recognizable at narrow widths. Evidence: `evidence_resize_dark_tag_w600.png`, `evidence_min600_dark_filters.png`. Dashboard/Settings fit (`evidence_min600_dark_dashboard.png`).

### D3 — Accessibility names (Low–Medium; VoiceOver itself not run)
Observed via the AX API: nav buttons have AXIdentifier, AXValue ("Selected") and AXHelp (the title) but no AXTitle/AXDescription. The appearance menu button's AXDescription is "Circle with the left half filled" (its SF Symbol), while AXValue is "System" and AXIdentifier `appearanceToolbarMenu`. The code sets `.accessibilityLabel`, but it is not surfacing as the accessible name here. Needs VoiceOver confirmation.

### D4 — Nested appearance menus (Low)
Toolbar: menu button > "Appearance" > System/Light/Dark (2 levels). Native: View > Appearance > Appearance > System/Light/Dark (3 levels, same label repeated). Checkmarks and selection work. Evidence: screenshots 13 and 14.

## Issues not attributable to Phase 01 by diff (pre-existing; reported because they affect the resize criterion)
- Tag toolbar overflows below roughly 900 pt: Add label truncates to "A…" (870 pt), "1 selected"/thumbnail clip on the left at 760 pt (`15_compact_dark_tag_760x700.png`), S/M/L and gear clip at 600 pt. `KeywordPanelView` has only a one-line identifier change in the diff.
- Filters three-pane layout clips at both edges at 600 pt. `FiltersModeView` is not in the diff.
I did not build the previous commit, so "pre-existing" is inferred from the diff, not demonstrated.

## Prioritized risk results
| # | Check | Result |
|---|---|---|
| 1 | Dark → System | **FAIL** (D1, repro B; verified with macOS Light) |
| 2 | Light → System | **FAIL** (D1, repro A; verified with macOS Dark) |
| 3 | System follows live macOS change | PASS (Light then Dark toggles; app followed both). Caveat: only after D1 state is cleared by the toggle. |
| 4 | View > Appearance, panel active / inactive | PASS with notes. Active: menu opens, checkmark correct (`14_…`). Inactive (Xcode frontmost): Photo Tagger menus are not displayed, which is normal macOS behavior; the command remained enabled and worked when invoked through accessibility (`evidence_menu_action_while_inactive_light.png`). A visible-menu inactive-panel case could not be produced otherwise. |
| 5 | Toolbar ↔ native sync | PASS both directions (toolbar Dark → native check on Dark; native Light → toolbar "Light"/native check on Light) |
| 6 | Status chip at compact widths | Observation, not a defect: chip visible at 870 pt, hidden at 859 pt and below (code threshold 860). The approved design docs I searched do not specify the chip at compact widths. Consequence: library-unavailable state is invisible in compact windows. Needs a design decision. |

## Acceptance results
| Objective | Result | Evidence / basis |
|---|---|---|
| 1. Six workspaces accessible | PASS | All six opened and captured in both appearances |
| 2. Navigation | PASS | Click, ⌘1/⌘2 (Go menu lists all six) |
| 3. Toolbar selector System/Light/Dark | PASS for options and selection; see D1/D4 | `13_…` |
| 4. Native menu same three options | PASS; see D4 | `14_…` |
| 5. Controls synchronized | PASS | above |
| 6. Persistence after relaunch | **PASS** (human, 2026-12-28) | Stored value verified: `defaults` domain `devplaceholder.HTFF6JVN.Photo-Tagger`, key `appearancePreference` = `dark`/`light` after selection. Andy relaunched: app opened in Light while macOS was Dark. |
| 7. System follows macOS | FAIL on transition (D1, also after relaunch); PASS on live change | Light → System after relaunch FAILED (human, 2026-12-28). |
| 8. Workspace state preserved on change | PASS | Tag filter text survived Light/Dark/System; Filters stayed selected (`evidence_state_*`) |
| 9. Selections/filters/analysis/review/undo | PARTIAL PASS | Photos selection, filter text and an Intelligence analysis result survived appearance changes (`evidence_intel_result_*`). Review was empty and no decisions or undo were exercised (would alter personalization/metadata). |
| 10. Resize: no clipping/overlap | **FAIL** (D2 plus pre-existing items) | widths tested: 600, 760, 859, 870, 900, 1143, 1700 |
| 11. Keyboard/focus | PARTIAL PASS | ⌘1/⌘2 work; Tab moved focus through Tag text fields with a visible focus ring (`evidence_keyboard_tab_focus_4tabs.png`). Full Keyboard Access (Tab to nav/appearance buttons) not tested. Note: activating the panel auto-focuses the Filter field. |
| 12. VoiceOver | BLOCKED / D3 | AX-tree check only |
| 13. No regressions | PASS for what was exercised | Settings personalization (1 alias, 3 signals) identical before and after (`12_…` vs `evidence_settings_after_all_tests_dark.png`); Intelligence analyze worked; no keyword tagged |
| 14. Source within scope | PASS (static) | diff review from previous session |

## Screenshot inventory
All in `/Users/andymarchant/Documents/Phototagger/QA/Phase01/Screenshots/` (55 files).
- Required: `01`–`06_light_*_1143x874.png` (Tag, Filters, Intelligence, Review, Dashboard, Settings); `07`–`12_dark_*_1143x874.png` (same order); `13_toolbar_appearance_selector_expanded_dark_system.png`; `14_native_view_appearance_menu_expanded_dark_panel_active.png`; `15_compact_dark_tag_760x700.png`, `15b_compact_light_tag_760x700.png`; `16_large_light_tag_1700x1000.png`, `16b_large_dark_tag_1700x1000.png`. That is 18 required-set images. Light/Dark pairs share 1143×874.
- Supporting evidence: 37 `evidence_*.png` files (D1 repros, live-system toggle, sync, inactive menu, state preservation, resize widths, 600 pt workspaces, large-window workspaces, keyboard focus, final state).
- Note: `13` and `14` are display region captures, so they include whatever was behind the window on the secondary display (Xcode, Photos). `evidence_menubar_when_panel_inactive.png` likewise.

## Tests not performed
VoiceOver; Increase Contrast, Reduce Motion, Dynamic Type; Full Keyboard Access traversal; widths 1000/1200/1440/1920; detailed pixel comparison against the HTML prototype (the prototype was not opened); Review decisions/undo; any tagging or Photos writes; automated UI tests; build or unit-test reruns.

## State changes made during QA and restoration
- macOS appearance: original **Dark**; toggled during testing; **restored to Dark** (verified).
- App appearance preference: originally unset (System default). Now **Light** (stored `light`) so a relaunch can verify persistence against a Dark macOS. Human should reset to System afterward if desired.
- Window geometry restored to 1976,103, 1143×874. Probe text in Tag filter cleared.
- No keyword was applied, no Review decisions made, personalization not reset. Intelligence "Analyze Selection" (read-only) was run once on the already-selected photo.
- Helper tools were compiled only in `/tmp/qa_tools` (outside the repo).

## Remaining human requirements
1. ~~Relaunch~~ **Done (Andy, 2026-12-28):** persistence PASS; Light → System after relaunch FAIL (D1 persists). The app preference is currently System after that switch (or whatever the human left it at); reset as desired.
2. Manual VoiceOver pass (D3), Increase Contrast, Full Keyboard Access.
3. Decide on D2, D4, compact status chip, and the pre-existing Tag/Filters overflow.
4. Fix D1 (Codex), then re-run these checks. I did not fix anything.

Verified observations: everything above with a screenshot or command output. Assumptions: the D1 cause, "pre-existing" attribution, and VoiceOver behavior.
