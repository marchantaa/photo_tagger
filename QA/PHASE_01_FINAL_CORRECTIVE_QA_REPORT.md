# Phase 01 Final Corrective QA Report

Date: 2026-12-28 · Role: independent functional QA and visual evidence · Scope: V1/V2 corrected shared-shell components and directly related appearance behavior only.

## 1. Executive verdict

**PASS — Ready for Grok.** All seven appearance regression tests passed, both V1 menus show exactly one correct checkmark for each of System, Light and Dark, and all twelve 600 pt workspace captures show a stable shared toolbar with a single-line library status. No new shared-shell defect or regression was found. The only visible clipping is the already-deferred D6 (Tag) and D7 (Filters).

## 2. Build identity

- Running process: Xcode-hosted `Photo Tagger` Debug build, PID 44238, `~/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app`, binary modified 2026-12-28 03:07. Git HEAD `3927c11` plus uncommitted working-tree changes.
- This is a different PID from the one used for the earlier `Final/Screenshots` set (PID 40692), so the app was rebuilt/relaunched in between. I did not launch it.
- I cannot independently prove from the binary that it contains V1/V2 source; the behavior observed (inline-picker checkmarks, one-line status capsule) is consistent with them. No source was modified by me.

## 3. Previously completed human acceptance (preserved, not re-scored)

Andy's V1 8/8 PASS and V2 14/14 PASS stand as authoritative. Codex's compile-only build (0 errors) and 126/126 `PhotoTaggerTests` are likewise unchanged. I ran no tests.

## 4. Seven appearance regression results

Method: real mouse clicks for menus, `osascript` to flip macOS appearance, window captured ~0.4 s after each action. Rendering was checked by viewing each capture.

| # | Test | Result | Evidence / notes |
|---|---|---|---|
| 1 | Toolbar Light → System, macOS Dark | PASS | Window fully Dark immediately; toolbar label System; native menu shows one checkmark on System. |
| 2 | Toolbar Dark → System, macOS Light | PASS | Dark state confirmed, then window fully Light at ~0.4 s; label System; native menu one checkmark on System. (First attempt did not register because the app was inactive after the OS flip; repeated cleanly.) |
| 3 | Native Light → System, macOS Dark | PASS | Light state confirmed, then fully Dark at ~0.4 s; toolbar menu one checkmark on System. |
| 4 | Native Dark → System, macOS Light | PASS | Dark state confirmed, then fully Light at ~0.4 s; toolbar menu one checkmark on System. |
| 5 | macOS Light → Dark while following System | PASS | Fully Dark at 0.4 s and 1.4 s. |
| 6 | macOS Dark → Light while following System | PASS | Fully Light at 0.4 s and 1.4 s. |
| 7 | Forced appearance independence | PASS | Forced Dark stayed Dark through macOS Light↔Dark; forced Light stayed Light with macOS Dark and back; toolbar menu shows Light checked. |

In all viewed captures there were no mixed Light/Dark surfaces, foreground text and controls were correct, and updates were visible within ~0.4 s, so no dependence on the Photos polling cycle was observed. Intermediate captures are in `/tmp` (not packaged); the packaged evidence for these tests is the menu screenshots plus the earlier historical R-series.

## 5. V1 independent visual verification

Six real-mouse menu captures (three toolbar, three native) each show exactly one checkmark beside the selected preference, with the toolbar label matching, demonstrating synchronization. **Observation for Grok/Andy (not scored as defect):** the native path is View ▸ Appearance ▸ Appearance ▸ {System, Light, Dark}; the toolbar path is Appearance ▸ {System, Light, Dark}. The extra nested level in the native menu is visible in the captures.

## 6. V2 independent visual verification

At 600×1050 pt in Light and Dark for all six workspaces: the live keyword count is on one line (including Intelligence and Dashboard, the previously wrapping cases); toolbar height is constant; the selected workspace shows its full label; inactive icons are recognizable; the Appearance selector is visible; no shared-shell clipping or overlap. Tooltip "Photos library connected: 139 keywords" appears in Light and Dark. Normal-width (809 pt) Light and Dark Intelligence references show expanded navigation intact. Remaining content clipping in Tag (toolbar actions at right, D6) and Filters (panes, D7) is unchanged and deferred.

## 7. Screenshot inventory

22 of 22 targeted screenshots captured in `QA/Phase01/Final/Corrective/Screenshots/` (6 menus, 12 min-width workspaces, 2 tooltips, 2 normal-width). See `QA/Phase01/Final/Corrective/SCREENSHOT_MANIFEST.md`. No extra screenshots. Historical evidence untouched.

## 8. New defects or regressions

None.

## 9. Approved deferrals

D6 (Tag toolbar overflow → Phase 02) and D7 (Filters clipping → Phase 03; attribution unresolved; investigate Open in Tag Queue width pressure) — observed, not reopened.

## 10. Remaining verification limitations

- VoiceOver waived; other accessibility checks not performed (UNVERIFIED).
- Keep on Top: not exposed in the shared shell and never touched; its baseline value was not observed (UNVERIFIED). It was not changed.
- Tooltip and menu region captures include unrelated background windows from the neighbouring display.
- "Immediate" is judged from ~0.4 s captures, not frame-level timing.
- Workspace screenshots at 600pt were taken in the Settings/other workspaces' current data state (1 photo selected, 139 keywords); no data was modified.
- No standalone Grok final visual audit file exists in the repo; `QA/PHASE_01_FINAL_ACCEPTANCE.md` and `QA/Phase01/Final/EVIDENCE_COLLECTION_REPORT.md` were packaged as the closest records.
- State restore: macOS Dark, app preference Dark, Settings workspace, window 809×1050 at (1920,30) — verified after testing, matching the baseline recorded at start.

## 11. Readiness for Grok's focused visual recheck

Ready. Recommendation: **PASS — Ready for Grok.**
