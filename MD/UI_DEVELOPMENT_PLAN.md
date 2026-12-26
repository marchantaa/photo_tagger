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
| Observation | New `FilterStudioModel` uses `@Observable` (macOS 27 minimum), kept separate from `TaggerModel` so filter edits don't re-render the keyword grid. `TaggerModel` stays an `ObservableObject` to limit churn; migrating it is its own later task. |
| Panel focus | The panel is non-activating and only becomes key for text fields. Verify that pickers, menus, and sheets work, and that sheets don't steal focus from Photos in a way that breaks click-to-tag. |
| Accessibility | Labels on all icon-only buttons, VoiceOver description of each condition row, state conveyed by more than color, and Dynamic Type-friendly fonts in new views (the existing S/M/L button sizes are left alone). |

## Approved design reference

The visual and interaction design is approved as of the second mockup iteration: `PhotoTaggerApp/FilterMockup.swift` (Debug-only, sample data; see its previews). Use its typography, spacing, colours, controls and navigation conventions for the later Intelligence, Review and Dashboard surfaces too. Design iteration stops here; remaining changes are listed below and made during implementation.

**Carried over from the mockup**
- Three columns when wide (saved filters | editor | preview); stacked editor with a persistent bottom results bar when narrow (under 860 pt).
- Group operators in one menu: ALL (blue), ANY (purple), NONE and NOT ALL (amber), each with an icon and text label, never colour alone. They map to `.and`, `.or`, `.not(.or)`, `.not(.and)`. A conditions row is `has` or `doesn't have` (`.missing`).
- Per-row validation with icon, text and outline (orange). Amber and orange are close, so check them in the accessibility pass.
- Plain-English sentence with an "Exact logic" disclosure that shows the precise `summary`.
- Results bar states: matches (green), no matching photos (neutral), searching library, N conditions need attention (orange), unable to read library (red).
- Wording: "Previewing filters never modifies your Photos library." and "Create Album in Photos…", with the replace-existing-album warning in the confirmation.
- Navigation: Tag, Filters, Intelligence, Review, Dashboard, Settings. **In release builds only available sections are shown** (Tag, Filters for now); in Debug the others appear dimmed. The navigation model supports all six from the start.

