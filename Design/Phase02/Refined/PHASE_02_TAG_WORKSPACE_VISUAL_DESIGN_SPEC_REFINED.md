# Photo Tagger — Phase 02 Tag Workspace Visual Design Specification (Refined)

**Project:** Photo Tagger (Approved Design Direction: FrameWork Studio)
**Platform:** Native macOS SwiftUI with AppKit integration
**Accepted Phase 01 Git Checkpoint:** `b56336789caded50052bfc8aa3578505d4df8efd`
**Author Role:** Visual Design Specialist (Grok)
**Architect & Reviewer:** ChatGPT (initial conditional approval: 92/100)
**Owner & Final Decision-Maker:** Andy Marchant
**Date:** December 28, 2026
**Status:** `PHASE 02 REFINED DESIGN — READY FOR FINAL REVIEW` *(Source implementation not authorized)*

---

## 1. Executive Summary & Refinement Scope

This refined specification preserves the accepted **FrameWork Studio three-pane Tag workspace** and Phase 01 shared shell (`b56336789caded50052bfc8aa3578505d4df8efd`) without undertaking a comprehensive redesign. It incorporates **all six of Andy's approved product decisions** and resolves **all six corrective findings (`P02-D01` through `P02-D06`)** raised during ChatGPT's architectural review:

- **Persistent Selection Scope (`P02-D01`):** A continuous Selection Scope bar sits directly below the Tag Action Toolbar across every width (`600 pt` to `1440 pt+`) and every pane-collapse configuration, showing live selection count, valid/empty/refreshing/invalid status, immediate-apply semantics, local preview disclaimer, and 1-click access to collapsed auxiliary drawers.
- **Exact Keyword-String Identity (`P02-D02`):** All proposals for a canonical `Keyword.ID` model have been eliminated from the specification and prototype. Keyword identity remains the exact keyword string everywhere, synchronized across Recent and Category views via a computed lookup dictionary keyed by exact string (`[String: KeywordSelectionState]`).
- **Responsive Layout & Preference-Restoration Math (`P02-D03` & Decision 4):** Saved user preferences (`savedRailOpen`, `savedRailWidth`, `savedInspectorOpen`, `savedInspectorWidth`, `density`, `previewHeight`) are strictly separated from the effective responsive layout. Temporary automatic collapse never overwrites saved preferences; resizing back to wider widths restores the user's preferred panes automatically. Exact `1 pt` divider math and above/below transition pairs (`699/701`, `859/861`, `960/962`, `1139/1141 pt`) are documented as design targets pending native verification.
- **Five Differentiated Safe Error Recovery Paths (`P02-D04`):** Generic 'Retry' is eliminated in favor of five distinct recovery flows tailored to Selection Read Failure, Library Read Failure, Keyword Write Failure, Partial/Uncertain Write Outcome, and Unavailable Thumbnail (non-blocking).
- **Collapsed Inspector Functionality (`P02-D05`):** Collapsing the Selection Inspector never hides keyword removal chips or exact-asset Undo. A temporary Inspector drawer (mutually exclusive with the Category drawer at `<= 700 pt`) preserves Applied-to-All chips, Partially-Applied removal chips (distinct from Partial tile addition), forced-removal/umbrella semantics, selection summary, and exact-asset Undo.
- **Visual Noise Reduction (`P02-D06`):** Partial-state dashed borders are softened in both Dark and Light appearances while maintaining full non-color accessibility (`-` indicator + `X/Y` fraction + dashed outline), and repetitive instructional copy (*"Synced with categories"*, *"Library counts shown on tiles"*) is removed.

All original Phase 02 reference artifacts in `/workspace/phase02-tag-design/` remain untouched.

---

## 2. Updated Product Decision Register (All 6 Decisions APPROVED)

