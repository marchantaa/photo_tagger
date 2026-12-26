# QA: PhotoTagger UI plan Steps 0-1 (test target + Tag/Filters navigation shell)

You are an independent QA reviewer. Decide whether Step 2 (filter draft model and builder) of
`MD/UI_DEVELOPMENT_PLAN.md` can begin. Read `MD/UI_DEVELOPMENT_PLAN.md` and the "UI upgrade" entry in
`MD/CHANGELOG.md` first.

## Rules
- Do NOT edit any file in the repository (source, project settings, docs, tests). Report findings only.
- Do NOT write to Photos, run AppleScript/osascript against Photos, or open any real `.photoslibrary`.
- Do NOT launch the app. Runtime checks that need the running app go under "Manual checks for the owner".
- Build products and derived data must go outside the repo: always pass `-derivedDataPath /tmp/pt-qa-dd`.
- Do not trust the changelog or plan; verify against the code and by running the commands below.

## Scope
- Tests: `PhotoTaggerTests/FilterExpressionTests.swift`, `PhotoTaggerTests/PreviewFilterTests.swift`, the `PhotoTaggerTests` target and scheme.
- Shell: `PhotoTaggerApp/ContentViews.swift`, `KeywordPanelView.swift`, `KeywordViews.swift`, `AppNavigation.swift`, `FiltersModeView.swift`.
- Out of scope: `PhotoTaggerApp/FilterMockup.swift` (Debug-only design mockup), except that it must not break a build.

## 1. Build and tests
Run from the repo root (the folder containing `Phototagger.xcodeproj`). If `xcodebuild` can't find the project or scheme, run `xcodebuild -list -project Phototagger.xcodeproj` and adapt.

1. Debug build, scheme `Photo Tagger`:
   `xcodebuild build -project Phototagger.xcodeproj -scheme "Photo Tagger" -destination 'platform=macOS' -derivedDataPath /tmp/pt-qa-dd 2>&1 | tail -60`
   Any error, or a Swift warning in the shell files, is a blocker.
2. Tests, scheme `PhotoTaggerTests`, run twice:
   `xcodebuild test -project Phototagger.xcodeproj -scheme PhotoTaggerTests -destination 'platform=macOS' -derivedDataPath /tmp/pt-qa-dd 2>&1 | tail -80`
   Expected: 72 tests pass, 0 fail, both runs. Report any mismatch between runs.
3. Hermetic tests: confirm no test reads a path outside its temp fixture or opens a real `.photoslibrary` (read the test files). After the runs, `ls "$TMPDIR" | grep PhotoTaggerTests-` must show no leftover fixture folders.
4. Test quality: for 2-3 assertions, reason (do not edit files) whether a plausible regression would make them fail, e.g. removing `ZTRASHEDSTATE = 0` in `PhotosLibraryReader.swift`, or making `.has` case-insensitive. Flag any test that would pass regardless. List documented behaviors in the header comment of `PhotoTaggerApp/SmartFilter.swift` that have no test.
5. Release: `xcodebuild build -project Phototagger.xcodeproj -scheme "Photo Tagger" -configuration Release -destination 'platform=macOS' -derivedDataPath /tmp/pt-qa-dd 2>&1 | tail -40`. The app must compile; `FilterMockup.swift` must be excluded (`#if DEBUG`); `AppSection.visible` must return only available sections in Release. The test target is expected NOT to link in Release (it links the Debug-only `Photo Tagger.debug.dylib` through `OTHER_LDFLAGS`). Confirm that is the only Release failure and that the docs say so.

## 2. Behavior preservation (code review against git)
Compare with the pre-split file: `git show HEAD:PhotoTaggerApp/ContentViews.swift`.
- `KeywordPanelView` (body, `topBar`, `currentTagsBar`, `addNew`, keyword grid, context menu, sections) must match the original. Allowed differences only: `filter` and `newKeyword` are `@Binding`; `.frame(minWidth:minHeight:)` and `.task { await model.pollLoop() }` moved to `ContentView`. Report any other difference with `file:line`.
- `ButtonSize`, `TagChip`, `FlowLayout`, `KeywordButton` must be byte-for-byte equivalent to the originals (diff them).
- `.task { await model.pollLoop() }` is attached exactly once, outside the section `switch`; `grep -rn pollLoop PhotoTaggerApp` shows no second loop.
- `tagFilter` and `newKeyword` are `@State` in `ContentView`, so a mode switch keeps them. `@AppStorage("buttonSize")` still uses the same key.
- `PhotoTaggerApp.swift` still hosts `ContentView()` with `.environmentObject(model)`; the floating-panel setup is untouched (`git diff HEAD -- PhotoTaggerApp/PhotoTaggerApp.swift` should be empty).
- Nothing in the shell files references `PhotosAutomation`, `PhotosLibraryReader`, `osascript`, or any Photos write.

## 3. Navigation review
- `AppSection`: six cases, only `.tag` and `.filters` are `isAvailable`, titles and symbols non-empty, `⌘1`/`⌘2` map to Tag/Filters only.
- Unavailable sections can't be selected (button disabled). If one were reached anyway, `ContentView` falls back to Tag without crashing. Say whether that `default:` branch could silently hide a future section.
- Default selection on launch is Tag.
- Compact mode (width under 860 pt via `onGeometryChange`): only the selected item shows its label; every icon-only button still has an accessibility label; the selected item has the `isSelected` trait.
- `grep -rn keyboardShortcut PhotoTaggerApp` shows no collision with ⌘1/⌘2.

## 4. Manual checks for the owner (mark each verified / pending / failed; you cannot run the app)
1. Launch: the panel opens in Tag mode, floating above Photos, at its saved position.
2. Type in "Filter…" and "New keyword", switch to Filters, switch back: the text is kept; selection updates keep working.
3. In Photos, change the selection while Filters mode is showing: the count and thumbnails update after switching back.
4. On a throwaway test photo (this writes to Photos; the owner does it): click-to-tag, ✕ on a chip, Undo, Recent, work-queue right-click, Choose Library, S/M/L behave as before.
5. ⌘1/⌘2 switch sections when the panel is key; with Photos frontmost they must not interfere with Photos' own shortcuts.
6. The extra navigation row (about 36 pt) is acceptable in the everyday Tag view, including at the 600×400 minimum size.
7. Below 860 pt wide, nav labels collapse to the selected item only.
8. Light, dark and Increased Contrast: the selected capsule and dimmed unavailable items stay legible.

## 5. Readiness checklist for Step 2 (yes/no, one line of evidence each)
1. Debug and Release app builds are clean with no new warnings.
2. The tests are deterministic, hermetic and would catch a regression.
3. Tag mode is unchanged by diff, apart from the allowed moves.
4. A mode switch cannot reset Tag state or stop the poll loop.
5. Nothing in the shell can write to Photos.
6. `FiltersModeView` can be replaced without touching `KeywordPanelView` or the poll loop.
7. `MD/CHANGELOG.md` and `MD/UI_DEVELOPMENT_PLAN.md` match what was built, including the Debug-only dylib link and the tests being outside the `Photo Tagger` scheme.

## 6. Report (output exactly this structure)
- **Verdict:** READY / READY WITH CONDITIONS / NOT READY
- **Blockers** (fix before Step 2), **Should fix**, **Nice to have**: each with `file:line`, what is wrong, and a concrete failing input or scenario where possible.
- **Commands run:** each command with its pass/fail result and test counts; diff results (identical, or differences listed).
- **Manual checks for the owner:** each item from section 4 marked verified / pending / failed.
- **Not verified:** anything you could not check.
