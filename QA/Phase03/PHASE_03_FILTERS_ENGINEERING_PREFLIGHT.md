# Phase 03 — Filters engineering preflight

## Scope

Read-only source and documentation review after Phase 02G.5 acceptance. No Filters implementation, builds, live Photos operations or automated UI tests were performed for this preflight.

## Current contracts

- FilterExpression supports exact, case-sensitive keyword membership and nested AND, OR and NOT. Validation rejects blank keywords, empty groups and excessive depth.
- FilterDraft owns stable node IDs and converts to expressions. Some noncanonical expressions round-trip semantically rather than structurally.
- FiltersModeView retains draft and preview across workspace switches. Draft edits cancel or invalidate stale preview results. A zero-match result differs from invalid input and library failure.
- SavedFilterLibrary and SavedFilterStore manage named filters, favorites, folders, dirty drafts and atomic JSON persistence. Unreadable files must not be overwritten; malformed JSON is backed up.
- Preview is read-only. Album creation rechecks matches, then AlbumBuilder may delete and rebuild an existing album with the same name. The confirmation sheet warns about replacement. Open in Tag Queue creates or replaces a Photos album and switches to Tag after success.
- Existing tests cover expressions, drafts, library states, persistence, preview and album scripting seams.

## Findings

1. D7 remains open. The three-pane layout has minimum widths of 170, 280 and 180 points plus padding and dividers. The preview action row contains both Create Album and Open in Tag Queue. Its intrinsic width may add pressure. Historical attribution to Phase 01 remains unresolved.
2. The Open in Tag Queue action can replace a named album without the same confirmation sheet used for Create Album. Review the intended confirmation and replacement policy before changing this flow.
3. The album-name existence check is asynchronous. The confirmation sheet permits Create while checking or after an unknown result and displays a conservative replacement warning. Review whether the desired policy requires a fresh explicit replacement decision.
4. The preview sample grid and saved-filter sidebar need native width, long-name, keyboard and accessibility review with active results. No new native passes are claimed.

## Proposed checkpoints

1. Product/design preflight — agree on responsive layout, action placement and explicit album replacement behavior. Preserve Tag and shared shell behavior.
2. Layout and interaction implementation — address D7 with measured width constraints and accessible controls. Preserve saved-filter and expression semantics.
3. Isolated verification — exercise narrow and wide layouts, long names, preview success/empty/error, stale preview cancellation, saved-filter persistence and simulated album outcomes. Keep live Photos and UI automation separately authorized.
4. Native acceptance — review actual window widths, appearance, keyboard and accessibility within the agreed scope. Record deferrals explicitly.

## Decision needed

Approve the Phase 03 design and album-action policy before source implementation. The existing Phase 02G.5 approval does not authorize Phase 03 coding.
