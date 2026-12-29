# Photo Tagger — Phase 02G.1R5 Independent Native QA Report

**Date:** December 28, 2026
**Project:** Photo Tagging App Extreme (`Photo Tagger`)
**Design Direction:** FrameWork Studio
**Checkpoint:** Phase 02G.1R5 — Independent Native Regression (`NQA-10` / `NQA-02B`)
**Disposition:** **PASS for all testable `+2` native regression checks; multi-digit overflow fixture unavailable in `NativeQAFixtureKind`**
**Acceptance Status:** **HOLD (`BLOCKED_HUMAN`)** — Returned to ChatGPT for Phase 02G.1 acceptance review (Phase 02G.2 and 02G.3 remain unauthorized)

---

## 1. Build Identity & Repository Integrity

- **Verified R5 Debug Build (`02G1R5HV-20261229T034355Z`):**
  - App path: `/Users/andymarchant/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R5HV-20261229T034355Z/Debug/Build/Products/Debug/Photo Tagger.app`
  - Launcher SHA-256: `661cdfcc02a4cfbca8f4f23e76f12196627d10e0839139a50c5fd453a2c26a07` (EXACT MATCH)
  - Debug dylib SHA-256: `ec8e595861a81335336b035625ae92403a05cf512bd1c753dd8a601221a2c8c0` (EXACT MATCH)
  - `Info.plist` SHA-256: `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21` (EXACT MATCH)
- **Launch Isolation:** Verified window title **`Photo Tagger · ISOLATED NATIVE QA`**, synthetic fixtures (`sixMixed` default), and synthetic library path (`/synthetic/PhotoTagger-NativeQA.photoslibrary`).
- **Attempted-Write Recorder:** `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-NativeQA/keyword-write-events.jsonl` — **0 bytes / 0 lines** before and after all QA steps.
- **Repository Baseline (unchanged):**
  - `HEAD`: `b56336789caded50052bfc8aa3578505d4df8efd`
  - Git index: **empty (0 staged files)**
  - `default.profraw`: **intact (0B, Dec 28 18:52)**
  - Zero source edits, test edits, rebuilds, UI tests, installs, commits, pushes, or real Photos operations.

---

## 2. 9-Step R5 Overflow Badge Regression Results (`NQA-10` / `NQA-02B`)

| # | Check | Result | Evidence / Notes |
|---|---|---|---|
| 1 | Fresh isolated launch (`Light`, `M`, `sixMixed`, customized persisted `300.0 / 380.0`) | **PASS** | `+2` complete, unclipped (`01_fresh_launch_light_M.png`, `crop_01_fresh_launch_light_M.png`). |
| 2 | Reset Workspace Layout (`View → Reset Workspace Layout` on Display 0) | **PASS** | Default widths restored (`1920.0 pt` measured: Rail `210.0 pt`, Center `1420.0 pt`, Inspector `288.0 pt`, inline, Density `M`). `+2` complete, unclipped (`02_after_reset_layout_dark.png`, `02_after_reset_readout_dark.png`, `crop_02_after_reset_layout_dark.png`). |
| 3 | Density `S` / `M` / `L` (`sixMixed`) | **PASS** | `+2` complete, unclipped in `S` (`03_density_S_light.png`), `M` (`01_fresh_launch_light_M.png`), and `L` (`03_density_L_light.png`). |
| 4a | Fixture: `0 selected` | **PASS** | No thumbnails, no badge shown. |
| 4b | Fixture: `1 selected · applied` | **PASS** | 1 thumbnail, no overflow badge shown. |
| 4c | Fixture: `6 selected · mixed thumbnails` | **PASS** | 2 thumbnails + 2 placeholders + complete `+2`. |
| 4d | Fixture: `6 selected · no thumbnails` (`thumbnailsUnavailable`) | **PASS** | 4 placeholders + complete `+2` (`04_fixture_thumbnails_unavailable_dark.png`, `crop_04_unavailable_dark.png`). |
| 4e | Fixture: multi-digit overflow (`+10` / larger counts) | **BLOCKED_HUMAN** (gap / fixture unavailable) | `NativeQAFixtureKind` in `PhotoTaggerApp/NativeQA.swift` only defines `0`, `1`, or `6` selected items (`+2` maximum). Multi-digit overflow cannot be selected via the native QA fixture picker without source changes (prohibited during QA). |
| 5 | Continuous resizing (`1920`, `1280`, `960`, `741`, `600`) | **PASS** | `+2` complete, unclipped at `1280` (`05_resize_1280_dark.png`), `960` (`05_resize_960_clean_dark.png`), `741` exact `360.0 pt` minimum center (`05_resize_741_dark.png`, `crop_05_resize_741_dark.png`), and `600` drawer tier (`05_resize_600_dark.png`, `crop_05_resize_600_dark.png`). |
| 6 | Light / Dark appearance | **PASS** | `+2` complete, unclipped in Light (`01_fresh_launch_light_M.png`) and Dark (`06_dark_mode_M.png`). |
| 7 | Workspace navigation and return (`Tag → Filters → Review → Tag`) | **PASS** | `+2` complete, unclipped upon return (`07_after_navigation_dark.png`). |
| 8 | Isolated relaunch (Display 0 quit & relaunch after Reset Workspace Layout) | **PASS** | Window title `ISOLATED NATIVE QA`, Dark appearance preserved, default `M` density & widths preserved, `+2` complete and unclipped (`08_after_relaunch_dark.png`, `crop_08_after_relaunch_dark.png`). |
| 9 | Repeated reset/resize cycle (`1920 → 700 → 1440 → 860 → 1920`) | **PASS** | `+2` complete, unclipped after repeated cycle (`09_repeated_resize_1920_dark.png`). |

