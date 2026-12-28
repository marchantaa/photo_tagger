# Final Menu Hierarchy Screenshot Manifest

Build: Xcode-hosted Debug `Photo Tagger`, PID 48555 (started 2026-12-28 03:52:42). All six captures below were taken from this single session. macOS appearance: Dark. Window: 809x1050 pt at (1920,30).

| # | File (Final/Screenshots/) | Menu | Selected | Size (px) | Observed |
|---|---|---|---|---|---|
| 1 | final_toolbar_menu_system_selected_region809x200.png | Toolbar selector | System | 809x200 | Heading + System/Light/Dark directly; one check on System |
| 2 | final_toolbar_menu_light_selected_region809x200.png | Toolbar selector | Light | 809x200 | One check on Light; UI Light |
| 3 | final_toolbar_menu_dark_selected_region809x200.png | Toolbar selector | Dark | 809x200 | One check on Dark; UI Dark |
| 4 | final_native_menu_system_selected_region1100x400.png | View > Appearance | System | 1100x400 | One check on System |
| 5 | final_native_menu_light_selected_region1100x400.png | View > Appearance | Light | 1100x400 | One check on Light |
| 6 | final_native_menu_dark_selected_region1100x400.png | View > Appearance | Dark | 1100x400 | One check on Dark |

Notes:
- Toolbar captures are cropped at the window's right edge, so the greyed "Appearance" heading is partly clipped in the image only; the three options are fully visible.
- Native menu: View > Appearance is the single View-menu item (chevron) that opens a flyout with a greyed noninteractive "Appearance" heading followed directly by System/Light/Dark. No second Appearance submenu level exists (D4/R1).
- Historical (preserved): `Screenshots/`'s earlier file and `Retest/Screenshots/retest_native_menu_system_selected_macos_dark_region1100x400.png` (earlier PID 48555 System-state retest) are retained and not replaced.
- Regression transcript captures (window region, 809x300): `Final/RegressionChecks/c*.png`, `restored*.png`.