| # | Decision | Status | Controlling Design Constraints |
| --- | --- | --- | --- |
| **1** | **Reset Workspace Layout** | **APPROVED** | Primary home in native macOS `View` menu (secondary access in `Library ▾` toolbar menu). Resets **only** Category Rail width (`210 pt`) & visibility (expanded), Selection Inspector width (`288 pt`) & visibility (expanded), Keyword density (`Medium`), and Single-photo preview height (`168 pt`). **Does NOT reset** keywords, Recent history, Apple Photos selection, search text, library config, Undo history, or other workspace preferences. Responsive constraints still apply after resetting. |
| **2** | **Adjustable Single-Photo Preview** | **APPROVED** | Height range `110–240 pt`, default `168 pt`, persisted across sessions. Preserves photograph aspect ratio (`contain`). Explicitly labeled as a cached thumbnail (`"Cached thumbnail · Not full-res"`) — never misrepresented as full-resolution. Multi-photo thumbnail grids remain automatically sized. |
| **3** | **Local Thumbnail Preview** | **APPROVED** | Read-only local inspection of one thumbnail in the multi-photo Inspector grid with clear `2 pt` focus indicator and filename. **Never** alters Apple Photos selection or keyword operation scope. Explicitly communicates that tagging affects the entire current valid Photos selection (in both Inspector and Scope bar). Automatically clears or reconciles when live Photos selection changes. |
| **4** | **Automatic Pane Collapse with Preference Restoration** | **APPROVED** | Automatically adapts auxiliary panes to available window width while preserving manually saved widths and visibility preferences. Restores saved pane configurations automatically when sufficient space returns. Never persists temporary auto-collapse as a manual preference. Provides temporary drawer access to collapsed panes and never starves the `360 pt` minimum Keyword Workspace. |
| **5** | **Workspace Customization Scope** | **APPROVED (TAG ONLY)** | Full approved customization ships inside the **Tag workspace only** (independent pane collapse/expand, native-style resizing, persisted preferences, S/M/L density, adjustable single-photo preview, Reset Workspace Layout, responsive layout). Design reusable split-pane & preference infrastructure for later phases without redesigning Filters, Intelligence, Review, Dashboard, or Settings. |
| **6** | **Operation Feedback** | **APPROVED** | Compact, non-disruptive workspace status bar pinned at the bottom of the Keyword Workspace (accessible even when both panes are collapsed). Displays counts strictly from **verified operation outcomes** (never claims success before completion). Distinguishes `success`, `busy`, `warning`, `failure`, and `uncertain` states; provides inline `Undo` when genuinely available; preserves search, scroll position, and workspace context; avoids modal dialogs for routine feedback. Illustrative messages: `"Varsity Football applied · Added to 4 photos · 6 selected"`, `"Friday Night Lights removed · Removed from 3 photos"`, `"Previous operation restored · Original keyword values restored on 4 photos"`. |

---

## 3. Corrective Findings Resolution Matrix (`P02-D01` – `P02-D06`)

