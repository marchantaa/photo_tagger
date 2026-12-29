# Phase 02G — Controlled Implementation Plan

**State:** proposed checkpoints; implementation is not authorized. See [`PHASE_02G_0_ENGINEERING_PREFLIGHT.md`](PHASE_02G_0_ENGINEERING_PREFLIGHT.md) for verified architecture and blockers.

1. **02G.1 — Workspace foundation and persistence:** Tag-only split layout, saved/effective pane state, feasible resizing, temporary drawers, restoration and reset.
2. **02G.2 — Keyword presentation, search, density and toolbar:** exact-string synchronized tiles, existing category grouping, S/M/L, compact toolbar and complete New Keyword flow.
3. **02G.3 — Selection inspector, local preview and persistent selection scope:** ID-backed local focus separate from the live Photos selection; explicit valid/refreshing/invalid scope.
4. **02G.4a — Verified write outcomes and reconciliation:** architect-approved per-asset results and targeted metadata reads. No silent retry. This is a prerequisite for outcome-specific feedback.
5. **02G.4b — Operation feedback and shared Undo synchronization:** verified outcome messages and all Undo affordances bound to the existing authoritative 20-step history.
6. **02G.5 — Integration and regression verification:** Tag behavior, shared-shell and protected-workspace regression, native accessibility and responsive acceptance.

For source files, dependencies, protected contracts, tests, manual acceptance, risks, rollback, and decisions, use the corresponding checkpoint rows in the preflight report. Automated UI tests remain suspended unless separately authorized. No Phase 02 source work may start before architectural review and implementation authorization.
