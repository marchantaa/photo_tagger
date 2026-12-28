# Implementation Roadmap

Sequence work in small, reviewable phases. Preserve the current application and its data contracts; this is a modernization, not a replacement app.

| Phase | Scope | Exit evidence | Status |
| --- | --- | --- | --- |
| 00 — Baseline and preparation | Inventory project/Git, verify backup and approved references, document architecture/risks, run baseline build and tests. | Complete Phase 00 docs and reference copies; no app source behavior changed. | Complete |
| 01 — Shared design system and shell | Add shared semantic design tokens and native shell/navigation; implement persistent System/Light/Dark state shared by toolbar selector and View > Appearance commands. | Build and UI evidence in both appearances; settings survive relaunch; switching preserves workspace state; existing navigation and tests remain valid; required screenshots and visual review. | ACCEPTED — PASS WITH DEFERRALS (2026-12-28) |
| 02 — Tag workspace redesign | Correct D6 toolbar overflow and redesign Tag workspace using approved FrameWork Studio references. Preserve current manual tagging behavior, exact-asset Undo, Photos integration, selection behavior, and regression safeguards. | Approved detailed requirements; minimum/compact/normal widths; no lost actions; state and batch coverage; duplicate keyword identity; keyboard/accessibility coverage; exact-target Undo; no production Photos writes in QA. | Planning only; separate design/implementation approval required |
| 03 — Filters | Modernize saved filters, rule builder, query summary, preview/contact sheet and explicit album action. | Existing expression/preview/store semantics preserved; album creation remains an explicit confirmed operation. | Not started |
| 04 — Intelligence | Modernize selected-photo analysis and compact evidence presentation. | On-device Vision/OCR provenance and confidence remain distinct; vocabulary mapping/unmapped detections and privacy boundaries verified. | Not started |
| 05 — Review | Modernize review queue, per-proposal actions, outcome handling and apply confirmation. | No automatic AI writes; explicit apply scope, failures, retries and zero-proposal states verified. | Not started |
| 06 — Dashboard | Modernize library context, audit strip, review next action and verified metrics. | Metrics reconcile to their defined scope and source. | Not started |
| 07 — Settings | Modernize personalization, alias and storage/reset presentation. | Persistence and reset scope remain exact; destructive actions remain confirmed. | Not started |
| 08 — Approved productivity enhancements | Implement only individually approved additions from the prototype/decision process. | Each addition has an acceptance decision, stated scope and regression coverage. | Not started |
| 09 — Final integration | Cross-workspace integration, regression, accessibility, responsive and visual QA; resolve release/signing prerequisites. | All acceptance criteria met and final human visual/product review complete. | Not started |

## Phase 01 implementation decisions

- `AppAppearanceStore` is created once by `PhotoTaggerApp`, injected into the existing panel's `ContentView`, and passed into native scene commands. Both appearance controls therefore share the same observable source of truth and storage key.
- System mode uses SwiftUI's `preferredColorScheme(nil)` behavior; Light and Dark request an app presentation scheme. No system-wide preference is changed.
- The `FrameWorkTheme` wrapper supplies a resolved light/dark palette from the active SwiftUI color scheme, so System tracks macOS appearance changes.
- `ContentView` retains its state identity across preference changes. The existing workspace switch and state ownership remain intact.
- The shell shows the actual keyword count from the existing library snapshot and the actual review ready-to-apply count. It does not show prototype/demo totals.
- UI-test appearance overrides use a separate `UserDefaults` suite. No production appearance preference is reset by UI tests.

Phase 01 is **ACCEPTED — PASS WITH DEFERRALS**. D6 Tag overflow is deferred to Phase 02. D7 Filters clipping is deferred to Phase 03, attribution unresolved; investigate Open in Tag Queue intrinsic width with active preview results. VoiceOver was waived; other unperformed accessibility checks remain unverified. See `../QA/PHASE_01_FINAL_ACCEPTANCE.md`. Phase 02 implementation has not started.

Phase 01 source implementation and final acceptance are complete. Historical launch and test counts remain recorded in their original QA reports and are not combined with the final verification runs. Automated UI tests remain suspended. The final acceptance and remaining limitations are recorded in `../QA/PHASE_01_FINAL_ACCEPTANCE.md`. Phase 02 implementation has not started and awaits separately approved requirements.
