# Phase 01 Corrective Regression QA Report

> **Superseded for acceptance:** This report predates Andy's final human acceptance. Use [`PHASE_01_FINAL_ACCEPTANCE.md`](PHASE_01_FINAL_ACCEPTANCE.md) for accepted D1–D5 outcomes and the current screenshot gap. Its source-only D6/D7 attribution remains relevant, with D7 Phase 01 contribution unresolved.

Date: 2026-12-28 · QA: Claude · Status: `BLOCKED_HUMAN`
Historical evidence preserved unchanged: `QA/PHASE_01_INDEPENDENT_QA_REPORT.md` (FAIL) and the 55 screenshots in `QA/Phase01/Screenshots/`.

## Summary

This session had no tool that can click, resize, or screenshot the running app. It also could not toggle macOS appearance, VoiceOver, or accessibility settings safely. **No graphical check was performed and no corrective screenshot was captured.** `QA/Phase01/Corrective/Screenshots/` was not created because it would be empty.

Only the following was done: source review, a check of the running build, and a comparison against the handoff. D1–D5 therefore have no GUI verdict. Static review found no blocking defect, but it found three risks and one possible spec mismatch (D4) that need a human or GUI session.

## Evidence classes

**Verified observations (this session)**

- The Xcode-launched process (PID 32812, started 00:27:30) runs the DerivedData Debug binary built at 00:27:30. That is later than the last edits to `AppearanceControls.swift` (00:20), `AppNavigation.swift` (00:19), `FrameWorkDesignSystem.swift` (00:21) and `ContentViews.swift` (00:19). The running app is therefore the corrected build.
- macOS is currently Dark (`AppleInterfaceStyle = Dark`). I changed no settings.
- `FrameWorkTheme` now resolves System through `NSApp.effectiveAppearance`, falling back to the SwiftUI environment. `preferredColorScheme(nil)` is applied for System (`FrameWorkDesignSystem.swift:144-154`).
- Selected nav label uses `fixedSize(horizontal: true)`. Compact threshold is `width < 860` (`AppNavigation.swift:82-86`, `ContentViews.swift:75`).
- Nav buttons set label, value ("Selected" and/or "N items ready to apply") and the `.isSelected` trait (`AppNavigation.swift:96-99`). Each button also has a `.help` tooltip.
- The appearance control is a single `Menu` with System/Light/Dark items and a checkmark on the current one. Its accessibility name is "Appearance" and its value is the current choice (`AppearanceControls.swift:8-46`).
- `LibraryStatusSummary` is always in the toolbar and has accessibility labels for the ready, unavailable and loading states.
- The native commands are `CommandGroup(after: .toolbar)` and contain the three items directly (`AppearanceControls.swift:51-69`). They are not nested.

**Developer-reported, not re-verified:** build passed, five `AppearancePreferenceTests` passed, D6/D7 baseline diff against `751c2f7`. I did not re-run them. `GetTestList`/`RunSomeTests` were not used because the handoff asks for GUI QA.

**Assumptions:** none are relied on for a verdict.

## Results D1–D5

| Item | Verdict | Basis |
|---|---|---|
| D1 System appearance | **BLOCKED** (not verified) | Fix is plausible. `NSApp.effectiveAppearance` is app-level and should not be changed by the window-level `preferredColorScheme` override. No transition was observed. |
| D2 Responsive navigation | **BLOCKED** (not verified) | Code intent is correct. No width was tested. |
| D3 Accessibility | **BLOCKED** (not verified) | Modifiers are present. The tree was not inspected and VoiceOver was not run. |
| D4 Appearance menus | **BLOCKED**, with a possible spec mismatch | See R2. |
| D5 Library status | **BLOCKED** (not verified) | Status is always present. Compact behaviour was not observed. |

## Risks to check in the GUI

