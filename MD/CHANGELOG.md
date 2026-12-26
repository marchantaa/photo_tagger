# Changelog

All notable project changes are recorded here. This begins with the PhotoTagger Extreme planning and baseline work.

## 2026-12-26 — Architecture extraction

- Split the original app source into app setup, configuration, keyword grouping, model/integrations, and view files.
- Moved read-only SQLite queries to `PhotosLibraryReader` and AppleScript execution and selection parsing to `PhotosAutomation`.
- Preserved existing behavior and built the `Photo Tagger` scheme successfully.
- Updated the architecture snapshot and marked the architecture phase complete.

## 2026-12-26 — Foundation

- Added the PhotoTagger Extreme master plan, current architecture snapshot, and development roadmap.
- Recorded the existing app as Git baseline commit `8308e33` (`Baseline existing Photo Tagger app`).
- Added `.gitignore` rules for Xcode user state, build products, and Finder metadata.
- Built the existing `Photo Tagger` scheme successfully. No application source code was changed.
