# Phase 01 Final — Current-Build Screenshot Manifest

Captured 2026-12-28 from the already-running Xcode-hosted Photo Tagger (Debug build, PID 40692). All files are **current-build evidence**, saved in `QA/Phase01/Final/Screenshots/`. The 55 historical screenshots in `QA/Phase01/Screenshots/` are untouched and are NOT current evidence.

Window captures use `screencapture -l <windowID>` (window only, 1x pixels = points). "Region" captures are screen rectangles (needed for menus/tooltips, which are separate windows). Window origin was always (1920, 30) on the secondary 1920x1080 display. The dimensions in every filename and row below were checked against the PNG pixel dimensions with `sips`; region dimensions describe the captured rectangle, while the parent window dimensions are noted separately.

| File | Window (pt) | Appearance | Workspace | Purpose |
| --- | --- | --- | --- | --- |
| current_dark_normal_tag_809x1050.png | 809x1050 | Dark | Tag | Normal window |
| current_dark_normal_filters_809x1050.png | 809x1050 | Dark | Filters | Normal window; Filters at normal width |
| current_dark_normal_intelligence_809x1050.png | 809x1050 | Dark | Intelligence | Normal window |
| current_dark_normal_review_809x1050.png | 809x1050 | Dark | Review | Normal window |
| current_dark_normal_dashboard_809x1050.png | 809x1050 | Dark | Dashboard | Normal window |
| current_dark_normal_settings_809x1050.png | 809x1050 | Dark | Settings | Normal window |
| current_light_normal_tag_809x1050.png | 809x1050 | Light | Tag | Normal window |
| current_light_normal_filters_809x1050.png | 809x1050 | Light | Filters | Normal window; Filters at normal width |
| current_light_normal_intelligence_809x1050.png | 809x1050 | Light | Intelligence | Normal window |
| current_light_normal_review_809x1050.png | 809x1050 | Light | Review | Normal window |
| current_light_normal_dashboard_809x1050.png | 809x1050 | Light | Dashboard | Normal window |
| current_light_normal_settings_809x1050.png | 809x1050 | Light | Settings | Normal window |
| current_dark_normal_toolbar_appearance_menu_expanded_region809x400.png | region 809x400 (window 809x1050) | Dark | Tag | Expanded toolbar Appearance menu |
| current_light_native_view_appearance_menu_expanded_region809x260.png | region 809x260 (window 809x1050) | Light | Tag | Expanded native View > Appearance menu (selected via toolbar) |
| current_dark_native_view_appearance_menu_expanded_after_menu_select_region809x260.png | region 809x260 (window 809x1050) | Dark | Filters | Native menu after Dark was chosen from the menu itself |
| current_light_normal_status_tooltip_region895x200.png | region 895x200 (window 809x1050) | Light | Tag | Healthy library status tooltip ("Photos library connected: 139 keywords") |
| current_light_min600_tag_600x1050.png | 600x1050 | Light | Tag | Compact navigation at minimum width; Tag toolbar at compact width |
| current_light_min600_intelligence_600x1050.png | 600x1050 | Light | Intelligence | Intelligence selected at minimum width |
| current_light_min600_dashboard_600x1050.png | 600x1050 | Light | Dashboard | Dashboard selected at minimum width |
| current_light_min600_filters_600x1050.png | 600x1050 | Light | Filters | Filters at compact width (D7) |
| current_dark_min600_tag_600x1050.png | 600x1050 | Dark | Tag | Tag at compact width (D6) |
| current_dark_min600_filters_600x1050.png | 600x1050 | Dark | Filters | Filters at compact width (D7) |
| current_light_large_tag_1920x1050.png | 1920x1050 | Light | Tag | Large window layout |
| current_light_large_filters_1920x1050.png | 1920x1050 | Light | Filters | Large window layout |
| current_light_large_intelligence_1920x1050.png | 1920x1050 | Light | Intelligence | Large window layout |
| current_light_large_dashboard_1920x1050.png | 1920x1050 | Light | Dashboard | Large window layout |
| current_light_filters_1143x874.png | 1143x874 | Light | Filters | Dimension match to historical `02_light_filters_1143x874.png` |
| current_dark_filters_1143x874.png | 1143x874 | Dark | Filters | Dimension match to historical `08_dark_filters_1143x874.png` |
| current_light_filters_600x700.png | 600x700 | Light | Filters | Size match to historical `evidence_min600_dark_filters.png` (that one is Dark) |
| current_dark_filters_600x700.png | 600x700 | Dark | Filters | Dimension match to historical `evidence_min600_dark_filters.png` |

## Notes

- Minimum supported window width is **600** (a request for 300 wide was clamped to 600). Largest window on this display is 1920x1050.
- Large-window and tooltip/menu shots were taken in Light only; compact/matched Filters shots in both appearances.
- Filters shows an unsaved blank draft row ("Choose keyword…") in every capture; no saved filter was created or modified.
- Tag shows the user's existing Photos selection (2 keywords on selection); nothing was changed.
- Dimension verification: all 30 PNGs were inspected with `sips -g pixelWidth -g pixelHeight`. Their pixel dimensions match the filename and table entries. The 809x400, 809x260, and 895x200 files are screen-region captures, not full-window captures; their parent window was 809x1050.
