# Phase 02G.1R4 — Independent Native QA Report

**Date:** December 28, 2026
**QA Reviewer:** Gemini (native macOS UI, accessibility, and screenshot QA)
**Repository:** `/Users/andymarchant/Documents/Phototagger` (`main`, HEAD `b56336789caded50052bfc8aa3578505d4df8efd`, index empty)
**Disposition:** **`PHASE 02G.1R4 — NATIVE QA BLOCKED`**
**Note:** All R4 corrective visual/safety gates (**NQA-02B**, **NQA-07**, **D4 pointer safety**, **D4 AX isolation**, **D4 positive control**, **AX naming**, and the **remaining 3 workspaces**) **PASSED** natively. Disposition is `BLOCKED` (not `PASS`) strictly because `Escape` did not dismiss the `Selection` drawer after `Tab`/`Tab` in this run, and full matrix/relaunch/reset/D5 items remain unperformed and cannot be waived. No acceptance is granted; Phase 02G.2/02G.3 remain unauthorized.

## 1. Verified R4 Application Identity & Isolation

- App path: `/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app`
- Executable `Contents/MacOS/Photo Tagger` SHA-256: `52ac5b32a68cf66d6568738e039c0a323f91d36c5d5ca4cebcad5f443378f05c` (exact match)
- Debug dylib `Contents/MacOS/Photo Tagger.debug.dylib` SHA-256: `6f26b282f56670a0f8347b812ed78bad5ee7c12b17515af2b9360cd908659aaf` (exact match)
- `Contents/Info.plist` SHA-256: `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21` (exact match)
- Window title confirmed: `Photo Tagger · ISOLATED NATIVE QA`
- Utility window opened via `Control+Option+Command+Q`: `Isolated QA Controls` (reusable single window; fixture selector, recorder reset, recorder path, 22 width presets, numeric field, and live measured layout readout)
- Recorder path: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-NativeQA/keyword-write-events.jsonl`
- Normal Photos library untouched. No production source files modified. No builds run.
- Sandbox note: Launching `.app` bundles via `client:run_command` (`open -n`) fails with `kLSNoExecutableErr` (sandbox restriction). Andy launched the verified R4 Debug app manually in isolated mode before QA resumed. An accidental normal Photo Tagger window opened prior to manual launch was not interacted with.

## 2. Results Summary

| Check | Status | Evidence / Notes |
|---|---|---|
| **Task A — R4 Binary identity & isolation** | **PASS** | All three SHA-256 hashes match R4 report exactly; `ISOLATED NATIVE QA` title; synthetic fixtures active. |
| **Task B — QA Utility Controls** | **PASS** | Opened via `⌃⌥⌘Q`; live measured width readouts (`1920.0`, `860.0`, `600.0 pt`), 22 presets, reset button, fixture selector all verified. |
| **Task C1 / NQA-07 — Focus-ring bleed (Light & Dark)** | **PASS** | Pre-focused `Filter...` and `New keyword`, then opened Inspector and Category drawers in both Light and Dark at `600.0 pt`. **Zero** blue focus ring bleed above either drawer (`02_`, `03_`, `04_`, `05_`). Focus ring cleanly restored after dismissal. |
| **Task C2 — Keyboard isolation** | **PARTIAL** | `Tab`, `Tab`, `Escape` while Inspector drawer was open recorded **0 bytes / 0 lines** (zero background activation). However, `Escape` **did not dismiss** the Inspector drawer after `Tab`/`Tab` — needs targeted follow-up check (key-window / focus state). |
| **Task C3 — AX modal isolation** | **PASS (read-only AX)** | Live `read_screen` AX tree while Inspector drawer was open contained **only** the drawer (`Selection`, `Close Selection drawer`, `SELECTION`, `6 selected`, `No keywords yet`) plus window controls. Background controls were **100% excluded** from the AX tree. Direct AXPress invocation against excluded controls is not supported by this tool environment. |
| **Task C4 — D4 pointer safety (Light & Dark, both drawers)** | **PASS** | At measured `600.0 pt`, clicking outside both Inspector and Category drawers over background keyword tiles (`Events - Sample Gathering`, `Objects - Studio Camera`) dismissed each drawer cleanly with **0 bytes / 0 lines** recorded in all four runs. |
| **Task C5 — D4 positive control** | **PASS** | Intentional click on `Nature - Fictional Meadow` logged both `attempted` and `accepted` for `SYNTHETIC-ASSET-1` through `SYNTHETIC-ASSET-6` (`d4_positive_control_r4.jsonl`). |
| **Task D / NQA-02B — Overflow badge** | **PASS** | `+2` badge is **completely visible** with zero clipping in Dark (`1920`, `600`) and Light (`860`, `600`). Horizontal `AXScrollBar` (`182x19` in R3) is **gone**. Confirmed in `crop_r4_nqa02b_thumbstrip.png`. Multi-digit overflow native check: **NOT PERFORMED** (no existing synthetic fixture with ≥14 selected items). |
| **Task E — Accessibility naming** | **PASS** | All four R4 naming fixes verified live in `read_screen`: `AXRadioGroup "Keyword density"` (no duplicate), `AXTextField "New keyword"`, `AXMenuButton "Tag workspace settings"`, and all 6 workspace tabs expose native `AXButton` (`Tag` shows `Selected`). |
| **Task F — R3 regression checks (NQA-01..06)** | **PASS (sampled)** | Compact header (NQA-01), leading inspector alignment (NQA-03), `+2` accounting (NQA-02), and density AX (NQA-05) remain intact. NQA-04 divider drag and NQA-06 static evidence carried from R3 (not re-run in R4). |
| **Task G — D2 Divider tracking** | **NOT PERFORMED (R4)** | Not re-measured in R4 (passed in R3; Inspector clamped to `380.0 pt`). |
| **Task H — D3 Drawer behavior** | **PARTIAL** | Outside-click dismissal, modal AX exclusion, and zero focus-ring bleed passed. `Escape` dismissal failed to close the Inspector drawer after `Tab`/`Tab`; Close button click and mutual exclusion not re-run in R4. |
| **Task I — D5 Feasible-width clamp (900 pt / 240 pt)** | **NOT PERFORMED** | Deferred to follow-up completion pass. |
| **Task J — D6 Collapsed pane access** | **PARTIAL** | `Categories` and `Selection` buttons cleanly reachable without overlap at `600.0 pt` and `860.0 pt`. Manual hide/show persistence not re-tested. |
| **Task K — Complete 22-width responsive matrix** | **PARTIAL** | Natively measured in R4: `600.0 pt` (`achieved`, both drawers), `860.0 pt` (`achieved`, rail drawer / center `479.0` / inspector `380.0` inline), `1920.0 pt` (rail `252.0` / center `1286.0` / inspector `380.0` inline). Remaining 19 presets and default-width (`210`/`288`) matrix **NOT PERFORMED**. |
| **Task L — Reset & isolated relaunch persistence** | **NOT PERFORMED** | Deferred (cannot relaunch `.app` from command sandbox). |
| **Task N — Shared shell (all 6 workspaces)** | **PASS** | `Intelligence`, `Review`, and `Dashboard` verified in R4 (clean render, zero Tag leakage); Tag state (`Nature - Fictional Meadow`, `6/6`, `860.0 pt`) preserved on return. `Filters` and `Settings` verified in R3 (clean render; `Filters` showed a `Football` saved filter). |

## 3. Evidence Artifacts (`QA/Phase02/Phase02G1R4NativeQA/`)

- `d4_positive_control_r4.jsonl`
- `Screenshots/01_r4_initial_wide_dark.png`
- `Screenshots/02_r4_nqa07_inspector_drawer_dark_no_bleed.png`
- `Screenshots/03_r4_nqa07_categories_drawer_dark_no_bleed.png`
- `Screenshots/04_r4_nqa07_inspector_drawer_light_no_bleed.png`
- `Screenshots/05_r4_nqa07_categories_drawer_light_no_bleed.png`
- `Screenshots/06_r4_return_tag_860_light.png`
- `Screenshots/crop_r4_nqa02b_thumbstrip.png`

## 4. Open Items Before Final Phase 02G.1 Acceptance

1. **Investigate `Escape` dismissal after `Tab`/`Tab`** on the open Inspector drawer (verify whether focus/key-window state prevented dismissal).
2. **Complete unperformed native checks:** remaining 19 width presets + default (`210`/`288`) matrix, D2 1:1 displacement measurement, D5 `900 pt` / `240 pt` rail clamp to `298 pt`, Reset Workspace Layout, isolated relaunch persistence, and drawer Close-button / mutual-exclusion checks.
3. **Investigate `Filters` saved `Football` entry** observed in R3 (confirm whether normal app-local state leaked into QA or is fixture data).
4. **Deferred V-003:** Release `-uiTesting` path untouched; deferred to integration verification.

## 5. User Data Impact & Git State

- Zero production source or test modifications.
- Zero real Photos operations.
- Zero normal preference mutations.
- All previous R3 evidence preserved untouched.