- **R1 (D1, live following):** `NSApp.effectiveAppearance` is not observable. Live System following relies on SwiftUI re-evaluating `FrameWorkTheme.body` when the environment `colorScheme` changes. If that does not happen while a forced preference was just removed, the palette could stay stale until the next state change. Needs an actual macOS Light↔Dark flip with System selected.
- **R2 (D4 structure):** The handoff expects **View > Appearance > System / Light / Dark**. The code places the three items flat in the View menu after the toolbar group, with no "Appearance" submenu or heading. There are no redundant submenus, but it also does not match the stated structure. Check the View menu. If it reads as three unlabeled items, record it as a defect or as an accepted design decision.
- **R3 (D2/D5, 600 pt overlap):** At compact widths the nav shows five icons and one labelled button. The full-width status capsule ("N keywords") and the appearance selector (icon, title, chevron) keep their expanded size. A rough estimate puts them near the 600 pt budget, so overlap or clipping at 600–700 pt is plausible. Test 600/700/859 pt, and also with a large library count.
- **R4 (D3):** `.accessibilityElement(children: .ignore)` is applied to the Appearance `Menu` and to the nav buttons. Confirm that VoiceOver still exposes the button/menu role and "press" action. The nav value says "Selected" while the `.isSelected` trait is also set, so selected items may be announced twice.
- **R5 (D5):** The healthy status has no `.help` tooltip. Only the unavailable state has one. The handoff asks for meaningful tooltips.

## D6 / D7 disposition

- **D6 (Tag controls): deferred, unresolved.** The developer-reported diff shows only an accessibility identifier changed since baseline. No resize was tested, so whether the shared shell worsens it is unknown.
- **D7 (Filters pane width): deferred, unresolved. Not classified as pre-existing.** The side-by-side preview action may widen intrinsic content. R3 shows the shared toolbar could also reduce the usable minimum width, so attribution is open. No redesign was done.

## Acceptance criteria and functional regression

No acceptance criterion was passed or failed this session. All 16 GUI checks remain 0/16 and every functional regression check remains not performed, including:

- Tag filter text, Filters selections, Intelligence results and Settings personalization preservation.
- Live photo and keyword counts, and appearance persistence.
- Review decisions and Undo with isolated fixtures.

Safe isolated fixtures were not located or used. No production Photos data or personalization was touched.

## Defects

- **Confirmed remaining defects:** none newly confirmed. D1–D4 from the historical report are neither confirmed fixed nor re-confirmed.
- **Newly introduced regressions:** none observed. R1–R5 are unverified risks.

## Screenshot inventory

- Corrective screenshots: **none** (0 of the required set).
- Historical: 55 files, unchanged, in `/Users/andymarchant/Documents/Phototagger/QA/Phase01/Screenshots/`.

## Tests performed

- Source review of the four shell files.
- Build-freshness check (binary vs source timestamps).
- Current macOS appearance read.

## Tests not performed

- All GUI checks: D1 transitions, widths 600/859/860/870/1000/1200/1440/1920, menus, VoiceOver, Increase Contrast, Reduce Motion, Full Keyboard Access, text size, compact status, and all six workspaces in Light and Dark.
- Functional regression, Review/Undo fixtures, and the unavailable-library fixture.
- Re-running unit tests and the build.

## Required human actions

1. Hand the session to a GUI-capable QA driver (with Screen Recording and Accessibility permission, or Andy) to run the D1–D5 checklist. Save screenshots under `QA/Phase01/Corrective/Screenshots/`.
2. For D1, flip macOS between Light and Dark while the app is on System, and test each Light/Dark→System transition. Restore the macOS setting afterwards.
3. Run real VoiceOver and keyboard traversal tests, including whether the Appearance menu can be opened with VoiceOver (R4).
4. Look at View > Appearance and decide whether the flat list is acceptable (R2).
5. Ask Andy to relaunch from Xcode once for the persistence check.

## Overall Phase 01 recommendation

**BLOCKED, with no pass or fail.** The corrected build is running and the code matches the developer's description. It cannot be accepted or rejected without GUI evidence. Phase 02 should not start. Keep automated UI tests suspended.
