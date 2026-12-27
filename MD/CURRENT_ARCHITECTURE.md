# Current Architecture

## Snapshot

The current project is a macOS app with one application target and one shared `Photo Tagger` scheme. The original 1,021-line source has been mechanically separated into focused Swift files. This extraction preserved the existing behavior and built successfully.

## Components in the single source file

| File | Current responsibility |
| --- | --- |
| `PhotoTaggerApp/PhotoTaggerApp.swift` | `PhotoTaggerApp`, `AppDelegate`, floating panel setup, and setup notes. |
| `PhotoTaggerApp/AppConfiguration.swift` | Library path, keyword grouping preferences, polling interval, and fallback keyword list. |
| `PhotoTaggerApp/KeywordGrouping.swift` | Group prefixes, keyword sections, and display labels. |
| `PhotoTaggerApp/TaggerModel.swift` | Domain structs, `TaggerModel`, selection polling, tagging, undo, work queue coordination, and thumbnail cache. |
| `PhotoTaggerApp/PhotosLibraryReader.swift` | Read-only SQLite access for keyword counts and one-keyword-only work queue candidates. |
| `PhotoTaggerApp/PhotosAutomation.swift` | AppleScript process execution, selection parsing, and Photos error mapping. The model uses it for selection, metadata writes, and queue album operations. |
| `PhotoTaggerApp/ContentViews.swift` | Root `ContentView`: section navigation, the poll loop, and the state that survives mode switches (Tag text, Filters draft, preview, saved filters). |
| `PhotoTaggerApp/AppNavigation.swift` | `AppSection`, the Tag/Filters nav bar, and the Go menu (⌘1/⌘2). |
| `PhotoTaggerApp/KeywordPanelView.swift`, `KeywordViews.swift` | Tag mode: keyword grid, current-tag chips, flow layout, and keyword buttons. |
| `PhotoTaggerApp/SmartFilter.swift` | `FilterExpression`, validation, summaries, and preview result types. |
| `PhotoTaggerApp/FilterDraft.swift` | Editable group/condition tree behind the builder, with per-node issues. |
| `PhotoTaggerApp/FiltersModeView.swift` | Filters mode: builder, preview pane, sample grid, and the empty/loading states (a plain `VStack`, not `ContentUnavailableView`, so the title, message and "Choose Library…" keep their own accessibility identifiers). |
| `PhotoTaggerApp/FiltersLibraryState.swift` | Pure state for Filters empty and loading views (loading, library unreadable, no keywords, ready). |
| `PhotoTaggerApp/SavedFilterStore.swift`, `SavedFilterLibrary.swift`, `SavedFiltersSidebar.swift` | App-owned JSON persistence, the list model, and the sidebar for saved filters. |
| `PhotoTaggerApp/AlbumBuilder.swift`, `AlbumConfirmationSheet.swift` | Album creation behind the `PhotosScripting` seam and its confirmation sheet. |
| `PhotoTaggerApp/ThumbnailLoader.swift` | Thumbnail lookup from library derivatives. |
| `PhotoTaggerApp/TaggerModel.swift` (UI testing section) | `UITestLaunch`, `UIScenario` and `UITestPhotosScripting`: the `-uiTesting` launch seam. |
| `PhotoTaggerTests/`, `Photo TaggerUITests/` | Unit tests, and XCUITests that run the app under `-uiTesting`. |

## UI test seam

Launching with `-uiTesting YES` replaces Photos, AppleScript and the library database with in-memory fakes. Settings go to the `PhotoTagger.UITests` defaults suite and saved filters to a fresh temporary folder, so the real library, settings and saved-filters file are never read or written. The library path points at a path that never exists. `-uiScenario <name>` picks the setup: `badLibraryPath` (the real reader fails on the missing path), `noKeywords`, `photosNotRunning`, or `missingKeywordWarning` (adds a saved filter that uses a keyword not in the library). `-uiAppearance light` forces light mode. Under the seam only, the floating panel becomes a normal, key window so XCTest can find it. Production launches never take these paths.

## Data flow

1. `TaggerModel.pollLoop()` asks `PhotosAutomation` to read the current Photos selection every second through `/usr/bin/osascript`.
2. Selection records include Photos item IDs and each item's current keywords. The model derives per-keyword selection counts and loads up to eight thumbnails from library derivatives.
3. Roughly every 30 polls, `PhotosLibraryReader` reads the chosen library's `database/Photos.sqlite` with SQLite read-only mode to build keyword counts and one-keyword-only counts.
4. Clicking a keyword calculates the new keyword arrays, asks `PhotosAutomation` to send them to Photos through AppleScript, and saves previous arrays in an in-memory undo stack capped at 20 actions.
5. A work queue gets one-keyword-only UUIDs from `PhotosLibraryReader`, then asks `PhotosAutomation` to create/replace a normal Photos album, add items in batches, and open the album in Photos.
6. SwiftUI observes the `ObservableObject` model and renders the selection, counts, keyword sections, and status.

## Implemented behavior

- Live Apple Photos selection and keyword reads.
- Add/remove keyword across multiple selected photos.
- Existing library keyword vocabulary and usage counts, plus one-keyword-only counts.
- Recent keywords and an in-memory undo stack.
- Single-keyword work queues.
- Text search over keyword names, thumbnails, configurable button size, and library chooser.
- Optional umbrella removal when a child keyword is added.

## Current limitations and cautions

- Tag mode's Filter field is a substring search on keyword names. Photo predicates (all/any/none/not-all groups of has/missing keyword conditions) live in Filters mode, which reads the library read-only. Its only write is the user-confirmed "Create Album in Photos…".
- Filters mode shows a loading state until the first library read finishes, and an empty state with "Choose Library…" when the library can't be read or has no keywords. If a library was read earlier, a later failed refresh keeps the old keywords, and this includes choosing a new library that can't be read.
- Undo history is in memory and applies to keyword changes; it does not survive relaunch.
- Keyword writes and queue album operations are performed through AppleScript. SQLite access is read-only, but the app does change Photos metadata when the user tags photos and creates/replaces queue albums when asked.
- There is no AI analysis, generated title/caption, review queue, durable processing state, or dashboard.
- `PhotosAutomation` is a thin process-and-script boundary; it does not yet model operations as typed Photos commands or distinguish read and write interfaces.
- Thumbnail derivative lookup still happens in `TaggerModel`. It can move behind a media resource reader if later work needs a more complete Photos access boundary.
- The source setup note says App Sandbox must remain off. Revisit this deliberately when planning future Photos access and permissions; do not change it as part of a mechanical split.

## Build baseline

- Scheme: `Photo Tagger` (shared)
- Target: `Photo Tagger` (application)
- Build result: successful after the file and service split on 2026-12-26 using Xcode's `BuildProject` command.
- Runtime behavior has not yet been verified in this development sequence.
