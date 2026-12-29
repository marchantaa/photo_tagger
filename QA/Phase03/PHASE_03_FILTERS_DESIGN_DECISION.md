# Phase 03 Filters — proposed design decisions

## Layout
Measure the available Filters workspace width. Use three panes when their minimum widths, padding and dividers fit. At intermediate widths move saved filters into a labeled drawer. At narrow widths stack editor and preview with a section switcher, keeping the draft and preview state intact. Use wrapping or vertical album actions and an adaptive sample grid. Preserve keyboard access and accessible names for drawer triggers and dismissal.

## Album actions
Route Create Album and Open in Tag Queue, including sidebar shortcuts, through the same confirmation flow. Show the proposed album name, fresh match count and intended action. Default to creating a uniquely named album without deleting existing albums. If replacement is offered, require a separate explicit choice for a positively identified existing album. Block replacement when existence or identity is unknown. Recheck immediately before acting and fail closed on ambiguity. Never silently delete an album. Surface partial failures and only switch to Tag after successful queue creation.

## Verification
Use isolated fixtures and scripting fakes to test width tiers, long names, preview invalidation, empty/error states, saved-filter persistence, confirmation cancellation, unknown existence, name collisions and partial album failures. Preserve Tag behavior. Native acceptance, live Photos and automated UI tests require separate authorization. Keep staging and commits unchanged during implementation.

## Approval
Proposed for user approval before Phase 03 source implementation.
