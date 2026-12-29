# Photo Tagger — Phase 02G.1R4-H Complete Acceptance Verification Report

**Date:** December 28, 2026
**Project:** Photo Tagging App Extreme (`Photo Tagger`)
**Design Direction:** FrameWork Studio
**Checkpoint:** Phase 02G.1R4-H (Complete Acceptance Verification)
**Disposition:** **PHASE 02G.1R4-H — VERIFICATION FAIL**
**Acceptance Status:** HOLD — `BLOCKED_HUMAN` (Phase 02G.2 and 02G.3 remain unauthorized)

---

## 1. Executive Summary

- **Failure / Re-opened Finding (`NQA-02B` regression / `NQA-10`):** During the R4-H post-relaunch/post-reset sweep in the exact verified R4 Debug binary, the selected-photo overflow badge (`+2`) clipped to **`+`** in `r4h_1920_badge_clip.png` (`crop_r4h_1920_badge.png`) and across the R4-H 22-width sweep. Space remains between the `+` and the Selection Inspector divider, indicating clipping/truncation within the badge's own layout container rather than the pane edge.
- **22-Width Default Matrix (`210`/`288`):** **22 / 22 PASS** on measured widths and pane-tier math.
- **Customized Max Widths (`300`/`380`):** Key transition boundaries (`701`, `740`, `741`, `1,041`, `1,042`, `1,920`) **PASS** on measured widths and pane-tier precedence math.
- **Human-Assisted Verification:** Documented below with strict separation between **HUMAN-REPORTED PASS** and **SCREENSHOT-VERIFIED PASS**.
- **Provisional Finding (`NQA-09`):** Overall window width changed from `1280` to `1518` after isolated relaunch (low severity; pane widths persisted cleanly).
- **Recorder & Repository Integrity:** Attempted-write recorder stayed at **0 bytes / 0 lines**; `HEAD` unchanged (`b56336789caded50052bfc8aa3578505d4df8efd`); empty Git index; `default.profraw` intact; zero source or test changes.

---

## 2. Human-Assisted Verification Record

### HUMAN-REPORTED PASS
- **Physical `Escape` dismissal (`NQA-08`):** Reported working on Display 0. Virtual-display `press_key("Escape")` delivery remains a suspected environment limitation (in R4-V it also failed to dismiss a native `NSMenu` popup).
- **Manual pane visibility (`D6`):** Reported working via the app's menu bar controls.
- **Isolated application relaunch (`Task J`):** Completed manually on Display 0 using the verified R4 Debug binary.

### SCREENSHOT-VERIFIED PASS (Accepted by ChatGPT)
- **Customized pane-width restoration:**
  - `1280`: Rail `298` / Center `740` / Inspector `240`
  - `809`: Rail `drawer` / Center `568` / Inspector `240`
  - `600`: Both drawers / Center `600`
  - `1280`: Rail `298` / Center `740` / Inspector `240`
- **Customized pane-width persistence after isolated relaunch:**
  - `1518`: Rail `298` / Center `978` / Inspector `240`
- **Reset Workspace Layout (default inline pane visibility & widths):**
  - `1920`: Rail `210` / Center `1420` / Inspector `288`
  - `1280`: Rail `210` / Center `780` / Inspector `288`

### Findings Logged
- **`NQA-09` (Provisional Low-Severity):** Overall window width changed from `1280` to `1518` after isolated relaunch while pane preferences (`298` / `240`) persisted accurately. No source changes performed.
- **`NQA-08` (Closed for Product / Environment Limitation):** Physical `Escape` reportedly works; virtual-display `Escape` delivery remains a suspected environment limitation.
- **`NQA-02B` Regression / `NQA-10` (FAIL):** Selected-photo overflow badge (`+2`) clipped to **`+`** after relaunch/reset across the R4-H sweep. Evidence:
  - `QA/Phase02/Phase02G1R4HVerification/Screenshots/r4h_1920_badge_clip.png`
  - `QA/Phase02/Phase02G1R4HVerification/Screenshots/crop_r4h_1920_badge.png`