| ID | Priority | Finding | Resolution Summary | Mockup Evidence | Simulated Prototype Verification |
| --- | --- | --- | --- | --- | --- |
| **P02-D01** | HIGH | Minimum-width layout hid live Photos selection count when both panes collapsed | Added persistent Selection Scope strip directly below Tag Action Toolbar at all widths (`600–1440 pt`), showing live count, valid/empty/refreshing/invalid badges, immediate-apply notice, local-preview scope disclaimer, and quick drawer triggers. Stale selection is never shown as valid. | `01_normal_dark_1280.png`, `02_normal_light_1280.png`, `03_compact_809pt.png`, `04_minimum_600pt_scope_and_drawer.png`, `07_pane_collapse_and_drawer_board.png` | Verified at `600 pt` with both panes collapsed; verified `none`, `refreshing`, and `sel_err` disable all keyword tiles. |
| **P02-D02** | HIGH | Initial spec proposed non-existent canonical `Keyword.ID` model | Eliminated all `Keyword.ID` / canonical ID proposals across spec and prototype. Identity is strictly the exact keyword string; Recent & Category tiles sync via computed `[String: KeywordSelectionState]` lookup dictionary. No ID migration or vocabulary normalization. | `08_long_keywords_and_new_keyword_board.png` | Verified zero `id` fields on `KEYWORDS`, exact strings in `ASSETS[*].kw`, and simultaneous Recent/Category sync. |
| **P02-D03** | MEDIUM | Needed exact responsive layout math, divider accounting, preference restoration, and above/below transition demonstrations | Defined exact state model separating Saved Preferences vs. Effective Layout, `1 pt` split dividers, `210 + 1 + 360 + 1 + 288 = 860 pt` dual-inline floor, temporary drawers, auto-restore, and Reset Workspace Layout. Demonstrated `699/701`, `859/861`, `960/962`, and `1139/1141 pt`. | `09_breakpoints_and_preference_restoration_board.png` | Verified all 12 widths (`centerW >= 360 pt`, zero overflow), `1280 -> 809 -> 600 -> 1280` auto-restore, manual-collapse retention, and `View > Reset Workspace Layout`. |
| **P02-D04** | HIGH | Generic single 'Retry' button unsafe for write failures and partial/uncertain writes | Replaced generic Retry with 5 differentiated recovery flows: `Retry Selection Refresh` (selection read), `Reload Library` / `Choose Library…` (library read), `Refresh & Reconcile` without silent repeat (write failure), `Reconcile Affected Assets` (partial/uncertain write), and non-blocking placeholder (unavailable thumbnail). | `10_operation_feedback_and_safe_error_recovery_board.png`, `05_selection_states_board.png` | Verified all 5 states in prototype, zero generic `"Retry"` buttons, disabled tagging on `sel_err` & `uncertain`, enabled tagging on `unavail`. |
| **P02-D05** | MEDIUM | Collapsing Selection Inspector made keyword removal chips inaccessible | Added temporary Inspector drawer (accessible via toolbar toggle or Scope bar `Inspector (N tags)` button), mutually exclusive with Category drawer at `<= 700 pt`, preserving Applied-to-All & Partially-Applied removal chips (`×`), forced-removal/umbrella semantics, selection summary, and exact-asset Undo. | `04_minimum_600pt_scope_and_drawer.png`, `07_pane_collapse_and_drawer_board.png` | Verified opening Inspector drawer at `600 pt`, removing partial keyword via chip (`3/6 -> 0/6`) vs. adding via tile (`2/6 -> 6/6`), and drawer mutual exclusivity. |
| **P02-D06** | MEDIUM | Partial-state dashed borders noisy in large batches; repetitive instructional copy | Softened Partial border to `1.25 pt dashed rgba(114,162,240,0.46)` (Dark) / `rgba(36,93,216,0.38)` (Light) while preserving crisp `−` icon & `X/Y` fraction. Removed *"Synced with categories"* and *"Library counts shown on tiles"*. | `01_normal_dark_1280.png`, `02_normal_light_1280.png`, `06_keyword_states_and_density_board.png`, `08_long_keywords_and_new_keyword_board.png` | Verified both repetitive strings absent from DOM; visually verified softened Partial tiles in Light & Dark. |

---

## 4. Visual Mockups Index (All 15 Original States + 2 New Dedicated Boards)

All **11 high-resolution 2× Retina PNG** mockups use **synthetic photographs only** and were visually inspected in both Dark and Light appearances:

