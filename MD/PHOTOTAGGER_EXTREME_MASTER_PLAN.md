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

- The native macOS SwiftUI app is organized into focused app, domain, Photos access, and view files. It now includes Tag, Filters, Intelligence, Review, Dashboard, and Settings.
- The original product phases through Personalization are implemented. Phase 03 has scoped implementation and native verification records. Phase 09 integration covered all six workspaces in Light and Dark.
- Phase 09 personal-use release acceptance was explicitly recorded. An installed v4/build 1 Apple Development signed app includes the selection polling cadence update. The installed executable hash is 2ad09f4f2bf421a6a7e237119556463d5e190cb406317fdd19cdce555cdac105, matching a retained Release candidate. The isolated polling regression passed 223 tests across 26 suites, and the clean Release build passed. Detailed evidence and limits are in MD/CURRENT_STATUS.md and QA/Phase09/.
- Branch main and origin/main remain at e24838e, the Phase 03 commit. Subsequent Phase 04–09 work and the polling update are present in the local worktree and remain uncommitted. The worktree and index contain pre-existing user work that must be preserved.
- The user reports the installed app is currently running smoothly. Live metadata write/Undo acceptance, representative multi-asset analysis accuracy, VoiceOver, automated UI tests, public distribution, and notarization remain deferred or unverified. Approximate live selection-detection and preview timings were recorded. Exact physical input-to-display latency and sub-frame flicker remain unmeasured. The polling fallback may delay change detection when input events are missed.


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

1. Foundation and architecture: complete.
2. Smart Filters: implemented and verified within documented scope; album creation remains explicitly confirmed.
3. Intelligence Engine: implemented with on-device Vision/OCR and vocabulary matching. Representative multi-asset accuracy remains unverified.
4. Review Center: implemented with proposals and explicit apply controls. Live write/Undo acceptance remains deferred.
5. Dashboard: implemented with work-set state and actions.
6. Personalization: implemented with inspectable, app-owned learned signals and aliases.
7. Phase 09 integration and personal-use acceptance: completed with documented limits. Polling cadence update installed; public distribution remains deferred.

See MD/IMPLEMENTATION_ROADMAP.md for current phase status and MD/CURRENT_STATUS.md for the installed artifact and worktree state.

## Immediate next implementation phase

No new feature phase is currently defined. Preserve the accepted personal-use state and the existing dirty worktree. If further work is desired, first choose a new scope. Any follow-up to measure live selection latency should be separately scoped and should preserve the review-before-write safety boundary.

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