---

## 3. Complete 22-Width Responsive Matrix — Default (`210`/`288`)

All 22 presets were clicked in `Isolated QA Controls` and visually read from live screenshots:

| Preset | Requested | Measured | Rail | Center | Inspector | Tier | Math Check |
|---|---|---|---|---|---|---|---|
| `600` | `600.0 pt` | `600.0 pt (achieved)` | `drawer` | `600.0 pt` | `drawer` | `drawer (<= 700 pt)` | Exact |
| `699` | `699.0 pt` | `699.0 pt (achieved)` | `drawer` | `699.0 pt` | `drawer` | `drawer (<= 700 pt)` | Exact |
| `700` | `700.0 pt` | `700.0 pt (achieved)` | `drawer` | `700.0 pt` | `drawer` | `drawer (<= 700 pt)` | Exact |
| `701` | `701.0 pt` | `701.0 pt (achieved)` | `drawer` | `412.0 pt` | `inline 288.0 pt` | `inline` | `412+288+1 = 701` |
| `740` | `740.0 pt` | `740.0 pt (achieved)` | `drawer` | `451.0 pt` | `inline 288.0 pt` | `inline` | `451+288+1 = 740` |
| `741` | `741.0 pt` | `741.0 pt (achieved)` | `drawer` | `452.0 pt` | `inline 288.0 pt` | `inline` | `452+288+1 = 741` |
| `809` | `809.0 pt` | `809.0 pt (achieved)` | `drawer` | `520.0 pt` | `inline 288.0 pt` | `inline` | `520+288+1 = 809` |
| `859` | `859.0 pt` | `859.0 pt (achieved)` | `drawer` | `570.0 pt` | `inline 288.0 pt` | `inline` | `570+288+1 = 859` |
| `860` | `860.0 pt` | `860.0 pt (achieved)` | `inline 210.0 pt` | `360.0 pt` | `inline 288.0 pt` | `inline` | `210+360+288+2 = 860` |
| `861` | `861.0 pt` | `861.0 pt (achieved)` | `inline 210.0 pt` | `361.0 pt` | `inline 288.0 pt` | `inline` | `210+361+288+2 = 861` |
| `900` | `900.0 pt` | `900.0 pt (achieved)` | `inline 210.0 pt` | `400.0 pt` | `inline 288.0 pt` | `inline` | `210+400+288+2 = 900` |
| `960` | `960.0 pt` | `960.0 pt (achieved)` | `inline 210.0 pt` | `460.0 pt` | `inline 288.0 pt` | `inline` | `210+460+288+2 = 960` |
| `961` | `961.0 pt` | `961.0 pt (achieved)` | `inline 210.0 pt` | `461.0 pt` | `inline 288.0 pt` | `inline` | `210+461+288+2 = 961` |
| `962` | `962.0 pt` | `962.0 pt (achieved)` | `inline 210.0 pt` | `462.0 pt` | `inline 288.0 pt` | `inline` | `210+462+288+2 = 962` |
| `1,041` | `1041.0 pt` | `1041.0 pt (achieved)` | `inline 210.0 pt` | `541.0 pt` | `inline 288.0 pt` | `inline` | `210+541+288+2 = 1041` |
| `1,042` | `1042.0 pt` | `1042.0 pt (achieved)` | `inline 210.0 pt` | `542.0 pt` | `inline 288.0 pt` | `inline` | `210+542+288+2 = 1042` |
| `1,139` | `1139.0 pt` | `1139.0 pt (achieved)` | `inline 210.0 pt` | `639.0 pt` | `inline 288.0 pt` | `inline` | `210+639+288+2 = 1139` |
| `1,140` | `1140.0 pt` | `1140.0 pt (achieved)` | `inline 210.0 pt` | `640.0 pt` | `inline 288.0 pt` | `inline` | `210+640+288+2 = 1140` |
| `1,141` | `1141.0 pt` | `1141.0 pt (achieved)` | `inline 210.0 pt` | `641.0 pt` | `inline 288.0 pt` | `inline` | `210+641+288+2 = 1141` |
| `1,280` | `1280.0 pt` | `1280.0 pt (achieved)` | `inline 210.0 pt` | `780.0 pt` | `inline 288.0 pt` | `inline` | `210+780+288+2 = 1280` |
| `1,440` | `1440.0 pt` | `1440.0 pt (achieved)` | `inline 210.0 pt` | `940.0 pt` | `inline 288.0 pt` | `inline` | `210+940+288+2 = 1440` |
| `1,920` | `1920.0 pt` | `1920.0 pt (achieved)` | `inline 210.0 pt` | `1420.0 pt` | `inline 288.0 pt` | `inline` | `210+1420+288+2 = 1920` |

