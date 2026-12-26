# PhotoTagger Extreme — Master Plan

## Purpose

Evolve the existing macOS Photo Tagger into a safe, review-first assistant for organizing an Apple Photos library. Preserve the working app and its current behavior while adding intelligent suggestions, expressive filters, and clear processing status.

## Product principles

1. **Apple Photos keywords are the vocabulary.** Suggestions must match existing keywords where possible. New keywords require an explicit user decision and must not silently expand the vocabulary.
2. **People approve changes.** Recognition produces proposals. The app shows the source photo and proposed keyword, title, and caption changes before applying them, with batch review and per-item correction.
3. **Protect originals.** Keep original image and video assets untouched. Read library data without modifying the Photos database directly. Apply approved metadata through supported Photos operations, and make every app-applied change reversible where the Photos interface allows it.
4. **Make progress visible.** Each eligible photo has a clear state such as not processed, analyzing, awaiting review, approved/applied, skipped, or failed. Counts and errors must reconcile with the selected work set.
5. **Keep existing workflows.** Preserve the floating panel, current selection tagging, keyword counts, recent keywords, work queues, and undo while the app is reorganized.
6. **Keep the user in control.** No automatic bulk writes, destructive library operations, or hidden processing. Explain permission needs, failures, and what will change.

## Scope

### In scope

- Complex photo filtering with AND, OR, NOT, missing-keyword, and grouped combinations.
- On-device or otherwise explicitly selected image analysis that maps recognized content to the user's Photos keyword vocabulary.
- Suggested titles and captions, presented as editable proposals.
- A review center with individual and batch approval, corrections, skip, and undo.
- A dashboard with per-photo processing states, totals, pending work, failures, and retry paths.
- Optional personalization from the user's accepted and corrected suggestions, with understandable controls and reset behavior.

### Out of scope until separately decided

- Replacing Apple Photos or maintaining a competing photo library.
- Editing original image/video bytes.
- Automatically publishing or sharing captions.
- Writing to Photos without review.
- Cloud upload of personal media without a separately reviewed privacy and product decision.

## Current baseline

- One Swift source file, `PhotoTaggerApp/PhotoTaggerApp.swift` (1,021 lines), contains app setup, model, AppleScript integration, SQLite reads, and SwiftUI views.
- The app reads the Photos SQLite database with `SQLITE_OPEN_READONLY` to discover keywords, counts, and queue candidates.
- It reads and writes selected-item keywords through AppleScript/Photos. Work queues create and populate ordinary Photos albums.
- Existing capabilities include keyword grouping and counts, multi-photo selection tagging, recent keywords, a 20-action undo stack, one-keyword-only work queues, thumbnails, library selection, and a text keyword filter.
- Not yet implemented: Boolean/grouped filters, image recognition, generated suggestions, review center, processing dashboard, title/caption workflows, and personalization.
- Baseline commit: `8308e33` (`Baseline existing Photo Tagger app`).
- Verification: the `Photo Tagger` scheme built successfully on 2026-12-26. No runtime walkthrough has been performed.

## Target architecture direction

Refactor in small, compiling steps. Keep responsibilities explicit and make Photos access a boundary that can be reviewed and tested independently.

- **App shell and window:** app delegate, floating panel, lifecycle, and dependency setup.
- **Photos library access:** selection reads, supported metadata writes, library keyword/count reads, queue operations, and permission/error reporting.
- **Domain models:** photo identity, keywords, filter expressions, analysis results, suggestions, review decisions, and processing states.
- **Filtering:** a composable predicate model with explicit AND/OR/NOT semantics and missing-keyword support.
- **Intelligence:** image input, recognition provider interface, vocabulary matching, confidence/provenance, and title/caption generation. Keep provider choice behind an interface until privacy, platform support, and quality are evaluated.
- **Review and history:** editable proposals, batch actions, change records, and undo/restore behavior.
- **Views:** existing keyword panel plus focused filter, review, and dashboard surfaces.
- **Persistence:** store app-owned job and review state separately from the Photos database. Define recovery and deletion behavior before implementation.

## Safety and data rules

- Treat Photos as the source of truth for existing keyword names and applied metadata.
- Never update Photos' SQLite database directly; use it only for read-only queries if retained.
- Keep originals unchanged. Treat titles, captions, and keywords as metadata edits and show their exact before/after values.
- Before a batch apply, show the number of affected assets and the fields that will change.
- Record enough prior values to undo app-applied changes. Report partial failures per photo; do not claim an entire batch succeeded when only part did.
- Do not infer a successful write from a successful request alone; refresh and reconcile the resulting Photos metadata.
- Store only the minimum app-owned information needed to resume review. Explain where it is stored and provide a clear reset path.

## Delivery sequence

1. **Foundation:** keep this plan current, establish the Git baseline, and confirm the existing build.
2. **Architecture:** split the single source file into focused files without behavior changes. Build after each coherent extraction.
3. **Smart Filters:** define filter semantics and add AND, OR, NOT, missing-keyword, and grouped rules over indexed Photos metadata.
4. **Intelligence Engine:** evaluate privacy-preserving recognition options, map results to the authoritative vocabulary, and produce confidence-scored proposals.
5. **Review Center:** add editable suggestions, batch approval, correction, skip, apply, and undo with per-item outcomes.
6. **Dashboard:** expose work-set totals and processing states, including resumable pending reviews and actionable failures.
7. **Personalization:** learn from corrections only with clear controls, explainable effects, and reset support.

Each phase should preserve the prior phase's behavior, document user-visible changes, and build successfully before moving on. Add tests when the user requests testing or when a phase explicitly adopts a test plan.

## Immediate next implementation phase

After this foundation, prioritize Smart Filters for direct day-to-day value. Start with a filter expression model and documented truth-table semantics, then implement a preview/count before applying a filter to a work queue. Do not alter Photos metadata as a side effect of filtering.

## Decisions to make during later phases

- Minimum macOS version and supported Photos library/media types.
- Recognition framework/provider and whether analysis stays entirely on device.
- Exact Photos fields supported for titles and captions and their undo behavior.
- Whether processing jobs persist across relaunch and how users clear them.
- Filter behavior for videos, hidden items, trashed items, and assets with unavailable originals.
- Confidence thresholds and how uncertain suggestions are presented.

## Document map

- [Current architecture](CURRENT_ARCHITECTURE.md)
- [Development roadmap](DEVELOPMENT_ROADMAP.md)
- [Changelog](CHANGELOG.md)
