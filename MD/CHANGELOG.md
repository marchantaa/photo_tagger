# Changelog

All notable project changes are recorded here. This begins with the PhotoTagger Extreme planning and baseline work.

## 2026-12-26 — UI upgrade: planning, design mockup, test target

- Added `MD/UI_DEVELOPMENT_PLAN.md` (Filters mode inside the existing panel, macOS 27 minimum, Swift Testing, album creation as the only write step).
- Added `FilterMockup.swift`: Debug-only, sample-data design mockup of Filters mode (Xcode previews). Approved as the visual reference; to be removed or replaced as real views land.
- UI plan Step 0 done: added the `PhotoTaggerTests` unit test target (Swift Testing, hosted by Photo Tagger, macOS 27.2 to match the app) and its `PhotoTaggerTests` scheme. 37 tests in 5 suites pass (75 cases, counting each argument of a parameterised test separately; Xcode reports the 37), covering `FilterExpression` truth tables, validation, `Codable`, `summary`, and `previewFilter`/`readLibrary` against a generated SQLite fixture. Replaces the earlier throwaway snippet checks. No test touches a real Photos library.
- UI plan Step 1 (built, not yet walked through at runtime): split `ContentViews.swift` into `KeywordPanelView.swift` (Tag mode, same code), `KeywordViews.swift` (`ButtonSize`, `TagChip`, `FlowLayout`, `KeywordButton`), `AppNavigation.swift` (`AppSection` with all six sections, `AppNavBar`, ⌘1/⌘2), and `FiltersModeView.swift` (placeholder). `ContentView` is now the root: it owns the poll loop and the Tag panel's typed text so a mode switch doesn't reset them. Tag is the default on launch; release builds show only Tag and Filters.
- Test setup notes: the app builds with `ENABLE_DEBUG_DYLIB`, so the test target links the app's `.debug.dylib` through `OTHER_LDFLAGS` (`BUNDLE_LOADER` alone fails to link). That works for Debug builds only. Tests are not yet part of the `Photo Tagger` scheme; run them from the `PhotoTaggerTests` scheme.

## 2026-12-26 — Smart filters: core (in progress)

- Added `SmartFilter.swift`: `FilterExpression` (has / missing / AND / OR / NOT), validation (empty groups and blank keywords are invalid and never evaluated), and plain-English summaries.
- Added read-only `PhotosLibraryReader.previewFilter` that counts matches across all non-trashed photos, including untagged ones, and returns sample UUIDs (oldest first, capped at 12 by default).
- `previewFilter` returns `FilterPreviewResult`: `.success(FilterPreview)` (a real zero-match result is `.success` with `matchCount == 0`), `.invalidFilter([Issue])` (validation issues, database not opened), or `.failure(FilterFailure)` (`.libraryNotFound`, `.databaseUnreadable`, `.unrecognizedLayout`, or `.queryFailed(what)`, each with a user-facing `message`).
- Validation trims whitespace and newlines, so a tab/newline-only keyword is `.blankKeyword`. Matching itself stays exact and case-sensitive.
- `readLibrary` keyword counts use `COUNT(DISTINCT a.Z_PK)` so they cannot exceed a `.has(k)` preview. Not yet checked against a real library.
- Built successfully; semantics checked with 107 passing code-snippet checks (not saved as tests). No UI yet and no Photos writes.
- Known limits: `previewFilter` loads all asset and keyword rows, so call it from a detached task; performance on 100k+ libraries is unmeasured. `.tooDeep` stops validation below the depth limit, so deeper issues appear only after it is fixed. A missing library folder is `.libraryNotFound`; a library whose database can't be opened (permissions, lock, or no database file) is `.databaseUnreadable`. macOS can report a permission block as a missing file, so a protected library may still surface as `.libraryNotFound`.

## 2026-12-26 — Architecture extraction

- Split the original app source into app setup, configuration, keyword grouping, model/integrations, and view files.
- Moved read-only SQLite queries to `PhotosLibraryReader` and AppleScript execution and selection parsing to `PhotosAutomation`.
- Preserved existing behavior and built the `Photo Tagger` scheme successfully.
- Updated the architecture snapshot and marked the architecture phase complete.
- Recorded as Git commit `c0a75c4` (`Separate Photo Tagger architecture components`).
- Marked `PhotosLibraryReader` as `nonisolated` so detached tasks call it without main-actor warnings, and removed an unused `SQLite3` import from `TaggerModel.swift`.

## 2026-12-26 — Foundation

- Added the PhotoTagger Extreme master plan, current architecture snapshot, and development roadmap.
- Recorded the planning documents as Git commit `334f260` (`Add PhotoTagger Extreme development plan`).
- Recorded the existing app as Git baseline commit `8308e33` (`Baseline existing Photo Tagger app`).
- Added `.gitignore` rules for Xcode user state, build products, and Finder metadata.
- Built the existing `Photo Tagger` scheme successfully. No application source code was changed.
