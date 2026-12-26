# UI Upgrade — Development Plan

Covers the remaining Phase 3 (Smart Filters) UI work and the navigation shell that later phases (Review Center, Dashboard) will plug into. Parent documents: [Master plan](PHOTOTAGGER_EXTREME_MASTER_PLAN.md), [Roadmap](DEVELOPMENT_ROADMAP.md).

## Starting point

- `ContentViews.swift` (305 lines) holds the whole UI: top bar, "On selection" chips, a keyword grid with sections, `KeywordButton`, `TagChip`, `FlowLayout`.
- The window is a non-activating floating `NSPanel` hosting `ContentView` (`PhotoTaggerApp.swift`). Min size 600×400.
- The filter core is ready to consume: `FilterExpression` (`has`/`and`/`or`/`not`, `validate()`, `summary`, `Codable`) and `PhotosLibraryReader.previewFilter` returning `FilterPreviewResult` (`.success` / `.invalidFilter` / `.failure`).
- `TaggerModel` is an `ObservableObject` using `@Published`. Thumbnails are loaded synchronously from `resources/derivatives` by UUID.
- **Gate:** run `/qa-filter` and resolve any findings before Step 2 below. This plan assumes the core passes.

## Goals

1. Let a user build, inspect, and save AND/OR/NOT/missing-keyword filters without ever writing to Photos as a side effect.
2. Show an unambiguous preview (count, total, thumbnails) before any action on a filter's results.
3. Keep every existing workflow working: floating panel, click-to-tag, recents, counts, work queues, undo, S/M/L sizes.
4. Add a navigation shell so Review and Dashboard surfaces can be added later without reworking the layout.

## Non-goals

- No recognition, suggestions, review, or dashboard content (Phases 4–6). Only placeholders in navigation if needed.
- No change to filter semantics or the SQLite reader's query logic, other than what's listed under "Model changes."
- No visual redesign of the keyword grid beyond what the shell requires.

## Design decisions

