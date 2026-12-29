# Photo Tagger — Phase 02G.1R4-V Independent Native Verification Recovery Report

**Date:** December 28, 2026
**Project:** Photo Tagging App Extreme (`Photo Tagger`)
**Design Direction:** FrameWork Studio
**Checkpoint:** Phase 02G.1R4-V (Independent Native Verification Recovery)
**Disposition:** **PHASE 02G.1R4-V — VERIFICATION BLOCKED**
**Acceptance Status:** HOLD — `BLOCKED_HUMAN` (Phase 02G.2 and 02G.3 remain unauthorized)

---

## 1. Repository & Build Verification (Task A)

- **Repository:** `/Users/andymarchant/Documents/Phototagger`
- **Branch:** `main`
- **HEAD:** `b56336789caded50052bfc8aa3578505d4df8efd`
- **Git index:** Empty (`git diff --cached --name-only` returned empty)
- **Preserved files:** All prior QA folders (`QA/Phase02/Phase02G1R3NativeQA/`, `QA/Phase02/Phase02G1R4NativeQA/`), existing modifications, and `default.profraw` preserved untouched.
- **Verified R4 Debug App Path:** `/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app`
- **Executable SHA-256 (`Contents/MacOS/Photo Tagger`):** `52ac5b32a68cf66d6568738e039c0a323f91d36c5d5ca4cebcad5f443378f05c` (exact match to R4 report)
- **Debug Dylib SHA-256 (`Contents/MacOS/Photo Tagger.debug.dylib`):** `6f26b282f56670a0f8347b812ed78bad5ee7c12b17515af2b9360cd908659aaf` (exact match to R4 report)
- **`Contents/Info.plist` SHA-256:** `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21` (exact match to R4 report)
- **Isolation Check:** Reused running `Photo Tagger · ISOLATED NATIVE QA` window with `-nativeTagQA -qaFixture sixMixed`. Normal user app was never attached or modified.
- **Attempted-Write Recorder:** `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/PhotoTagger-NativeQA/keyword-write-events.jsonl` — **0 bytes / 0 lines** after all R4-V interactions.

**Status:** **PASS**

---

## 2. Executive Summary of Results

