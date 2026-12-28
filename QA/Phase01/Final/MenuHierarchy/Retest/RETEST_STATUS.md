# Menu hierarchy retest: PARTIAL, stopped for human decision

- Earlier exit: intentional user-initiated closure by Andy (not a crash or defect).
- Relaunch: Xcode Run, PID 48555, started 2026-12-28 03:52:42. Binary mtime 03:47:17 is later than AppearanceControls.swift mtime 03:38:10; source has 2 x `.pickerStyle(.inline)`.
- macOS Dark, preference System (original state) confirmed.
- Native View > Appearance (screenshot here + AX tree): heading "Appearance" (greyed, noninteractive), then System (checkmark), Light, Dark directly; no nested submenu. D4/R1 PASS for this menu, System state only.
- NOT DONE: toolbar selector menu (synthetic click/AXPress did not open it), remaining 5 screenshots, 7 appearance checks, manifest, ZIP.