**Changes decided after the mockup review**
1. **Collapsible groups.** Each group can collapse to one line: operator, condition count, and a short summary ("Stadium or Tailgate"). Collapsed state is UI-only (not saved in the filter). Invalid rows inside a collapsed group show a warning on the group header.
2. **Filter management controls.** The editor header shows the active filter name with an unsaved-changes dot and a menu: New Filter, Save, Save As…, Duplicate, Rename, Delete, Revert Changes. (The mockup's Save/Clear buttons were present but clipped off the bottom of the 680 pt preview, so they never showed in the renders. Move them into the header.)
3. **Keyboard shortcuts**, active when the panel has key focus: ⌘1 Tag, ⌘2 Filters, ⌘N new filter, ⌘S save, ⇧⌘S save as, ⌘R refresh results, ⌘F search keywords, Esc leaves the results browser. Caveat: the panel is non-activating and only becomes key for text fields, so verify these work without breaking the click-to-tag flow or Photos' own shortcuts; use `.keyboardShortcut` on visible controls where possible.
4. **Results browser interactions (read-only first).** Single click selects, ⌘-click adds, ⇧-click selects a range, ⌘A selects all results, double-click enlarges, Space opens Quick Look, hover shows the photo's keywords. Single click is reserved for selection from the start so it can't change later. Right-click shows a context menu with only the actions that exist.
5. **Selection action bar.** Appears when photos are selected ("24 selected"). In this phase the only action is **Create Album in Photos…** (selection, or all matches when nothing is selected). Add/Remove Keywords and Analyse are placeholders for later phases and are not shown until their safeguards exist. Tagging from results is explicitly deferred.
6. **Sorting and sizing** in the results controls: Oldest first, Newest first, Random; thumbnail-size slider; refresh.

**Polish backlog (apply during Steps 2–3 and 7, judged on the real UI, not the mockup)**
- Thumbnails: the pastel tiles are placeholders only. Real derivatives load via `ThumbnailLoader` in Step 3. For tiles with no derivative or still loading, use one quiet neutral placeholder, not colour. Check the hover keyword overlay on real images.
- Surfaces: try system materials and hairline borders on the preview panel and results grid. Use semantic system styles so light, dark and increased contrast all work.
- Controls: make the "+ Condition / Group" buttons and the remove buttons quieter (smaller, full strength on hover or focus); consider a lighter operator menu. Keep the text labels on the group operators.
- Results toolbar: give sort, size and refresh more room, or move secondary ones into a menu. Make Create Album the prominent action once a result exists.
- Type: make the plain-English sentence the visually primary text in the editor, with the "In plain English" label smaller; add vertical spacing in condition rows and the exact-logic text.
- Check the success green against the blue/purple/amber group colours. Show saved-filter names in full where space allows (tooltip otherwise), and keep "Counts updated" subtle.
- Decide whether "Browse all N" stays a button or the thumbnail grid itself opens the browser (both is fine).
- Animate adding and removing conditions and cross-fade preview updates; respect Reduce Motion.

## Model changes

- `FilterDraft` (new, `FilterDraft.swift`): `indirect enum`/class tree with `id`, conversion to/from `FilterExpression`, and helpers to add, remove, and wrap nodes. Round-trip tests: `FilterExpression → FilterDraft → FilterExpression` is identity.
- `FilterStudioModel` (new, `@MainActor @Observable`): current draft, preview state, saved filters, selected saved filter. Owns the preview task and its cancellation.
- `SavedFilterStore` (new, non-UI): load/save JSON, atomic writes, corruption handling.
- `ThumbnailLoader` (new): extracted from `TaggerModel.thumbnail(for:)`; `TaggerModel` calls it. Behavior-preserving.
- `TaggerModel`: generalize `buildQueue(for:)` into `buildAlbum(name:uuids:)`. The keyword version calls it. Existing behavior and album names unchanged.
- `PhotosLibraryReader`: today `previewFilter` returns only a count and 12 oldest UUIDs. Browse all, sorting, hover keywords and album building need a second read-only call, e.g. `matches(for filter:)`, returning every matching asset as `(uuid, dateCreated, keywords)` using the same universe, query and evaluation as `previewFilter` so the counts agree. Newest-first is a reversed order; Random shuffles a stable seed so the order doesn't change on every redraw. Add cancellation checks. Shares the keyword read with `previewFilter` so one pass can serve both.
- `FilterDraft`: four group operators (`all`, `any`, `none`, `notAll`) in the UI model, converting to `.and`, `.or`, `.not(.or)`, `.not(.and)`, and back when a loaded expression matches one of those shapes. Expressions that don't fit (e.g. a bare `.not(.has)` at the top level, or `not` around a single condition) need a defined fallback in the draft; decide and test it in Step 2.
- `FilterSentence` (new, pure function): plain-English sentence generator beside `FilterExpression.summary`, with tests for nesting, exclusions and incomplete filters.
- `SavedFilter` gains `isFavorite`, `folder` (optional), and cached `lastCount` plus `countUpdatedAt`. Counts refresh in the background, one filter at a time, using the shared keyword read, never one full-library query per sidebar row.
- `NavigationModel` (new): the six sections, each with an `isAvailable` flag; release builds show only available ones.

## Steps

Each step ends with a build of the `Photo Tagger` scheme and a walkthrough of the Tag-mode workflows if the step touched shared code.

### Step 0 — Add the test target (done 2026-12-26)
**Result:** `PhotoTaggerTests` target and scheme added; 37 tests in 5 suites pass (75 cases counting each parameterised argument; Xcode reports 37). The test target depends on the app target so a test-only run always rebuilds the app first. The app's deployment target is 27.2, so the test target uses 27.2. Hosted tests needed `TEST_HOST`, `BUNDLE_LOADER` and a link to the app's `.debug.dylib` (see the changelog). Open items: tests aren't in the `Photo Tagger` scheme's test plan yet, and the dylib link only works in Debug. Consider moving the filter core into a framework or Swift package later, which would remove both workarounds.

- Add a unit test target (Swift Testing, `import Testing`) to the project and the `Photo Tagger` scheme/test plan. Set its deployment target to macOS 27.0 to match the app.
- Because the app is an executable target, tests use `@testable import` of the app module; confirm this works (the app's `PhotoTaggerApp.swift` has `@main`, which is fine for hosted tests). Keep SQLite fixtures under the test bundle's resources.
- The changelog's 107 passing checks (and the QA run's 72) were throwaway snippets and were never saved. Step 0 turns them into permanent tests. First tests cover the existing core so the harness is proven before new code lands: `FilterExpression` truth tables (and/or/not/missing, single-child groups), `validate()` (blank keyword, empty groups, depth limit), `summary` text, `Codable` round-trip, and `previewFilter` against a small generated SQLite fixture (zero matches is `.success`, an invalid filter is `.invalidFilter`, a missing database is `.failure`).
- **Exit:** `RunAllTests` passes from the scheme, and tests are included in the release checks.

### Step 1 — Split views and add the shell (built 2026-12-26; runtime walkthrough pending)
**Result:** done as described below, with the poll loop and the Tag text fields kept in the root `ContentView`. The navigation row adds about 36 pt above the Tag panel; check it doesn't hurt the everyday workflow. ⌘1/⌘2 are attached to the nav buttons and still need a check in the non-activating panel.
- Break `ContentViews.swift` into `KeywordPanelView` (today's body), `TopBar`, `CurrentTagsBar`, and the existing small views, with no behavior change.
- Add a `ModeSwitcher` and a `RootView` that hosts Tag mode and a Filters placeholder.
- **Exit:** the app looks and behaves the same in Tag mode; switching modes doesn't reset Tag state or interrupt `pollLoop`.

### Step 2 — Draft model and builder
- Implement `FilterDraft`, the group card and condition row views, keyword picker, and inline validation.
- **Per-node validation:** `FilterDraft` validates itself and returns issues keyed by node ID (`[UUID: [Issue]]`), so every offending row is flagged individually, e.g. two unselected conditions in different groups each show a warning. `FilterExpression.validate()` stays the authority for whether a filter is runnable and is not changed; a test asserts the draft's per-node result is empty exactly when `validate()` is empty.
- Show a live `summary` string and the validation issues under the editor.
- **Exit:** every `FilterExpression` form, including nested groups, `not`, and `missing`, can be built, round-trips, and shows the correct plain-English summary. Invalid drafts show issues on the specific rows and can't run.

### Step 3 — Preview
- Wire `FilterStudioModel` to `previewFilter` via a detached task with debounce and cancellation.
- Build the result panel: count "N of M," state differentiation (zero vs invalid vs failure), thumbnail grid with `ThumbnailLoader`.
- **Stale-preview rules:** every run gets a request number; only the latest may update the display. Any edit immediately marks the shown result "Out of date" (dimmed, with a spinner while recomputing). Starting a run cancels the previous task, and at most one query runs at a time. Add `Task.isCancelled` checks between the query phases of `previewFilter` so a cancelled run stops early. If real-library timing (Step 5) shows full re-reads are too slow, cache the keyword index per library refresh.
- Add the persistent results bar (narrow) with all five states, sorting, size slider, and the read-only results browser (selection, hover keywords, enlarge, Quick Look) on top of the new `matches(for:)` call, with lazy thumbnail loading.
- **Exit:** editing the filter updates the preview without blocking the UI; rapid edits never show stale results or pile up queries; a deliberately broken library path shows a failure message, not "0 matches"; the browser stays responsive with several hundred results.

### Step 4 — Saved filters
- Implement `SavedFilterStore` and the list UI (save current, load, rename, duplicate, delete).
- Sidebar with Favourites and folders, icons, cached counts and an "updated" time; header controls for New, Save, Save As, Duplicate, Rename, Delete, Revert and the unsaved-changes dot.
- Show `summary` for each saved filter (tooltip for truncated names). Warn when a saved filter references a keyword no longer in the library (still loadable, flagged).
- **Exit:** filters persist across relaunch; a corrupt file is handled without data loss or a crash; deleting only removes app-owned data.

### Step 5 — Performance and real-library check
- Read-only. Run previews against the real library: record time and memory, and compare a few filters with Photos' own counts. Check that `.has(k)` equals the keyword count in the grid.
- Decide whether the keyword index must be cached before album creation is built on top of it.
- **Exit:** measured timings are recorded in the changelog, and any needed fix is done.

### Step 6 — Act on a filter (the only write step)
- Add "Create Album in Photos…" (from the preview, the results browser, and the selection action bar) with the confirmation sheet (name, count, replace warning) and progress status.
- Reuse the status line for results; report partial failures with counts, as `buildQueue` does.
- **Exit:** the album contents equal the preview's match count (within photos that changed in between, which is reported). No Photos write occurs without the confirmation.

### Step 7 — Polish and verification
- Keyboard navigation, VoiceOver, Dynamic Type, and light/dark/contrast checks on new views (`accessibility-*` skills).
- Empty and loading states (no library, no keywords, Photos not running).
- Update `CURRENT_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md` (Phase 3 status), and `CHANGELOG.md`.
- **Exit:** the release checks below pass.

## Verification

- **Tests (Swift Testing, target added in Step 0):** each step adds its own coverage: `FilterDraft` round-trips (Step 2), preview state transitions and stale-result cancellation in `FilterStudioModel` (Step 3), `SavedFilterStore` load/save/corruption/atomic write (Step 4), and album-building logic with `PhotosAutomation` behind a protocol so no real Photos writes happen in tests (Step 5). UI behavior is checked manually and with previews; add XCUIAutomation only if requested.
- **Manual walkthrough on a real library:** compare preview counts to Photos Smart Album results for a few known filters; measure preview time at the library's real size and record it. This closes the open "performance at 100k+ photos" item.
- **Regression checklist (Tag mode):** select photos, click-to-tag, remove via chip ✕, recents, undo, S/M/L, work-queue right-click, Choose Library, panel stays on top and doesn't steal focus.

## Risks

| Risk | Mitigation |
|---|---|
| `previewFilter` loads every asset and keyword into memory per run; may be slow on large libraries | Debounce, cancel, and measure first (Step 5). If too slow, evaluate in SQL or cache the keyword index per library refresh as a follow-up. |
| Non-activating panel behaves oddly with sheets, popovers, and pickers | Prototype the picker and confirmation sheet in Step 1–2 before building more on them. Fall back to inline confirmation rather than a sheet. |
| Photos changes between preview and album creation | Rebuild from fresh UUIDs at confirm time and report any difference from the previewed count. |
| Small default panel (600×400 min) is cramped for a two-pane editor | Stack editor above preview at narrow widths; use a split view only when wide. |
| Thumbnail derivatives missing for some assets | Placeholder tile, never an error. |

## Decisions made

1. **Layout:** Filters is a mode inside the existing panel (Tag / Filters switcher). No second window.
2. **Tests:** a Swift Testing target is added as part of this work (Step 0 below). Tests are written alongside each step.
3. **Acting on results:** "Open matches in Photos as album" is the Phase 3 action.
4. **Minimum macOS version: 27.** New views may use current SwiftUI APIs without availability checks. Before writing the views, search the documentation for the macOS 27 SwiftUI additions (the `swiftui-specialist` and `swiftui-whats-new-27` skills apply), and confirm the target's deployment setting is 27.0.

## Out of scope, noted for later

- Metadata-changing actions from the results browser (add/remove keywords, titles, captions) and Analyse, which wait for the Review Center safeguards (Phases 4–5).
- Filters on titles, captions, or other fields not in the current `FilterExpression`, so saved-filter examples like "Missing titles" need a core extension first.

- Migrating `TaggerModel` to `@Observable`.
- Review Center and Dashboard views (Phases 5–6) that will use the navigation shell from Step 1.