| Task | Description | Status | Evidence / Notes |
|---|---|---|---|
| Task A | R4 binary hashes & isolation | **PASS** | Exact SHA-256 match; `ISOLATED NATIVE QA` reused; recorder 0 bytes |
| Task B | NQA-08 Escape investigation | **BLOCKED_HUMAN** | `Escape` did not dismiss drawers (or native `NSMenu` popup) under virtual-display `press_key("Escape")`; `.onExitCommand` present at `TagWorkspaceView.swift:132`. Requires physical-keyboard check on Display 0 |
| Task C | D4 keyboard & AX isolation | **PARTIAL** | Read-only AX modal hierarchy isolation verified in R4; direct AX activation unavailable in this environment |
| Task D | D3 drawer behavior | **PARTIAL** | Close (`×`) buttons dismissed both `Selection` and `Categories` drawers cleanly with 0 recorder bytes; Escape blocked by NQA-08 |
| Task E | D2 divider tracking | **PASS** | Inspector clamped cleanly to `240.0 pt`, Rail clamped cleanly to `298.0 pt` via direct divider drags |
| Task F | D5 feasible width clamp (`900 pt`) | **PASS** | Exact match: `Rail: 298.0 pt`, `Center: 360.0 pt`, `Inspector: 240.0 pt` (`298+360+240+2 = 900.0 pt`); screenshot saved |
| Task G | D6 collapsed pane access controls | **NOT PERFORMED** | Menu bar `View` shortcuts unavailable on virtual display background app |
| Task H | Responsive matrix (22 widths) | **PARTIAL** | Tested key boundaries with saved `298.0`/`240.0 pt` widths (`600`, `700`, `701`, `809`, `900`, `1,280`, `1,920`); remaining presets and default `210`/`288` sweep not performed |
| Task I | Reset Workspace Layout & restoration | **PARTIAL** | `1280 → 809 → 600 → 1280` restoration **PASS** (exact `298.0`/`240.0`/`740.0` restoration); `Reset Workspace Layout` menu item **BLOCKED_HUMAN** (virtual display cannot drive app's top macOS menu bar) |
| Task J | Isolated relaunch persistence | **BLOCKED_HUMAN** | Sandbox blocks `open -n ".../Photo Tagger.app"` (`kLSNoExecutableErr`); manual relaunch required |
| Task K | D9 accessibility | **PARTIAL** | All 4 R4 AX naming fixes previously verified; direct AX press/activation unsupported in toolset |
| Task L | `Football` filter provenance & multi-digit overflow | **PASS** (provenance) / **NOT PERFORMED** (multi-digit) | `Football` is synthetic seed data in `TaggerModel.swift:899`. No fixture available for `>= 10` overflow badge |

---

## 3. Task B — NQA-08 Escape Investigation

Reproduced systematically at `600.0 pt` measured workspace width (Light mode, recorder 0 bytes / 0 lines):

1. Opened `Selection` drawer (`x=99, y=120`) and pressed `Escape` immediately → **remained open**.
2. Clicked inside `Selection` drawer header (`x=220, y=120`) and pressed `Escape` → **remained open**.
3. Clicked `Selection` drawer `×` close button (`x=302, y=118`) → **dismissed cleanly**.
4. Opened `Categories` drawer (`x=36, y=120`) and pressed `Escape` immediately → **remained open**.
5. Clicked `Categories` drawer `×` close button (`x=121, y=118`) → **dismissed cleanly**.
6. Additional incidental observation during Task I: pressing `Escape` via virtual-display `press_key("Escape")` also **did not dismiss** the open native AppKit popup menu (`Tag workspace settings`), which had to be dismissed by clicking the window title bar.

**Source Inspection (`PhotoTaggerApp/TagWorkspaceView.swift`):**
- Line `132` attaches `.onExitCommand { closeDrawer() }` to the outer `ZStack`.
- There is no `.onKeyPress(.escape)` and no `.keyboardShortcut(.cancelAction)` in `TagWorkspaceView.swift`.

**Objective Diagnosis:**
Because virtual-display `press_key("Escape")` failed to dismiss both SwiftUI drawers **and** a native `NSMenu` popup, this environment cannot conclusively separate **tool-level `Escape` delivery limitation** from **SwiftUI responder-chain routing** (`.onExitCommand` not reached). No source defect is claimed; physical-keyboard verification on Display 0 is required to close **NQA-08**.

---

## 4. Task E & Task F — Divider Tracking (D2) & Feasible Width Clamp (D5)

Tested at measured `900.0 pt (achieved)` in Light mode:

1. **Before drag:** `Rail: drawer` (saved `252.0 pt`), `Center: 519.0 pt`, `Inspector: inline 380.0 pt`, `Tier: inline`.
2. **Dragged `Selection Inspector width` divider right** (`x=270, y=300` → `x=400, y=300`):
   - Inspector clamped cleanly to **`240.0 pt`**.
   - Category Rail automatically returned inline at its saved **`252.0 pt`**.
3. **Dragged `Category Rail width` divider right** (`x=131, y=300` → `x=250, y=300`) past the `300 pt` preferred maximum:
   - Read back via `client:read_screen`:
     - `Requested: 900.0 pt`
     - `Measured:  900.0 pt  (achieved)`
     - `Rail:       inline 298.0 pt`
     - `Center:     360.0 pt`
     - `Inspector:  inline 240.0 pt`
     - `Tier:       inline`
   - Mathematical verification: `298.0 + 360.0 + 240.0 + 2.0 (dividers) = 900.0 pt`. Exact match.
   - Evidence screenshot: `QA/Phase02/Phase02G1R4Verification/Screenshots/r4v_d5_900_clamp_298.png`

**Status:** **PASS**

---

## 5. Task H — Responsive Matrix Readings (Saved Widths: Rail `298.0 pt`, Inspector `240.0 pt`)

| Preset | Requested | Measured | Rail | Center | Inspector | Tier | Math Check |
|---|---|---|---|---|---|---|---|
| `600` | `600.0 pt` | `600.0 pt (achieved)` | `drawer` | `600.0 pt` | `drawer` | `drawer (<= 700 pt)` | Exact |
| `700` | `700.0 pt` | `700.0 pt (achieved)` | `drawer` | `700.0 pt` | `drawer` | `drawer (<= 700 pt)` | Exact |
| `701` | `701.0 pt` | `701.0 pt (achieved)` | `drawer` | `460.0 pt` | `inline 240.0 pt` | `inline` | `460+240+1 = 701` |
| `809` | `809.0 pt` | `809.0 pt (achieved)` | `drawer` | `568.0 pt` | `inline 240.0 pt` | `inline` | `568+240+1 = 809` |
| `900` | `900.0 pt` | `900.0 pt (achieved)` | `inline 298.0 pt` | `360.0 pt` | `inline 240.0 pt` | `inline` | `298+360+240+2 = 900` |
| `1,280` | `1280.0 pt` | `1280.0 pt (achieved)` | `inline 298.0 pt` | `740.0 pt` | `inline 240.0 pt` | `inline` | `298+740+240+2 = 1280` |
| `1,920` | `1920.0 pt` | `1920.0 pt (achieved)` | `inline 298.0 pt` | `1380.0 pt` | `inline 240.0 pt` | `inline` | `298+1380+240+2 = 1920` |

**Not performed in this pass:** `699`, `740`, `741`, `859`, `860`, `861`, `960`, `961`, `962`, `1,041`, `1,042`, `1,139`, `1,140`, `1,141`, `1,440`, and default `210`/`288` matrix sweep (because `Reset Workspace Layout` menu bar item was inaccessible in background virtual display mode).

---

## 6. Task I — Restoration Cycle & Reset Workspace Layout

- **Restoration cycle (`1280 → 809 → 600 → 1280`) with saved widths (`298.0`/`240.0 pt`):**
  - `1280`: `Rail: inline 298.0 pt`, `Center: 740.0 pt`, `Inspector: inline 240.0 pt`, `Tier: inline`
  - `809`: `Rail: drawer`, `Center: 568.0 pt`, `Inspector: inline 240.0 pt`, `Tier: inline`
  - `600`: `Rail: drawer`, `Center: 600.0 pt`, `Inspector: drawer`, `Tier: drawer (<= 700 pt)`
  - `1280` (restored): `Rail: inline 298.0 pt`, `Center: 740.0 pt`, `Inspector: inline 240.0 pt`, `Tier: inline` — **PASS**
- **Reset Workspace Layout (`TagWorkspaceLayout.swift:208-211`):** Exposed only via macOS top menu bar (`NotificationCenter` `.tagWorkspaceReset`), not inside the in-window `Tag workspace settings` gear menu (`Keep on top`, `Choose Library...`, `Reload keywords from library`). Because the virtual display controls the app in the background while the top menu bar belongs to Display 0's frontmost app, clicking `Reset Workspace Layout` is **BLOCKED_HUMAN**.

---

## 7. Task L — `Football` Saved Filter Provenance

Verified read-only in `PhotoTaggerApp/TaggerModel.swift:899`:

```swift
var filters = [SavedFilter(name: "Football", expression: .has("Sports - Football"), createdAt: base)]
```

Located inside `UITestLaunch.seededFilters`. It is synthetic/test seed data, **not** leaked user data from the real saved filters file.

**Status:** **PASS**

---

## 8. Preserved Safety & Human Actions Required

- **Recorder verification:** `keyword-write-events.jsonl` = **0 bytes / 0 lines**.
- **Source/Git integrity:** Zero production source or test changes; `HEAD` unchanged (`b56336789caded50052bfc8aa3578505d4df8efd`); empty index; `default.profraw` intact.
- **Required manual checks on Display 0 (to unblock acceptance):**
  1. Press physical `Escape` with `Selection` and `Categories` drawers open (immediately, after `Tab`, and after `Shift-Tab`) in Light and Dark modes to definitively resolve **NQA-08**.
  2. Click `View` → `Reset Workspace Layout` in the app's menu bar and confirm restoration to `210 pt` / `288 pt` / both visible / `Medium` density.
  3. Toggle `Show/Hide Category Rail` and `Show/Hide Selection Inspector` from the menu bar to finish **D6**.
  4. Quit and relaunch the isolated R4 app using:
     `open -n "/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app" --args -nativeTagQA -qaFixture sixMixed`
     to verify persisted layout widths across relaunch (**Task J**).

**Returning control to ChatGPT.** Phase 02G.1 remains on **HOLD (`BLOCKED_HUMAN`)**.
