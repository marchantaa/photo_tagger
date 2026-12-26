# Development Roadmap

## Phase 1 — Foundation

**Status: Complete**

- Save the product direction and phase sequence in the master plan.
- Record the existing architecture and implementation status.
- Add a Git baseline commit before application changes.
- Build the current app.

**Exit criteria:** baseline is recoverable, documentation is in the project, and the unchanged app builds.

## Phase 2 — Architecture

**Status: Complete**

- Extract app shell, domain/model, Photos access, library query, and views into focused Swift files.
- Keep the existing floating panel and user workflows intact.
- Clarify the boundary between read-only library inspection and user-approved Photos writes.
- Update `CURRENT_ARCHITECTURE.md` as extractions land.

Completed the extraction into app setup, configuration, keyword grouping, model, read-only library reader, Photos automation, and view files. The active scheme built successfully. The extraction preserved behavior and kept SQLite library reads separate from AppleScript Photos operations.

**Exit criteria:** behavior remains equivalent, Photos access has explicit service boundaries, and the project builds. Met for this phase.

## Phase 3 — Smart Filters

**Status: In progress.** Done: typed `FilterExpression` (`SmartFilter.swift`) with documented empty-group, nesting, and validation rules; read-only `PhotosLibraryReader.previewFilter` returning a `FilterPreviewResult` (`.success` with match count and sample IDs, `.invalidFilter` with issues, or `.failure` with a typed `FilterFailure` reason, so zero matches is never confused with an error). Unverified: results against a real library and performance at 100k+ photos; run previews in a detached task. Remaining: filter builder UI, preview display with thumbnails, saved filters.

- Define a typed filter expression supporting AND, OR, NOT, keyword presence, and keyword absence.
- Specify empty-group and nested-group behavior before wiring the UI.
- Preview matching photo counts and sample results before creating or acting on a work set.
- Keep filtering read-only and make saved filters understandable.

**Exit criteria:** users can compose and inspect complex filters with unambiguous results, and filters never modify metadata.

## Phase 4 — Intelligence Engine

**Status: Planned**

- Compare eligible recognition options for supported macOS versions, privacy, latency, and quality.
- Keep analysis behind a provider interface.
- Match detected subjects/scenes to existing Photos keywords, preserving exact vocabulary spelling.
- Attach confidence and evidence/provenance to every proposal; mark low-confidence results for review.
- Propose titles and captions as editable text.

**Exit criteria:** analysis yields reviewable proposals for a selected work set without writing to Photos.

## Phase 5 — Review Center

**Status: Planned**

- Show each photo with suggested keywords, title, and caption.
- Support accept, reject, edit, and batch decisions.
- Preview exact metadata changes and confirm before applying.
- Store per-photo outcomes and enough prior metadata for undo.
- Re-read Photos after applying and report partial failures accurately.

**Exit criteria:** users can safely review and apply a batch with corrections and reliable, visible outcomes.

## Phase 6 — Processing Dashboard

**Status: Planned**

- Show totals for selected/in-scope, not processed, analyzing, pending review, applied, skipped, and failed.
- Keep counts consistent with the underlying work set.
- Provide resume, retry, and open-review actions where appropriate.
- Make errors actionable and distinguish unavailable media from analysis failures.

**Exit criteria:** a user can tell exactly which photos have been processed and what remains.

## Phase 7 — Personalization

**Status: Planned**

- Use accepted and corrected suggestions to improve future matching.
- Explain what signal was learned and how it affects proposals.
- Provide disable, inspect, and reset controls.
- Keep learned state app-owned and separate from Photos originals and database internals.

**Exit criteria:** personalization is controllable, explainable, and removable.

## Release checks for each phase

- Build the active scheme.
- Confirm existing workflows still work when the phase touches them.
- Review all Photos writes and ensure the UI states the exact effect before applying.
- Update this roadmap and `CHANGELOG.md` with completed work and known limitations.