---

## 3. Verification Scope & Limitations

- **Direct Fix Confirmation (`+2`):** Under the exact R4-H failure conditions (Reset Workspace Layout followed by isolated relaunch, plus Density S/M/L, Light/Dark, navigation, and narrow widths down to `360.0 pt` minimum center and `600.0 pt` drawer tier), **`NQA-10` did not reproduce**. Every captured crop (`crop_02_after_reset_layout_dark.png`, `crop_08_after_relaunch_dark.png`, `crop_05_resize_741_dark.png`) shows the full `+2` badge with clean trailing space before the Selection Inspector divider.
- **Unverified Item (disclosed):** Multi-digit overflow badge rendering was **not** exercisable in native QA because `NativeQAFixtureKind` has no fixture with `> 6` selected items (14+ selected items would be required for `+10`).
- **Environment Constraints:** Sandbox `open -n` returned `kLSNoExecutableErr` (`-10827`), and background mode cannot click Photo Tagger's top menu bar; Andy performed the initial isolated launch, **View → Reset Workspace Layout**, and the final isolated relaunch manually on Display 0 while Gemini captured and verified every resulting screenshot and crop.
- **Previously Accepted Evidence (not reopened):** 22-width default matrix, customized boundary checks, D2/D5 clamp, D4 pointer safety, recorder control, AX isolation/naming, NQA-07/08/09, and Release QA exclusion remain preserved from prior reports.

---

## 4. Evidence Inventory (`QA/Phase02/Phase02G1R5NativeQA/Screenshots/`)

- **Full-window screenshots:** `01_fresh_launch_light_M.png`, `02_after_reset_layout_dark.png`, `02_after_reset_readout_dark.png`, `03_density_S_light.png`, `03_density_L_light.png`, `04_fixture_thumbnails_unavailable_dark.png`, `05_resize_1280_dark.png`, `05_resize_960_dark.png`, `05_resize_960_clean_dark.png`, `05_resize_741_dark.png`, `05_resize_600_dark.png`, `06_dark_mode_M.png`, `07_after_navigation_dark.png`, `08_after_relaunch_dark.png`, `09_repeated_resize_1920_dark.png`
- **Cropped badge screenshots:** `crop_01_fresh_launch_light_M.png`, `crop_02_after_reset_layout_dark.png`, `crop_04_unavailable_dark.png`, `crop_05_resize_600_dark.png`, `crop_05_resize_741_dark.png`, `crop_08_after_relaunch_dark.png`

**Returning control to ChatGPT for Phase 02G.1 acceptance review.** Phase 02G.2 and 02G.3 remain unauthorized pending acceptance.