**Result:** **22 / 22 PASS** (pane geometry and exact math).

---

## 4. Customized Max Widths (`300`/`380`) — Key Transition Boundaries

Set via direct divider drags at `1920 pt`: Rail clamped at **`300.0 pt`**, Inspector clamped at **`380.0 pt`**.

| Preset | Measured | Rail | Center | Inspector | Precedence Behavior |
|---|---|---|---|---|---|
| `701` | `701.0 pt (achieved)` | `inline 300.0 pt` | `400.0 pt` | `drawer` | `railCanFit` true (`661 <= 701`), `inspectorCanFit` false (`741 > 701`) |
| `740` | `740.0 pt (achieved)` | `inline 300.0 pt` | `439.0 pt` | `drawer` | Same (`741 > 740`) |
| `741` | `741.0 pt (achieved)` | `drawer` | `360.0 pt` | `inline 380.0 pt` | Inspector takes precedence (`380+1+360 = 741`) |
| `1,041` | `1041.0 pt (achieved)` | `drawer` | `660.0 pt` | `inline 380.0 pt` | Both cannot fit (`300+380+360+2 = 1042 > 1041`) |
| `1,042` | `1042.0 pt (achieved)` | `inline 300.0 pt` | `360.0 pt` | `inline 380.0 pt` | Both inline (`300+360+380+2 = 1042`) |
| `1,920` | `1920.0 pt (achieved)` | `inline 300.0 pt` | `1238.0 pt` | `inline 380.0 pt` | Exact (`300+1238+380+2 = 1920`) |

**Result:** **PASS** on all 6 tested critical boundary presets.

---

## 5. Additional Checks & Limitations

- **D2 (Divider Tracking):** **PASS** — Rail dragged cleanly to `300.0 pt`, Inspector dragged cleanly to `380.0 pt` (and `240.0 pt` / `298.0 pt` feasible clamp verified in R4-V).
- **D3 (Drawer Behavior):** **PASS** (combined) — Close (`×`) buttons verified in R4-V; physical `Escape` reported PASS on Display 0 by Andy.
- **D5 (Feasible Width Clamp):** **PASS** — Verified `298.0 pt` exact clamp at `900.0 pt` in R4-V.
- **D6 (Manual Pane Visibility):** **HUMAN-REPORTED PASS** on Display 0.
- **D9 (Accessibility) & Direct AX Activation:** All 4 AX naming corrections remain accepted from R4. Direct programmatic AX press/activation is unsupported by this environment's toolset (`read_screen` is read-only).
- **Read-Only Reset Preference Verification:** `defaults read PhotoTagger.NativeQA` returned `Domain 'PhotoTagger.NativeQA' not found` (suite is ephemeral or stored outside standard user domain). Visually confirmed reset state showed density **`M`**, Rail **`210.0 pt`**, Inspector **`288.0 pt`**, both inline.
- **Attempted-Write Recorder:** `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-NativeQA/keyword-write-events.jsonl` — **0 bytes / 0 lines**.
- **Repository Integrity:** `HEAD` = `b56336789caded50052bfc8aa3578505d4df8efd`; Git index empty; `default.profraw` preserved intact; no source/test edits, no builds, no UI tests, no commits/pushes.

**Returning control to ChatGPT for acceptance review.** Phase 02G.1 remains on **HOLD** and **Phase 02G.2 remains unauthorized**.