| Topic | Decision |
|---|---|
| Layout | Keep the one floating panel. Add a mode switcher (segmented control) in the top bar: **Tag** (today's view) and **Filters**. Tag mode is unchanged and remains the default on launch. |
| Builder model | A UI-only editable tree, `FilterDraft`, with stable `UUID` node IDs (needed for SwiftUI identity and editing). It converts to and from `FilterExpression`. The core enum stays unchanged. |
| Filter editor | Nested group cards: each group has an AND/OR picker, rows of conditions, "Add condition", "Add group", and remove. Each condition is `has` / `doesn't have` plus a keyword picker. `doesn't have` maps to `.missing`. A "Not (group)" toggle on a group maps to `.not`. |
| Keyword input | Searchable picker over `model.allKeywords` only. No free text, which preserves vocabulary spelling (case-sensitive match). |
| Invalid states | Show `FilterExpression.Issue.message` inline next to the offending part and disable Preview/actions. Never evaluate an invalid filter. |
| Preview | Runs only on an explicit edit-debounce (about 400 ms) in a detached task, cancelling any stale run. States: idle, running, result, invalid, failure. Zero matches is shown as a normal result ("0 of 12,431 photos"), visually distinct from failure. |
| Thumbnails | Sample UUIDs from `FilterPreview.sampleIDs` rendered in a grid. Loaded lazily off the main thread with the existing cache logic moved into a small `ThumbnailLoader`. Placeholder when a derivative is missing. |
| Saved filters | App-owned JSON in Application Support (`SavedFilters.json`), `Codable` of `[SavedFilter]` (`id`, `name`, `expression`, `createdAt`). Row shows `name` plus `expression.summary`. Rename, duplicate, delete. Loading tolerates a corrupt file by keeping a backup and reporting it. |
| Acting on results | Phase 3 action is **"Open matches in Photos as album"**, reusing the work-queue mechanism generalized from `buildQueue(for:)`. This writes an album to Photos, so it needs a confirmation sheet stating the album name, the number of photos, and that an existing album with that name will be replaced. Capped and chunked as today. |
| Concurrency | Follow the existing pattern (detached task calling `nonisolated` reader). No Combine in new code. |
| Observation | Keep `ObservableObject` for `TaggerModel` to limit churn. New state lives in a separate `FilterStudioModel`, so filter edits don't re-render the keyword grid. Revisit `@Observable` migration as its own task. |
| Panel focus | The panel is non-activating and only becomes key for text fields. Verify that pickers, menus, and sheets work, and that sheets don't steal focus from Photos in a way that breaks click-to-tag. |
| Accessibility | Labels on all icon-only buttons, VoiceOver description of each condition row, state conveyed by more than color, and Dynamic Type-friendly fonts in new views (the existing S/M/L button sizes are left alone). |

## Model changes

- `FilterDraft` (new, `FilterDraft.swift`): `indirect enum`/class tree with `id`, conversion to/from `FilterExpression`, and helpers to add, remove, and wrap nodes. Round-trip tests: `FilterExpression → FilterDraft → FilterExpression` is identity.
- `FilterStudioModel` (new, `@MainActor ObservableObject`): current draft, preview state, saved filters, selected saved filter. Owns the preview task and its cancellation.
- `SavedFilterStore` (new, non-UI): load/save JSON, atomic writes, corruption handling.
- `ThumbnailLoader` (new): extracted from `TaggerModel.thumbnail(for:)`; `TaggerModel` calls it. Behavior-preserving.
- `TaggerModel`: generalize `buildQueue(for:)` into `buildAlbum(name:uuids:)`. The keyword version calls it. Existing behavior and album names unchanged.
- `PhotosLibraryReader`: add `uuids(for filter:)` (or a `limit`-less variant of the preview path) for building an album. Read-only and uses the same universe and evaluation as `previewFilter`, so counts match.

## Steps

Each step ends with a build of the `Photo Tagger` scheme and a walkthrough of the Tag-mode workflows if the step touched shared code.

### Step 1 — Split views and add the shell
- Break `ContentViews.swift` into `KeywordPanelView` (today's body), `TopBar`, `CurrentTagsBar`, and the existing small views, with no behavior change.
- Add a `ModeSwitcher` and a `RootView` that hosts Tag mode and a Filters placeholder.
- **Exit:** the app looks and behaves the same in Tag mode; switching modes doesn't reset Tag state or interrupt `pollLoop`.

### Step 2 — Draft model and builder
- Implement `FilterDraft`, the group card and condition row views, keyword picker, and inline validation.
- Show a live `summary` string and the validation issues under the editor.
- **Exit:** every `FilterExpression` form, including nested groups, `not`, and `missing`, can be built, round-trips, and shows the correct plain-English summary. Invalid drafts show issues and can't run.

### Step 3 — Preview
- Wire `FilterStudioModel` to `previewFilter` via a detached task with debounce and cancellation.
- Build the result panel: count "N of M," state differentiation (zero vs invalid vs failure), thumbnail grid with `ThumbnailLoader`.
- **Exit:** editing the filter updates the preview without blocking the UI; rapid edits never show stale results; a deliberately broken library path shows a failure message, not "0 matches."

### Step 4 — Saved filters
- Implement `SavedFilterStore` and the list UI (save current, load, rename, duplicate, delete).
- Show `summary` for each saved filter. Warn when a saved filter references a keyword no longer in the library (still loadable, flagged).
- **Exit:** filters persist across relaunch; a corrupt file is handled without data loss or a crash; deleting only removes app-owned data.

### Step 5 — Act on a filter
- Add "Open matches in Photos as album" with the confirmation sheet (name, count, replace warning) and progress status.
- Reuse the status line for results; report partial failures with counts, as `buildQueue` does.
- **Exit:** the album contents equal the preview's match count (within photos that changed in between, which is reported). No Photos write occurs without the confirmation.

### Step 6 — Polish and verification
- Keyboard navigation, VoiceOver, Dynamic Type, and light/dark/contrast checks on new views (`accessibility-*` skills).
- Empty and loading states (no library, no keywords, Photos not running).
- Update `CURRENT_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md` (Phase 3 status), and `CHANGELOG.md`.
- **Exit:** the release checks below pass.

## Verification

- **Tests (Swift Testing), if a test target is added or already approved:** `FilterDraft` round-trips, validation surfacing, `SavedFilterStore` load/save/corruption, and `previewFilter` against a small fixture database. There is no test target today, so adding one is a decision for you (see below).
- **Manual walkthrough on a real library:** compare preview counts to Photos Smart Album results for a few known filters; measure preview time at the library's real size and record it. This closes the open "performance at 100k+ photos" item.
- **Regression checklist (Tag mode):** select photos, click-to-tag, remove via chip ✕, recents, undo, S/M/L, work-queue right-click, Choose Library, panel stays on top and doesn't steal focus.

## Risks

| Risk | Mitigation |
|---|---|
| `previewFilter` loads every asset and keyword into memory per run; may be slow on large libraries | Debounce, cancel, and measure first. If too slow, evaluate in SQL or cache the keyword index per library refresh as a follow-up. |
| Non-activating panel behaves oddly with sheets, popovers, and pickers | Prototype the picker and confirmation sheet in Step 1–2 before building more on them. Fall back to inline confirmation rather than a sheet. |
| Photos changes between preview and album creation | Rebuild from fresh UUIDs at confirm time and report any difference from the previewed count. |
| Small default panel (600×400 min) is cramped for a two-pane editor | Stack editor above preview at narrow widths; use a split view only when wide. |
| Thumbnail derivatives missing for some assets | Placeholder tile, never an error. |

## Decisions needed from you

1. **Layout:** a mode switcher inside the existing panel (proposed), or a second separate window for Filters?
2. **Tests:** add a Swift Testing target now so the filter, draft, and store logic can be covered?
3. **Acting on results:** is "Open matches in Photos as album" the right first action, or do you want filters to also feed the future Review work set only?
4. **Minimum macOS version**, since it affects which SwiftUI APIs the new views can use.

## Out of scope, noted for later

- Migrating `TaggerModel` to `@Observable`.
- Review Center and Dashboard views (Phases 5–6) that will use the navigation shell from Step 1.
