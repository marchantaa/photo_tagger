# Phase 00 Baseline Verification

Date: 2026-12-27 (local workspace date)

## Project identity

| Item | Verified value |
| --- | --- |
| Root | `/Users/andymarchant/Documents/Phototagger` |
| Xcode project | `Phototagger.xcodeproj` |
| Shared active scheme | `Photo Tagger` |
| Targets | `Photo Tagger`, `PhotoTaggerTests`, `Photo TaggerUITests` |
| App bundle identifier (evaluated) | `devplaceholder.HTFF6JVN.Photo-Tagger` |
| Deployment target | macOS 27.2 |
| Version / build | 4 / 1 |
| Swift language version | 5.0 |

The app target's identifier is generated from a `devplaceholder` prefix and `PROJECT_UNIQUE_VALUE`; confirm the release identifier. The app target reports `SUPPORTED_PLATFORMS` spanning Apple platforms even though its implementation imports AppKit and is operated here as a macOS application. This setting/platform arrangement is an architecture/configuration item to inspect before release.

## Git state

`git status --short --branch` at baseline:

```text
## main
?? .agents/
?? scripts/project-status/
```

`git diff --cached --stat` and `git diff --stat` were empty. Existing untracked paths were preserved.

## Backup

- Checked `/Volumes/X9 Pro`: available.
- Copied the full project tree using `ditto --rsrc --extattr` to `/Volumes/X9 Pro/Phototagger-Phase00-Backups/Phototagger-baseline-2026-12-27`.
- Verified with recursive `diff -qr`; no differences reported.
- Backup size reported as 111 MB.

## Build and tests

Actions run against the active shared `Photo Tagger` scheme and its active `Photo Tagger` test plan:

- Xcode MCP `BuildProject({ buildForTesting: false })` — **success**, no reported errors; elapsed 0.58 seconds. Full log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/18EEABE4-390E-4D4A-B2AC-3472D2FC5393/BuildProject/BuildProject-Log-20261227-225412.txt`.
- Xcode MCP `RunAllTests({})` — **189 passed, 0 failed, 0 skipped, 0 expected failures, 0 not run**. Full summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/18EEABE4-390E-4D4A-B2AC-3472D2FC5393/RunAllTests/F0BE303B-38FA-46A2-81DF-98BD2E73D895.txt`.

Tests use documented fake Photos scripting and temporary test state through `-uiTesting`; they do not intentionally modify production Photos metadata or reset production personalization. These runs establish build/test baseline only, not live Photos permission or write-path correctness.

## Architecture inventory

- **Shell/navigation:** SwiftUI `ContentView`, `AppSection`, `AppNavBar`, notification-driven section routing and `SectionCommands`; AppKit `NSPanel` hosted by `AppDelegate`.
- **Tag:** `TaggerModel` polls the Photos selection, computes aggregate keyword states/counts, loads thumbnails, tracks recent/extra keywords, performs manual tagging through Photos automation and stores undo snapshots.
- **Photos read path:** `PhotosLibraryReader` queries the private Photos SQLite schema read-only, including keyword counts, single-keyword counts, filter matches, and asset UUIDs.
- **Photos write/automation path:** `PhotosAutomation` runs AppleScript via `/usr/bin/osascript`; `AlbumBuilder` creates/rebuilds albums and adds assets in chunks. These are production mutation surfaces and must remain explicit/test-seamed.
- **Filters:** `FilterExpression`/`SmartFilter` expression model, `FilterDraft` editor state, read-only preview evaluator, saved-filter library/store under app Application Support, and explicit album confirmation.
- **Intelligence:** provider protocol with Apple Vision classification and OCR providers, vocabulary matcher, confidence levels, provenance, and unmapped detections. Processing is documented as on-device.
- **Review:** `ReviewBatchStore` holds per-asset keyword/title/caption decisions and outcomes, supports accept/reject/skip and retry of failed applies, and builds explicit pending changes.
- **Dashboard:** review batch summaries, counts and failed/pending progress.
- **Settings/personalization:** `PersonalizationStore` persists enabled state, learned signals and OCR/Vision aliases to `Personalization.json` in Application Support; reset is a user-facing confirmed action. Recent tags, extras, library path and keep-on-top preference are in UserDefaults.

## Risks, gaps, and dependencies

1. Photos SQLite schema is private/version-dependent. The reader introspects one join table but still assumes table/column families and other schema fields. A macOS Photos update can invalidate assumptions.
2. Default library path points at `/Volumes/X9 Pro/Photos Library.photoslibrary`; availability, permissions, and security-scoped access vary across machines. The app also runs AppleScript against Photos and may need Automation/privacy authorization.
3. App bundle ID contains a generated placeholder and project-unique identifier; signing/distribution identity is unresolved.
4. macOS deployment target is 27.2 and UI tests report 27.3. Confirm intended minimum OS and supported-platform settings.
5. The codebase mixes `ObservableObject`/Combine (`TaggerModel`) and Observation (`@Observable` stores), while the root view holds a broad amount of cross-workspace state. Shell modernization should avoid accidental state lifetime changes.
6. Undo is tied to the current direct-tagging model. The design guide requires exact asset/value restoration and flags changed selection as a test case; cover that before changing UI/state boundaries.
7. Existing test suite is substantial (189 cases) for logic, persistence, filters, review, dashboard and UI scenarios. Remaining coverage to assess includes appearance preference persistence/menu-toolbar synchronization, real selection changes during undo, permission denial/recovery, Photos schema compatibility, accessibility at large text sizes, and full visual/resizable-window review.
8. Build and automated tests pass, but no human visual QA or live production-library write test was performed. This is intentional for the baseline safety boundary.

## Phase 01 appearance plan

Create a single app-local `System | Light | Dark` preference. Expose it in the persistent top toolbar and native macOS `View > Appearance` commands, driven by one shared observable source and persisted value. System follows the current macOS appearance and never changes global system settings. Test toolbar/menu synchronization, one active mode, persistence across relaunch, system appearance changes, and preservation of current section/draft/selection/review state. Use the project’s UI test isolation. Do not add Phase 01 UI in Phase 00.
