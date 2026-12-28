# Final Menu Hierarchy QA Report

Date: 2026-12-28 · Role: Claude independent QA · No source changes, tests, commits, installs or Phase 02 work.

## Verdict: PASS - ready for Grok

## Build identity
- Earlier exit: intentional, user-initiated closure by Andy. Not a crash or defect; no unknown-cause classification is carried forward.
- Running build: Xcode-hosted Debug, PID 48555, started 03:52:42 via Xcode Run (I did not launch it; no direct executable launch). Binary mtime 03:47:17 is later than `AppearanceControls.swift` mtime 03:38:10, and the source contains two `.pickerStyle(.inline)` uses (lines 20 and 70). The binary itself was not independently inspected; the menu behavior observed matches the inline picker.
- The app stayed running throughout. Before every scripted click, the process and frontmost status were checked.

## Menu hierarchy (D4 / R1)
- Both menus (toolbar selector and View > Appearance) show System, Light, Dark directly with a greyed noninteractive "Appearance" heading and no extra submenu. Exactly one native checkmark in each of the six captures, matching the selection and toolbar label. D4 PASS, R1 PASS.
- The View menu item "Appearance >" is the expected single flyout, per the accepted clarification.

## Seven appearance regression checks (window brightness sampled programmatically, plus visual review)
| # | Check | Result |
|---|---|---|
| 1 | Toolbar Light -> System, macOS Dark | PASS (Light 0.88 -> Dark 0.21) |
| 2 | Toolbar Dark -> System, macOS Light | PASS (Dark -> Light) |
| 3 | Native Light -> System, macOS Dark | PASS |
| 4 | Native Dark -> System, macOS Light | PASS |
| 5 | macOS Light -> Dark while System | PASS (Dark at ~0.4 s and ~1.4 s) |
| 6 | macOS Dark -> Light while System | PASS (Light at ~0.4 s and ~1.4 s) |
| 7 | Forced Light / forced Dark independent of macOS | PASS (both stayed forced through OS changes) |

## State restored
macOS Dark, preference System (original), confirmed by toolbar label and window brightness.

## Limitations
- The toolbar menu captures clip the heading at the window edge (image crop only).
- Brightness sampling is a coarse mean; each state was also viewed for the menu captures, but not every check frame was individually viewed.
- Not re-examined: Keep on Top, other accessibility checks (unchanged: UNVERIFIED/waived).
- "Immediate" judged from ~0.4 s captures.
