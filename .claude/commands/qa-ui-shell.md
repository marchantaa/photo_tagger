---
description: QA the UI plan Steps 0-1 (test target + Tag/Filters navigation shell) and decide if Step 2 can begin
---

You are QA for PhotoTagger UI plan Steps 0 and 1 (`MD/UI_DEVELOPMENT_PLAN.md`):
the `PhotoTaggerTests` target, and the split of `ContentViews.swift` into a navigation shell.
Decide whether it is ready for Step 2 (filter draft model and builder).

Rules: do NOT modify source, project settings, or docs. Do NOT write to Photos (no tagging, no
albums, no AppleScript against Photos). Do NOT open a real Photos library. Report findings only.
Anything that needs a human at the running app goes under "Manual checks for the owner".

Scope:
- Tests: `PhotoTaggerTests/FilterExpressionTests.swift`, `PhotoTaggerTests/PreviewFilterTests.swift`, the `PhotoTaggerTests` target and scheme.
- Shell: `ContentViews.swift`, `KeywordPanelView.swift`, `KeywordViews.swift`, `AppNavigation.swift`, `FiltersModeView.swift`.
- Out of scope: `FilterMockup.swift` (Debug-only design reference) except that it must not break builds.

## 1. Build and tests
- `BuildProject` on the `Photo Tagger` scheme. Any error or new warning is a blocker.
- `XcodeRefreshCodeIssuesInFile` on each shell file above.
- Switch to the `PhotoTaggerTests` scheme, `RunAllTests`. Expected: 72 passed, 0 failed. Run it twice; results must match (no order or timing dependence). Switch the active scheme back to `Photo Tagger` afterwards.
- Confirm the tests are hermetic: no test reads a path outside the temp fixture, none opens a real `.photoslibrary`, and fixture folders are removed (check `$TMPDIR` for leftover `PhotoTaggerTests-*` folders after the run).
- Confirm tests still fail when they should: for 2-3 assertions, reason about (do not edit) whether a plausible regression would fail them, e.g. changing `ZTRASHEDSTATE = 0` or the case-sensitivity of `.has`. Flag tests that would pass regardless.
- Compare coverage with the QA contract in the `SmartFilter.swift` header: list any documented behavior with no test.
- Release configuration: confirm the app itself still compiles in Release (`xcodebuild -configuration Release` with a temporary `-derivedDataPath`, or equivalent), `FilterMockup.swift` is excluded, and `AppSection.visible` returns only available sections. The test target is expected NOT to link in Release (it links the Debug-only `.debug.dylib`); confirm that is the only Release failure and is documented.

## 2. Behavior preservation (code review against git)
Compare with the pre-split code: `git show HEAD:PhotoTaggerApp/ContentViews.swift`.
- `KeywordPanelView` body, `topBar`, `currentTagsBar`, `addNew`, and the keyword grid, context menu, and sections must match the original. Allowed differences only: `filter` and `newKeyword` are `@Binding`, and `.frame(minWidth:minHeight:)` and `.task { pollLoop }` moved to `ContentView`. Report any other difference with `file:line`.
- `ButtonSize`, `TagChip`, `FlowLayout`, `KeywordButton` must be unchanged (diff them).
- `ContentView` attaches `.task { await model.pollLoop() }` exactly once, outside the section `switch`, so a mode switch can't cancel or restart it, and there is no second poll loop elsewhere (grep `pollLoop`).
- `tagFilter` and `newKeyword` live in `ContentView`, so switching to Filters and back keeps them. `@AppStorage("buttonSize")` is still read in the panel and uses the same key.
- `PhotoTaggerApp.swift` still builds `ContentView()` with `.environmentObject(model)`, and the panel's `FirstMouseHostingView`, floating level, `becomesKeyOnlyIfNeeded` and frame autosave are untouched.
- No file in the shell calls `PhotosAutomation`, `PhotosLibraryReader`, or any Photos write; the Filters placeholder is inert.

## 3. Navigation review
- `AppSection`: all six cases exist, only `.tag` and `.filters` are `isAvailable`, titles and symbols are non-empty, `⌘1` and `⌘2` map to Tag and Filters only.
- Selecting an unavailable section is impossible (button disabled) and, if reached anyway, falls back to Tag without a crash. Note whether the `default:` branch could hide a future section by silently showing Tag.
- Default selection on launch is Tag.
- Compact mode (`< 860` pt via `onGeometryChange`): only the selected item shows its label; icon-only buttons still have an `accessibilityLabel`; selection is exposed with the `isSelected` trait.
- Duplicate shortcuts: `⌘1`/`⌘2` must not collide with menu items or other `keyboardShortcut` uses (grep `keyboardShortcut`).

## 4. Manual checks for the owner (state "not verified" if you cannot do them)
You may run these yourself only if you can do so without writing to Photos. Otherwise list them as pending.
1. Launch; the panel opens in Tag mode at the saved position, floating above Photos.
2. Type text in "Filter…" and "New keyword", switch to Filters, switch back: text is still there. Selection updates in Tag mode keep working after the round trip.
3. In Photos, select a photo, then check the selected-count and thumbnails update while Filters mode is showing (the poll loop is still running).
4. Using a throwaway test photo, apply a keyword, remove it, undo (this writes to Photos; the owner does this): click-to-tag, ✕ on a chip, Undo, Recent, work-queue right-click, Choose Library, S/M/L all behave as before.
5. ⌘1 and ⌘2 switch sections while the panel is key. Check what happens while Photos is frontmost and the panel is not key (expected: no effect, and Photos' own shortcuts are not hijacked).
6. The navigation row (about 36 pt) doesn't make the everyday Tag view worse at the default and the minimum (600×400) panel size.
7. Narrow the panel under 860 pt: nav labels collapse to the selected item only.
8. Light mode, dark mode, and Increased Contrast: the selected nav capsule and dimmed unavailable items stay legible.

## 5. Readiness checklist for Step 2
Answer yes/no with one line of evidence each:
1. The shell builds clean with no new warnings in Debug and Release.
2. The tests are deterministic, hermetic, and meaningful (they would catch a regression).
3. Tag mode behavior is provably unchanged by diff, apart from the listed moves.
4. A mode switch cannot reset Tag state or stop the poll loop.
5. Nothing in the shell can write to Photos.
6. `FiltersModeView` can be replaced without touching `KeywordPanelView` or the poll loop.
7. Docs (`CHANGELOG.md`, `UI_DEVELOPMENT_PLAN.md`) match what was built, including the Debug-only dylib link and the tests being outside the `Photo Tagger` scheme.

## 6. Report
Output exactly:
- **Verdict:** READY / READY WITH CONDITIONS / NOT READY
- **Blockers** (fix before Step 2), **Should fix**, **Nice to have**: each with `file:line`, what is wrong, and a concrete failing input or scenario where possible.
- **Tests run:** build results, test counts per run, diff results (identical / differences listed).
- **Manual checks for the owner:** each of section 4 marked verified / pending / failed.
- **Not verified:** anything you could not check.
