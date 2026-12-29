# Phase 02G.1R3 — Independent Native QA Report

**Date:** December 28, 2026
**QA Reviewer:** Gemini (native macOS UI, accessibility, and screenshot QA)
**Repository:** `/Users/andymarchant/Documents/Phototagger` (`main`, HEAD `b56336789caded50052bfc8aa3578505d4df8efd`, index empty)
**Disposition:** **`PHASE 02G.1R3 — INDEPENDENT NATIVE QA FAIL`**
**Acceptance:** HOLD — returned to ChatGPT and Andy for architectural review. No production source files were modified, no builds were run, no real Photos operations occurred, and Phase 02G.2 is not authorized.

## 1. Verified Binary Identity & Isolation

- App path: `~/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R3-20261228T144916Z/Debug/Build/Products/Debug/Photo Tagger.app`
- Launcher SHA-256: `2b95dc055dd6f5046be8e8d4a143e14d8e79924efecc66f616e27a1dc8d912d5` (exact match to `PHASE_02G1R3_IMPLEMENTATION_REPORT.md`)
- Debug dylib SHA-256: `4d6006ab3b7a863ffb02300fe689e1d534483f192058de179fbc27280bb496f1` (exact match)
- Window title confirmed: `Photo Tagger · ISOLATED NATIVE QA`
- Utility window opened via `Control+Option+Command+Q`: `Isolated QA Controls` (reopen works; displays fixture selector, recorder reset, recorder path, 22 width presets, numeric field, and live measured layout readouts)
- Recorder path: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-NativeQA/keyword-write-events.jsonl`
- Normal Photos library untouched. No normal preferences modified.

## 2. Results Summary

| Check | Status | Evidence / Notes |
|---|---|---|
| **Priority 0 — Identity & isolation** | **PASS** | Exact SHA-256 hashes verified; `ISOLATED NATIVE QA` title; synthetic fixtures active. |
| **D4 — Inspector drawer click-through (Light, 600 pt)** | **PASS** | Clicked background tile `Events - Sample Gathering`; drawer dismissed; **0 bytes / 0 lines** in recorder. |
| **D4 — Categories drawer click-through (Light, 600 pt)** | **PASS** | Clicked background tile `Objects - Studio Camera`; drawer dismissed; **0 bytes / 0 lines** in recorder. |
| **D4 — Inspector drawer click-through (Dark, 600 pt)** | **PASS** | Clicked background tile `Events - Sample Gathering`; drawer dismissed; **0 bytes / 0 lines** in recorder. |
| **D4 — Categories drawer click-through (Dark, 600 pt)** | **PASS** | Clicked background tile `Objects - Studio Camera`; drawer dismissed; **0 bytes / 0 lines** in recorder. |
| **D4 — Synthetic positive control** | **PASS** | Intentional click on `Nature - Fictional Meadow` logged `attempted` + `accepted` for `SYNTHETIC-ASSET-1` through `SYNTHETIC-ASSET-6` (archived in `d4_positive_control_light.jsonl`). |
| **D4 — Keyboard/AX drawer activation isolation** | **NOT PERFORMED** | Pointer click-through verified only. |
| **NQA-01 — Header height (Light & Dark, wide & narrow)** | **PASS** | Single-row compact toolbar at 1920/1280 pt; wraps cleanly to 2 rows at 600/700/740/741 pt. Old ~240 pt vertical gap is gone. |
| **NQA-02 — Fixture thumbnail refresh (no stale images)** | **PASS** | Switching `sixMixed` → `thumbnailsUnavailable` → `sixUnapplied` updated all 4 slots immediately (placeholders ↔ colored synthetic tiles). |
| **NQA-02 — Overflow badge accounting (AX)** | **PASS** | AX tree shows 4 tiles (2 unavailable + 2 thumbnails in `sixMixed`) plus `AXStaticText "2 more selected photos"` (= 6 total). |
| **NQA-02 — Overflow badge rendering (visual)** | **FAIL** | Visually clips `+2` to **`+`** (right edge of `2` cut off) in `sixMixed`, `thumbnailsUnavailable`, and `sixUnapplied`. AX geometry confirms `AXStaticText` is constrained to **`13x13` pt** beside a horizontal `AXScrollBar` (`182x19`). Confirmed in `crop_nqa02_thumbstrip.png`. |
| **NQA-03 — Inspector alignment (initial, after drag, Light & Dark)** | **PASS** | Inspector content (`SELECTION`, `6 selected`, keyword row) remains cleanly pinned top-leading in both appearances and after divider drag. |
| **NQA-04 — Divider focus highlight after pointer drag** | **PASS** | Dragged Inspector divider left smoothly; clamped to **380.0 pt** max; no retained blue focus ring after pointer drag ended. |
| **NQA-05 — Density Picker accessibility** | **PASS** | Old `0x0` `AXStaticText` is gone. `S`/`M`/`L` exposed at `24` pt height. Minor cosmetic note: `AXRadioGroup` name is doubled (`"Keyword density, Keyword density"`). |
| **NQA-06 — Frame autosave key isolation** | **PASS (static)** | `PhotoTaggerApp.swift:181` uses `"PhotoTaggerPanel.NativeQA"` exclusively when `NativeQALaunch.current.isEnabled` is true (distinct from normal `"PhotoTaggerPanel"`). Still writes to standard defaults domain under the QA-only key. |
| **NEW NQA-07 — Focus-ring bleed over drawers (Light & Dark)** | **FAIL** | AppKit `NSTextField` blue focus ring on `Filter...` bleeds visually **on top of** both the open Inspector drawer and open Category drawer in both Light and Dark appearances (`02_`, `03_`, `06_`). |
| **D2 — Divider tracking & clamping** | **PASS** | Inspector divider dragged smoothly and clamped at `380.0 pt` max. |
| **D9 — General accessibility checks** | **PARTIAL** | Dividers exposed at `7` pt drag target; `Remove <keyword>` labeled clearly. Minor gaps: `New keyword` `AXTextField` has no label; gear menu labeled `"Gear Shape"`; workspace tabs exposed as `AXUnknown`. |
| **Responsive widths sampled** | **PARTIAL** | Verified exact achieved measurements at `600`, `700` (both drawer), `740` (rail 252 inline / center 487 / inspector drawer), `741` (rail drawer / center 360 / inspector 380 inline), `1280` (rail 252 / center 646 / inspector 380 inline — exact restoration), `1920`. Remaining presets, default-width matrix, and relaunch persistence were not performed. |
| **Reset defaults & isolated relaunch** | **NOT PERFORMED** | Deferred to follow-up session after NQA-02/NQA-07 fix. |
| **Shared-shell navigation** | **PARTIAL** | `Tag`, `Filters`, and `Settings` inspected with zero Tag-specific customization leakage. `Intelligence`, `Review`, and `Dashboard` not performed. Note: `Filters` displayed a `Football` saved filter in the sidebar (investigate whether normal or QA defaults). |

## 3. Evidence Artifacts

- `QA/Phase02/Phase02G1R3NativeQA/d4_positive_control_light.jsonl`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/01_initial_wide_light.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/02_d4_inspector_drawer_open_light.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/03_d4_categories_drawer_open_light.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/04_wide_dark.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/05_after_divider_drag_dark.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/06_d4_inspector_drawer_dark.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/07_fixture_six_unapplied_dark.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/08_width_741_dark.png`
- `QA/Phase02/Phase02G1R3NativeQA/Screenshots/crop_nqa02_thumbstrip.png`

## 4. Recommended Next Corrections (for Codex / ChatGPT Review)

1. **NQA-02 (overflow badge clipping):** Ensure the `+\(overflow)` label in the selection thumbnail strip has sufficient width / `fixedSize()` or sits outside the horizontal `ScrollView` so `+2` never clips to `+` and no unnecessary `AXScrollBar` (`182x19`) appears under the 4-tile strip.
2. **NQA-07 (focus-ring bleed over drawers):** Clear or resign first-responder focus (or clip/suppress the AppKit focus ring) on background text fields (`Filter...`, `New keyword`) whenever a temporary drawer is presented.
3. **Minor AX polish (optional, non-blocking):** Remove duplicate `"Keyword density"` label (`AXRadioGroup`), add an accessibility label to the `New keyword` text field, and rename the `"Gear Shape"` menu button to a descriptive label.
4. **Re-run remaining coverage** after the fix: full 22-width matrix, `Reset`, isolated relaunch persistence, keyboard/AX drawer isolation, and `Intelligence` / `Review` / `Dashboard` tabs.
