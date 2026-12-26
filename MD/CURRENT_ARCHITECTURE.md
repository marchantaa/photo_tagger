# Current Architecture

## Snapshot

The current project is a macOS app with one application target and one shared `Photo Tagger` scheme. App behavior is implemented in `PhotoTaggerApp/PhotoTaggerApp.swift` (1,021 lines). There are no separate model, service, or view source files yet.

## Components in the single source file

| Lines | Area | Current responsibility |
| --- | --- | --- |
| 1–70 | Settings and fallback vocabulary | Library path, keyword grouping preferences, polling interval, and fallback keyword list. |
| 72–117 | App and floating panel | `PhotoTaggerApp`, `AppDelegate`, and a non-activating floating `NSPanel`. |
| 119–170 | Keyword grouping | Group prefixes, sections, and display labels. |
| 172–705 | Model and integrations | `TaggerModel`, selection polling, tagging, undo, library reads, work queue creation, thumbnails, SQLite helpers, and AppleScript execution. |
| 707–1009 | SwiftUI views | Main content, keyword grid, current-tag chips, flow layout, and keyword buttons. |
| 1011–1021 | Setup notes | Manual project configuration and library behavior notes. |

## Data flow

1. `TaggerModel.pollLoop()` reads the current Photos selection every second through `/usr/bin/osascript`.
2. Selection records include Photos item IDs and each item's current keywords. The model derives per-keyword selection counts and loads up to eight thumbnails from library derivatives.
3. Roughly every 30 polls, the model reads the chosen library's `database/Photos.sqlite` with SQLite read-only mode to build keyword counts and one-keyword-only counts.
4. Clicking a keyword calculates the new keyword arrays, sends them to Photos through AppleScript, and saves previous arrays in an in-memory undo stack capped at 20 actions.
5. A work queue queries one-keyword-only UUIDs from SQLite, creates/replaces a normal Photos album through AppleScript, adds items in batches, and opens the album in Photos.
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

- Filtering is a substring search on keyword names, not a predicate over photos. There is no AND/OR/NOT builder or missing-keyword query UI.
- Undo history is in memory and applies to keyword changes; it does not survive relaunch.
- Keyword writes and queue album operations are performed through AppleScript. SQLite access is read-only, but the app does change Photos metadata when the user tags photos and creates/replaces queue albums when asked.
- There is no AI analysis, generated title/caption, review queue, durable processing state, or dashboard.
- The file is tightly coupled: UI, state, SQL, AppleScript, and file access are mixed together. Refactoring should preserve behavior before adding features.
- The source setup note says App Sandbox must remain off. Revisit this deliberately when planning future Photos access and permissions; do not change it as part of a mechanical split.

## Build baseline

- Scheme: `Photo Tagger` (shared)
- Target: `Photo Tagger` (application)
- Build result: successful on 2026-12-26 using Xcode's `BuildProject` command.
- Runtime behavior has not yet been verified in this development sequence.