| File | Resolution (@2×) | Coverage |
| --- | --- | --- |
| `mockups/01_normal_dark_1280.png` | `2560 × 1720` (`1280 × 860 pt`) | **#1** Normal Dark, **#6** Multi-photo selection, Persistent Scope, Operation Feedback, softened Partial (`P02-D01`, `P02-D06`) |
| `mockups/02_normal_light_1280.png` | `2560 × 1720` (`1280 × 860 pt`) | **#2** Normal Light, **#6** Multi-photo selection, Light-mode softened Partial |
| `mockups/03_compact_809pt.png` | `1618 × 1800` (`809 × 900 pt`) | **#3** Compact width, faithful Phase 01 shell, D6 1-row toolbar, Rail auto-collapsed with quick trigger |
| `mockups/04_minimum_600pt_scope_and_drawer.png` | `2560 × 2260` | **#4** Minimum width (`600 pt`), **#12** Both collapsed + Temporary Inspector Drawer with removal chips & Undo (`P02-D01`, `P02-D05`, D6) |
| `mockups/05_selection_states_board.png` | `2800 × 900` | **#5** Single-photo (`110–240 pt` slider @ `168 pt`, cached note), **#6** Multi-photo Local Preview, **#7** No-photo (Disabled), Unavailable Thumbnail (tagging enabled) |
| `mockups/06_keyword_states_and_density_board.png` | `2800 × 840` | **#8** All / softened Partial / None / Disabled + Hover & Focus ring (Dark & Light), **#9** S / M / L density |
| `mockups/07_pane_collapse_and_drawer_board.png` | `2800 × 920` | **#10** Rail collapsed, **#11** Inspector collapsed, **#12** Both collapsed (Persistent Scope + Feedback preserved) |
| `mockups/08_long_keywords_and_new_keyword_board.png` | `2800 × 1460` | **#13** Long keyword names, 139-keyword collection headers without noise, Complete New Keyword dialog at `600 pt` |
| `mockups/09_breakpoints_and_preference_restoration_board.png` | `2800 × 1240` | **NEW DEDICATED BOARD (`P02-D03`):** Above/below transitions (`699/701`, `859/861`, `960/962`, `1139/1141 pt`), divider math, Saved vs. Effective auto-restore & Reset |
| `mockups/10_operation_feedback_and_safe_error_recovery_board.png` | `2800 × 1060` | **NEW DEDICATED BOARD (`P02-D04`, Decision 6, #14):** Operation Feedback formats + all 5 Differentiated Safe Error Recovery paths in Dark & Light |
| `mockups/11_future_intelligence_concept.png` | `2560 × 1720` | **#15** Separate Future Intelligence Concept — explicitly bannered **OUT OF PHASE 02 SCOPE** |

---

## 5. Detailed Visual Specifications (Verified Requirements vs. Proposed Measurements)

### Accepted Phase 01 Foundations (Verified Requirements — Preserved Unchanged)
- **Window Architecture:** Standard `NSWindow` (Option B), `52 pt` shared top shell with 6 workspace tabs, library count status pill (`● 139 keywords`), and native `Appearance` selector (`System` / `Light` / `Dark` with single native checkmark).
- **FrameWork Studio Palette Tokens:** Dark (`#141820` bg, `#1B202A` chrome, `#242A35` panel, `#1C222C` inset, `#3475E8` primary, `#F3C177` pending, `#7CDCB3` positive, `#FF9F9F` destructive) and Light (`#EDF0F5` bg, `#E3E8F0` chrome, `#FFFFFF` panel, `#F2F5F9` inset, `#245DD8` primary, `#89510C` pending, `#176848` positive, `#AA2636` destructive).

### Proposed Phase 02 Tag Workspace Measurements (Design Targets Pending Native Verification)
- **Pane Dimensions:** Category Rail `210 pt` default (`168–300 pt`); Selection Inspector `288 pt` default (`240–380 pt`); Center Keyword Workspace `>= 360 pt` hard minimum usable width; Split Dividers `1 pt` visible hairline with `7 pt` invisible drag hit target.
- **Chrome Heights:** Top Shell `52 pt` (verified Phase 01); Tag Action Toolbar `40 pt` single-row (`>= 701 pt`) / `70–75 pt` clean 2-row wrap (`600–700 pt`); Persistent Selection Scope Strip `32 pt` min-height (`flex-shrink: 0`); Operation Feedback Bar `36 pt` min-height.
- **Keyword Tile Dimensions (Whole-Tile Activation):**
  - **Small (`S`):** `34 pt` min-height, `5 × 8 pt` padding, `12 pt` font, 1-line clamp, `152 pt` min column width, `6 pt` gap.
  - **Medium (`M`, Default):** `44 pt` min-height, `7 × 10 pt` padding, `13 pt` font, 2-line clamp, `186 pt` min column width, `8 pt` gap.
  - **Large (`L`):** `58 pt` min-height, `10 × 12 pt` padding, `13.5 pt` semibold font + `11 pt` category subtitle, 3-line clamp, `226 pt` min column width, `10 pt` gap.
- **Softened Partial-State Tokens (`P02-D06`):**
  - Dark: `--partial-bg: rgba(38, 60, 97, 0.52)`, `--partial-border: 1.25 pt dashed rgba(114, 162, 240, 0.46)`.
  - Light: `--partial-bg: rgba(220, 231, 252, 0.58)`, `--partial-border: 1.25 pt dashed rgba(36, 93, 216, 0.38)`.
- **Thumbnails:** Single-photo adjustable height `110–240 pt` (default `168 pt`, persisted, `contain`, explicit cached-thumbnail note); Multi-photo auto-fitted 4-column grid up to 8 cached thumbnails with read-only local preview focus.

---

## 6. Responsive Layout Rules, Preference Persistence & D6 Toolbar Resolution

> **Verification Boundary:** All breakpoints below are **design targets pending native macOS SwiftUI/AppKit verification**. Do not treat HTML prototype measurements as native macOS D6 verification.

- **Persisted User Preferences (never mutated by automatic responsive collapse):** `savedRailOpen`, `savedRailWidth` (`[168, 300]`), `savedInspectorOpen`, `savedInspectorWidth` (`[240, 380]`), `density` (`S|M|L`), `previewHeight` (`[110, 240]`).
- **Dual-Inline Width Floor:** `N_both = savedRailWidth + 1 + 360 + 1 + savedInspectorWidth`. At defaults (`210` & `288 pt`), **`N_both = 860 pt`**.

| Window Width | Tier | Tag Toolbar (D6) | Effective Panes (Defaults) | Center Width | Preference Behavior |
| --- | --- | --- | --- | --- | --- |
| `1440 / 1280 / 1141 pt` | **Wide** (`>= 1140`) | 1-row `40 pt`, full text labels | Both inline (`210` / `288`) | `940 / 780 / 641 pt` | Follows & saves manual toggles/resizes |
| `1139 / 962 pt` | **Medium** (`961–1139`) | 1-row `40 pt`, compact `Library ▾` | Both inline (`210` / `288`) | `639 / 462 pt` | Follows & saves manual toggles/resizes |
| `960 / 861 pt` | **Compact** (`701–960`) | 1-row `40 pt`, icon+tooltip compaction | Both inline (`W >= 860`) | `460 / 361 pt` | Both fit without starving `360 pt` floor |
| `859 / 809 / 701 pt` | **Compact** (`701–859`) | 1-row `40 pt`, icon+tooltip compaction | **Rail auto-collapsed**, Inspector inline | `570 / 520 / 412 pt` | `savedRailOpen` kept `true`; Rail opens as temporary drawer; auto-restores at `>= 860 pt` |
| `699 / 600 pt` | **Minimum** (`600–700`) | **2-row `70–75 pt` wrap** (Row 1: Rail + Search; Row 2: `S/M/L`, `+`, `Undo`, `Refresh`, `Library ▾`, Inspector) | **Both auto-collapsed**; drawers mutually exclusive | `699 / 600 pt` | Both saved prefs preserved; auto-restore when width expands |

### Complete New Keyword Workflow at Minimum Width (D6)
Clicking `+ New` (`⌘N`) opens a responsive `380 pt` sheet fitting inside `600 pt` windows with zero clipping: exact-string keyword input with duplicate-string validation, Category selector, `"Apply immediately to N selected photos"` checkbox (auto-disabled when no valid selection exists), `Cancel` / `Create & Apply`, and `Esc` dismissal.

---

## 7. Protected Functional Contracts, Safe Error Recovery & Keyboard Shortcuts

### Protected Functional Contracts (Preserved Without Silent Changes)
- Whole-tile activation (checkbox-like mark is strictly a non-interactive state indicator).
- `All` (remove from all selected), `Partial` (add to missing selected), `None` (add to all selected), `Disabled` (no valid selection).
- Exact keyword-string identity synchronizing Recent and Category copies; existing category grouping semantics preserved.
- Existing umbrella / forced keyword removal behavior via Inspector removal chips (including inside the collapsed Inspector drawer).
- Refreshing Photos selection before tagging; operation serialization & busy safeguards; read-only Photos DB access; explicit user-triggered writes.
- Exact-asset Undo restoring original affected asset IDs and prior keyword arrays across selection changes, preserving the **20-step Undo limit**.
- Recent & Extra keyword persistence, New keyword creation & application, context-menu Work-Queue album creation, and existing Intelligence/Review safeguards.

### Five Differentiated Safe Error Recovery Paths (`P02-D04`)
*(Differentiated UI recovery flows below are **proposed Phase 02 requirements**; native implementation must distinguish existing verified capabilities from new model-level plumbing.)*
1. **Selection Read Failure:** Disable all tagging controls, clear stale selection from Scope bar (`Selection invalid`), and offer `Retry Selection Refresh`.
2. **Library Read Failure:** Preserve current Photos selection and offer `Reload Library` and `Choose Library…`.
3. **Keyword Write Failure:** Report actual known outcome (e.g., `0 of 6 confirmed written`), **never silently repeat the write**, and offer `Refresh & Reconcile`.
4. **Partial or Uncertain Write Outcome:** Display amber dashed uncertainty banner (e.g., `2 confirmed, 4 unverified`), pause unsafe follow-up writes, and offer `Reconcile Affected Assets`. *(Architecturally flagged: requires model-level per-asset write outcome tracking.)*
5. **Unavailable Thumbnail:** Render placeholder in matte while Photos selection remains valid; **keep tagging fully enabled**.

### Proposed Keyboard Shortcuts (Pending Native Command Conflict Audit)
| Shortcut | Proposed Action | Notes |
| --- | --- | --- |
| `⌘F` | Focus Keyword Search | Proposed |
| `⌘N` | Open New Keyword dialog | Proposed |
| `⌘Z` | Tagging Undo (exact-asset) | **Normal text-editing Undo MUST take precedence whenever a text field owns focus** |
| `⌘R` | Refresh Photos Selection | Proposed |
| `⌥⌘1` | Toggle Category Rail | Proposed; preserves existing workspace navigation shortcuts |
| `⌥⌘2` | Toggle Selection Inspector | Proposed; preserves existing workspace navigation shortcuts |
| `Esc` | Dismiss active drawer, menu, or dialog | Proposed |
| `Tab` / `Space` | Navigate controls / activate focused keyword tile | Full Keyboard Access + `2 pt` high-contrast focus ring |

---

## 8. Future Intelligence Boundary (OUT OF PHASE 02 SCOPE)

Phase 02 adds **zero** new Intelligence functionality, **zero** automatic keyword writes, **zero** new AI providers, and **zero** changes to Review approval safeguards. No suggestion trays, confidence badges, or analysis progress bars appear in the core Phase 02 workspace. Mockup `11_future_intelligence_concept.png` (and the isolated reviewer toggle in the HTML prototype) remains strictly illustrative and labeled **OUT OF PHASE 02 SCOPE**.

---

## 9. Verification Summary & Prototype Limitations

- **Visual Verification:** All 11 2× Retina PNG mockups were rendered in headless Chromium and visually inspected pixel-by-pixel across both Dark and Light appearances. Four minor polish defects caught during visual inspection (Phase 01 shell `809 pt` tab spacing, `600 pt` Scope bar `flex-shrink`, `859 pt` diagram label width, and `Queue for Review` button wrapping) were fixed and re-verified.
- **Simulated Prototype Verification (NOT Native macOS Verification):** Automated Playwright verification against `Phase02_Tag_Workspace_Prototype_Refined.html` passed **40/40 assertions** with zero console/page errors across all 12 widths, all 4 transition pairs, preference restoration (`1280 -> 809 -> 600 -> 1280`), manual-collapse persistence, `View > Reset Workspace Layout`, collapsed Inspector drawer removal chips vs. partial tile addition, local thumbnail preview, exact-asset Undo across selection switches, all 5 differentiated error states, New Keyword flow at `600 pt`, exact keyword-string identity, and Future Intelligence isolation.
- **Prototype Limitations (Simulated Only):** The HTML prototype uses mock assets/keywords, browser `localStorage` instead of `@AppStorage`/`UserDefaults`, a harness-hosted simulated macOS `View` menu, and CSS flexbox/overlays rather than native `NSSplitViewController` / SwiftUI `NavigationSplitView`. Native macOS D6 toolbar sizing, AppKit split-view persistence, keyboard shortcut conflicts, VoiceOver/Increase Contrast/Reduce Motion/Dynamic Type, and real Apple Photos metadata operations require native Phase 02 implementation & QA verification.

---

## 10. Remaining Implementation Risks & Architectural Questions

1. **Model-Level Tracking for Partial/Uncertain Writes (`P02-D04`):** Confirm whether the current Apple Photos write bridge returns per-asset confirmation or only batch success/error; if batch-only, architectural review is required before implementing per-asset `Reconcile Affected Assets` counts.
2. **Native Split-Pane Persistence (`NSSplitViewController` vs. SwiftUI `HSplitView`):** SwiftUI's `HSplitView` can overwrite persisted widths during window-resize auto-collapse. Wrap `NSSplitViewController` (or enforce a separate saved-vs-effective view-model layer) so programmatic collapse never mutates `@AppStorage` user preferences.
3. **Native Keyboard Shortcut Conflict Audit:** Verify `⌘F`, `⌘N`, `⌘Z`, `⌘R`, `⌥⌘1`, and `⌥⌘2` against existing macOS standard menu commands and Phase 01 workspace navigation shortcuts, guaranteeing text-field Undo precedence.
4. **Native Minimum-Width Overlay Mechanics:** Verify how SwiftUI/AppKit renders mutually exclusive temporary drawers at `600–700 pt` with proper focus trapping, `Esc` dismissal, and VoiceOver modal announcements.
5. **Large Collection Performance:** Ensure `LazyVGrid` consumes a precomputed `[String: KeywordSelectionState]` dictionary keyed by exact keyword string so `139–500+` keywords scroll smoothly without per-tile Photos selection scans.
6. **Suspended Automated UI Tests:** Automated UI tests remain paused from Phase 01; Phase 02 QA must rely on structured native visual & functional verification across `600`, `701`, `809`, `859/861`, `1280`, and `1440 pt` in Light and Dark appearances.

---

## 11. Artifact Inventory & Concise Handoff Summary

All refined deliverables live in `/workspace/phase02-tag-design-refined/` (original `/workspace/phase02-tag-design/` preserved untouched):
- `PHASE_02_TAG_WORKSPACE_VISUAL_DESIGN_SPEC_REFINED.md`
- `Phase02_Tag_Workspace_Prototype_Refined.html`
- `Photo_Tagger_Phase02_Visual_Design_Package_Refined.zip`
- `mockups/01_normal_dark_1280.png` through `mockups/11_future_intelligence_concept.png`

**Final Status:** `PHASE 02 REFINED DESIGN — READY FOR FINAL REVIEW`
