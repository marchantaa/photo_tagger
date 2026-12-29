# Design Specification — FrameWork Studio

## Source of truth

Use the copied [FrameWork Studio prototype](../Design/FrameWork%20Studio%20Prototype.html) and [Decision Guide](../Design/FrameWork%20Studio%20Decision%20Guide.md). The guide calls this a visual direction and explicitly says it does not represent live Photos integration. “FrameWork Studio” is a working design label; the app name remains Photo Tagger. Do not substitute the earlier Darkroom Atelier concept.

## Shared direction

- Native macOS SwiftUI implementation with top-level navigation for Tag, Filters, Intelligence, Review, Dashboard, and Settings.
- Adaptive density, compact evidence organization, semantic states, native resizable panes, and photographic content areas.
- SF system typography, SF Symbols, 4/8/12/16/24 point spacing rhythm, restrained surfaces, no decorative gradients, and accessible contrast/focus behavior.
- Prototype tokens and detailed per-workspace direction are transcribed in the Decision Guide; use them as visual targets, then validate with native controls and accessibility settings.

## Tag interaction invariants

- The full keyword tile is one semantic activation target. A checkbox-like symbol is an indicator, not a nested separate control.
- Full keyword text and counts remain available; keyword count and category count are distinct values.
- All, some, none, and disabled states have visibly distinct treatments. No selected photos means no tag action.
- Recent and category copies of one keyword must reflect one canonical identity and update together.
- Undo must restore the exact affected assets and their previous values even if the current Photos selection changes.
- Density, category search, category/inspector collapse, preview sizing, and result thumbnail sizing are prototype ideas. Persist only after native behavior is explicitly accepted.
- The guide's proposed mixed-state click behavior is unresolved: current behavior must be inspected and compared before any change.

## Appearance

Phase 01 planning target: provide one app-level System / Light / Dark preference in the always-visible top toolbar and in the native macOS View > Appearance menu. Both controls must read and change one shared preference, expose one active choice, and persist the app preference. System follows the Mac's current appearance without changing system-wide settings. Switching must preserve workspace and in-progress product state. Do not create two independent appearance states.

## Workspace boundaries

### Refined Phase 02 approved scope

The refined Phase 02 visual design package is approved for the **Tag workspace only**. Earlier planning text for full workspace customization is superseded for Phase 02. Keep the shared shell and Filters, Intelligence, Review, Dashboard, and Settings behavior protected. Future Intelligence references in the package are illustrative and out of scope. Visual design acceptance does not establish native implementation acceptance; see `PHASE_02G_0_ENGINEERING_PREFLIGHT.md`.

### Earlier Phase 02 planning direction (superseded where it conflicts)

- Plan full workspace customization across the Photo Tagger workspaces. The detailed user controls, scope per workspace, persistence, and reset behavior must be made explicit in the Phase 02 design plan before implementation.
- Keep workspace customization compatible with a future Intelligence integration. This is an architectural/design constraint only; Phase 02 adds no Intelligence functionality and does not alter analysis, proposals, vocabulary matching, or apply behavior.
- Preserve the shared FrameWork Studio shell and all existing workspace behavior unless a separate, explicit product decision approves a change. D6 Tag toolbar overflow is included in Phase 02 planning.

- Filters preserve Boolean expression behavior, preview-only semantics, saved-filter handling, and separate explicit album creation.
- Intelligence preserves on-device provider provenance, confidence distinctions, existing-vocabulary mapping, and unmatched detections.
- Review preserves per-item/per-proposal decisions and explicit apply safeguards.
- Dashboard shows verified source data and clearly identifies review-batch scope; defer unsupported metrics.
- Settings preserve app-owned personalization, aliases, and reset scope.

## Accessibility and responsive behavior

Retain recognizable top navigation at narrow widths; allow contextual panes to collapse while the main workspace grows. Verify keyboard activation and focus stability, VoiceOver names and mixed values, Increase Contrast, Reduce Motion, Dynamic Type/large text, and window resizing. Use native semantic controls and materials where they meet the reference.

## Approval-sensitive behaviors

Do not change direct-tagging semantics, filter/album behavior, AI proposal/apply behavior, aliases, personalization, or reset scope as visual cleanup. The prototype recommends a shared appearance preference and placement; new product behavior beyond that accepted direction must be called out before implementation.
