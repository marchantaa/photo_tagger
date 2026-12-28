# Project Context — Photo Tagger FrameWork Studio

## Verified baseline

- Project root: `/Users/andymarchant/Documents/Phototagger`
- Xcode project: `Phototagger.xcodeproj`
- Shared active scheme: `Photo Tagger`
- Targets: `Photo Tagger` (application), `PhotoTaggerTests` (unit tests), `Photo TaggerUITests` (UI tests)
- App bundle identifier (evaluated): `devplaceholder.HTFF6JVN.Photo-Tagger`. Its build setting is generated from `devplaceholder.$(PROJECT_UNIQUE_VALUE:identifier).$(PRODUCT_NAME:rfc1034identifier)`.
- App version/build: `4` / `1` (`MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`)
- App deployment target reported by Xcode: macOS `27.2`; Swift language version `5.0`.
- Existing Swift sources: 28 app files and 11 unit test files, plus one UI test file (40 total Swift files in the Xcode navigator).
- The active app is a native SwiftUI/AppKit macOS app hosted in a custom non-activating `NSPanel`. The `Photo Tagger` scheme is shared.

## Current product shape

Six top-level sections already exist and are marked available: Tag, Filters, Intelligence, Review, Dashboard, and Settings. Navigation is represented by `AppSection` and a compact/expanded `AppNavBar`; `SectionCommands` provides Command-1 through Command-6 menu navigation. The root `ContentView` owns cross-section state and routes each section to its view.

The live Tag flow polls Photos selection, displays keyword states/counts and thumbnails, supports recent tags, custom extra keywords, and a bounded undo stack. Filters build and validate Boolean keyword expressions, preview through a read-only Photos SQLite reader, persist saved-filter metadata, and create albums only through a separate confirmed action. Intelligence uses provider protocols with on-device Apple Vision classification and OCR; recognized labels are mapped to the existing Photos vocabulary and unmatched labels remain separate. Review stores proposal decisions and outcomes before explicit apply. Dashboard summarizes review-batch work. Settings exposes app-owned personalization, aliases, and reset controls.

## Data boundaries

- `PhotosLibraryReader` opens `Photos.sqlite` with `SQLITE_OPEN_READONLY` for counts and filter evaluation.
- `PhotosAutomation` communicates with the Photos app through `/usr/bin/osascript`; `AlbumBuilder` can create/reset albums and add assets. Manual keyword writes also use the automation pathway in `TaggerModel`.
- Review proposals do not apply automatically. The review model tracks per-item outcomes and builds pending keyword changes for the explicit apply path.
- Saved filters and personalization use app-owned files under Application Support. Recent items, extra keywords, library path, and keep-on-top preference use `UserDefaults`.
- UI testing has an explicit `-uiTesting` launch seam for fake Photos scripting, temporary/defaults test state, and test appearance overrides. Baseline tests ran through that scheme and passed without intentional writes to the production Photos library or reset of user personalization.

## Git and recovery baseline

At Phase 00 start, branch `main` had no staged or tracked modifications. Existing untracked paths were `.agents/` and `scripts/project-status/`; they are pre-existing user work and were left intact. No commit was made.

A full 111 MB tree copy was made and verified by recursive comparison before build/test activity:

`/Volumes/X9 Pro/Phototagger-Phase00-Backups/Phototagger-baseline-2026-12-27`

The X9 Pro volume was confirmed available. This backup includes the baseline Git directory and pre-existing untracked paths.

## Design source

The approved source is the FrameWork Studio prototype and Decision Guide from `/Users/andymarchant/Documents/Codex/2026-12-27/new-chat-9/outputs/`. Copies are in [`../Design/FrameWork Studio Prototype.html`](../Design/FrameWork%20Studio%20Prototype.html) and [`../Design/FrameWork Studio Decision Guide.md`](../Design/FrameWork%20Studio%20Decision%20Guide.md). The earlier Darkroom Atelier concept is not the project source of truth.

## Assumptions and items to confirm during implementation

- Xcode reports `27.2` for the app deployment target; confirm this is intentional for the intended release audience before relying on newer APIs.
- The generated app bundle identifier has a `devplaceholder` prefix and a project-unique component. Confirm the intended shipping identifier before release/signing.
- The project supports a path and library data shape used by the developer's local Photos library. Do not assume the removable volume or the current hard-coded fallback path exists on other machines.
- The prototype's proposed mixed-selection click behavior may differ from current manual tagging semantics. Preserve the existing behavior unless the user approves a change.
