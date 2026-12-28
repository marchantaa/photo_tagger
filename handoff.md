## Latest relay — Phase 01 final acceptance and local checkpoint (2026-12-28)

### Status

- Run ID: 20261228-PHASE01-FINAL-CHECKPOINT
- Owner: codex
- Status: READY_TO_COMMIT
- Previous HEAD at preflight: `3927c11183dfe9a5914a4ce15ba984211f32f8ab` (`Phase 7+: add custom keyword alias teaching for Intelligence`)
- Authorized checkpoint message: `Complete Phase 01 FrameWork Studio foundation`

### Final acceptance

Phase 01 is **ACCEPTED — PASS WITH DEFERRALS** after ChatGPT architect acceptance and Grok final independent visual sign-off. No known Phase 01 shared-shell visual blockers remain. Preserve accepted design system, Option B standard NSWindow, D1/D2/D4/D5/D8, V1/V2/R1, read-only Photos integration, and persistence.

Final results: Andy menu 10/10, V1 8/8, V2 14/14; Claude appearance regression 7/7; Grok accepted six of six final menu screenshots. Build and test runs remain distinct: compile-only build 0 errors; latest targeted appearance tests 6/6; previous corrective targeted run 126/126; earlier unit-only run 186 cases with zero failures. No combined test total is reported.

D6 Tag toolbar overflow is deferred to Phase 02. D7 Filters clipping is deferred to Phase 03 with attribution unresolved; Phase 03 investigates Open in Tag Queue width pressure while active preview results are present. VoiceOver is waived; other unperformed accessibility checks remain unverified. Keep on Top was not independently reverified. Unavailable-library visuals, production Photos writes/Undo, binary inspection, and every appearance frame remain unverified. Automated UI tests remain suspended. Earlier app closure was intentional/user-initiated, not a crash.

No standalone Grok final report is available; preserve the supplied summary with accurate attribution in `QA/PHASE_01_FINAL_ACCEPTANCE.md`. Evidence images and ZIP remain local but excluded from Git after review found real Photos thumbnails and unrelated desktop/menu-bar context.

### Phase 02 handoff

Phase 02 is Tag workspace redesign. Preserve the accepted shell and `Design/FrameWork Studio Decision Guide.md` / `Design/FrameWork Studio Prototype.html`. Preserve manual tagging behavior, exact-asset Undo, Photos integration, and regression safeguards. Include D6 overflow correction. ChatGPT will separately approve Phase 02 requirements; implementation has not begun.

### Human Receipt

- Status: `READY_TO_COMMIT`.
- Andy authorized this local checkpoint with the exact message above.
- No push, installation, Photos production write, automated UI test, or Phase 02 implementation.

---

## Historical relay notes

Prior relay rounds and their `BLOCKED_HUMAN` / `NEEDS_QA` receipts are preserved below as historical records. They are superseded by the final acceptance and current receipt above.

## Latest relay — D4 / R1 final menu hierarchy correction (2026-12-28)

### Task and accepted results

Scope is only the confirmed D4 native View menu and R1 toolbar menu extra submenu levels. V1 native selection checkmarks and V2 compact toolbar remain accepted: Andy V1 8/8, Andy V2 14/14, Claude appearance regression 7/7, Grok V1 PASS, Grok V2 PASS. Option B standard `NSWindow` remains accepted. Grok confirmed D4 and R1 from all six corrective menu screenshots.

### Correction

Root cause: both explicit `Menu`s contain a labeled Picker using adaptive presentation, which produced another interactive submenu. Both Pickers in `PhotoTaggerApp/AppearanceControls.swift` now set `.pickerStyle(.inline)`. This should place System / Light / Dark directly in each current menu and retain native checkmarks, the shared store, persistence, and accessibility labels. No other source files or accepted toolbar/status components were changed.

### Verification and Human Receipt

- Compile-only Xcode build: PASS, 0 errors.
- Confirmed active `Photo Tagger` scheme and `PhotoTaggerTests` target. Six relevant `AppearancePreferenceTests`: 6 passed, 0 failed, 0 skipped/not run. Automated UI tests remain suspended.
- Status: `BLOCKED_HUMAN` pending human Xcode-hosted verification.
- Capture six menu states: Toolbar Appearance and View > Appearance, each with System, Light, and Dark selected. Include sufficient surrounding context to prove no intermediate submenu. Verify exactly one native checkmark, stored-preference selection (System remains selected for either resolved scheme), bidirectional synchronization, Light → System while macOS is Dark, Dark → System while macOS is Light, forced-mode independence, and immediate live System following.
- V1/V2 remain independently accepted; D4/R1 are the only confirmed outstanding visual corrections. D6 remains Phase 02, D7 remains Phase 03 with unresolved attribution; Phase 03 checks Open in Tag Queue width pressure when preview results are active.
- No graphical acceptance claimed. No direct launch, UI tests, production Photos write, resets, permission/signing changes, commit, push, install, or Phase 02 advancement.

---

## Relay State
- Run ID: 20261228-PHASE01-D4-R1
- Round: 1 / 1
- Owner: codex
- Status: BLOCKED_HUMAN
- Base Commit: 751c2f7
- Scope: confirmed D4 and R1 extra appearance submenu levels only; update Phase 01 records

## Task
Correct only the confirmed D4 and R1 menu hierarchy regressions. Preserve accepted V1/V2, the Option B standard NSWindow architecture, shared appearance store, live transitions, and approved D6/D7 deferrals. Build and relevant PhotoTaggerTests have passed. Stop for human Xcode-hosted menu verification. Do not directly launch the app, write production Photos metadata, run automated UI tests, commit, push, install, or begin Phase 02.

## QA Notes
- D1–D5 are implemented. The new D1 evidence exposed an appearance propagation split: the custom palette was resolved from AppKit while native SwiftUI controls and default foreground styles continued using the inherited SwiftUI colorScheme. `FrameWorkTheme` now injects the exact resolved scheme into the entire themed subtree alongside the palette.
- Historical D1 follow-up note: its GUI acceptance was later supplied by Andy as 8/8 PASS. The initially reported Light-to-System failure was an accidental selection explicitly corrected by Andy; see the final acceptance receipt below.
- D6 source attribution: Tag toolbar layout is unchanged from `751c2f7`; only a search-field accessibility identifier was added. Formally defer the workspace repair to Phase 02.
- D7 source attribution: three-pane layout and width constraints are unchanged, but Phase 01 added a second adjacent preview action that may increase intrinsic width. Whether it worsened clipping is unresolved. Defer workspace repair to Phase 03.
- Andy's final human acceptance results are recorded in `QA/PHASE_01_FINAL_ACCEPTANCE.md`. Current-build screenshot evidence and Grok visual audit remain outstanding. The 55 images under `QA/Phase01/Screenshots/` are historical, not current corrected-build evidence.

## Human Receipt

- Latest corrective receipt: `BLOCKED_HUMAN` pending Xcode-hosted graphical verification and Grok's focused screenshot recheck. The final independent audit supersedes prior D4 checkmark acceptance (V1 failed for all tested menu selections) and identified V2 healthy-status wrapping/toolbar jitter at 600 pt in Intelligence and Dashboard.
- Confirmed causes: the menus used ordinary Button rows with hand-drawn checkmark labels instead of native selection state; the shared status label could wrap while its capsule used medium horizontal padding. Both corrections are implemented in `PhotoTaggerApp/AppearanceControls.swift` with the existing store and no window lifecycle changes.
- Build: final compile-only Xcode build passed, 0 errors. Unit test target was verified before execution; 119 explicit `PhotoTaggerTests` identifiers produced 126 passing cases, 0 failures, 0 skips, 0 not run. No UI tests were selected.
- P3: verified all 30 screenshot PNG dimensions with `sips`; clarified region and parent-window sizes in the manifest.
- Required human checks: each menu's exact one-checkmark state for System/Light/Dark and synchronization; both forced-to-System transitions from each menu; live macOS following; all six workspaces at 600 pt in Light/Dark; single-line live status, stable toolbar height, tooltip, full selected label, no overlap/clipping/overflow; larger count and alternate library states where available.
- Grok recheck: six menu-state captures, twelve 600 pt workspace captures, status tooltip capture, and exact dimensions. Check native checkmarks, synchronization, line count, toolbar height, legibility, green indicator, tooltip, and shell fit. Keep D6 deferred to Phase 02 and D7 deferred to Phase 03 with unresolved attribution; Phase 03 must assess Open in Tag Queue intrinsic width during active preview results.
- No direct launch, production Photos metadata write, preference/personalization reset, signing/permission change, automated UI test, commit, push, installation, or Phase 02 work.

- Latest D8 receipt (Codex, 2026-12-28): no material Photos integration dependency on nonactivation was found. Implemented a standard `NSWindow`, retained Photos integrations, frame autosave/sizing, Keep on Top, shared D1 appearance handling, and workspace state ownership. Human acceptance: D8 6/6 PASS, Photos read-only integration 7/7 PASS, D4 menu structure/checkmarks/synchronization/System PASS, D5 status/tooltip PASS, D1 8/8 PASS (earlier Light-to-System failure was an accidental selection explicitly corrected by Andy), D2 9/9 PASS, persistence 7/7 PASS. Manual VoiceOver was explicitly waived, not passed. Compile-only build passed with 0 errors; explicit `PhotoTaggerTests` passed 186/186. Unrestricted UI-test entry was canceled and is not a pass.
- Verdict: `BLOCKED_HUMAN` pending current corrected-build screenshots and consolidated visual audit. Do not count historical screenshots as current.
- Root cause: `AppAppearanceStore.init` dereferenced implicitly unwrapped `NSApp` while SwiftUI was still constructing `PhotoTaggerApp`; at that point `NSApp` was nil. This was an initialization-order failure, not a system appearance mapping failure.
- Correction: store initialization uses a safe `.light` fallback when no appearance was supplied. `AppDelegate.applicationDidFinishLaunching` resolves the actual appearance from the hosting view; `FirstMouseHostingView.viewDidChangeEffectiveAppearance()` continues publishing later changes through the same shared store.
- Verification: Xcode build passed (0 errors). Focused `AppearancePreferenceTests` passed 6/6, including unavailable-appearance fallback and subsequent Dark appearance resolution. UI tests were not run; no app was launched.
- Remaining action: perform a normal Xcode Command-R launch and confirm no startup crash, then verify System follows macOS and forced Light/Dark remain independent. Continue the prior regression checklist as scheduled.
- Details: `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`; changelog: `MD/CHANGELOG.md`.
- No app launch, UI tests, preference reset, Photos data changes, commit, push, install, signing/permission/bundle-identifier changes, or Phase 02 work was performed.

## D8 — Application activation/native menu

- Human-confirmed finding: after switching to System Settings, clicking the Photo Tagger panel does not restore its native menu; restart restores it.
- Phase 00 already used `.nonactivatingPanel` and `orderFrontRegardless()`. Phase 01 added no activation-policy override, activation call, menu replacement, or menu lifecycle code. The appearance observer only forwards effective-appearance updates.
- Cause remains unresolved. The nonactivating panel is a hypothesis, not a confirmed cause. No behavior change was made because activating the panel could alter its established interaction with Photos.
- Historical D4/D5 findings in this D8 diagnostic section were later accepted PASS by Andy. D7 clipping attribution remains unresolved; see the final acceptance receipt below.
- Added `ApplicationLifecycle` diagnostics for app activation/deactivation, active state, policy, panel key/main state, and native menu presence/titles.
- Verification: supported Xcode build passed (0 errors); `AppearancePreferenceTests` passed 6/6. UI tests were not run and the app was not launched.
- **Historical Human Receipt:** superseded by Andy's final D8 6/6 PASS, recorded in `QA/PHASE_01_FINAL_ACCEPTANCE.md`. Keep the D8 diagnosis and prior observations as historical context.

## D8 diagnostic analysis (2026-12-28)

- Human graphical verification: initial launch passed; return from System Settings, Safari, Dock, Command-Tab, and Apple Photos failed to restore the app's visible menu. Registered top-level menu titles persisted. Activation policy remained regular. The panel became key without an app-activation notification in the supplied excerpt and never reported main. Phase 00 already used `.nonactivatingPanel` and `orderFrontRegardless()`.
- Interpretation: key status is keyboard-event routing to a window; main status is the app's principal-window role; application active status controls foreground ownership. A regular activation policy makes the app eligible for Dock/menu-bar presence but does not itself activate it. A nonactivating panel can become key while leaving another app active. `NSApp.mainMenu` being non-nil and retaining titles proves registration in this process, not that Photo Tagger currently owns the visible system menu bar. The supplied data does not establish why the visible menu fails to switch.
- Photos integration inspection: selection reads and tagging use AppleScript against Photos by media-item IDs; library reads are read-only SQLite. No operation requires a nonactivating panel. Nonactivation is a convenience for the established select-in-Photos/click-tag/repeat workflow, since it lets Photos remain frontmost while the panel accepts first mouse. Normal activation should retain Photos selection and scripting access, but changes foreground/focus behavior and must be verified with the live workflow.
- Architecture options: A is feasible as a narrow experiment using supported AppKit activation/key-window APIs, but activation from the click path needs careful timing and may leave the panel ineligible to become main; it addresses the likely activation/menu-owner mismatch while retaining panel UI and Photos selection/tagging APIs. Risk is continued split semantics around key/main and loss of non-stealing behavior. B is feasible as a normal activating Studio window and most directly aligns with Studio menus, Dock, Command-Tab and keyboard focus; Photos scripting/selection/tagging code can remain, though Photo Tagger becomes frontmost on interaction. Risk is regression to the rapid tagging workflow and any assumptions that Photos stays foreground. C is feasible as a later two-window design: normal Studio window for reliable app identity and an optional nonactivating companion for the Photos workflow. It preserves both workflows but has the largest state, menu, lifecycle, and UX surface; it is not the smallest correction.
- Recommendation: do not treat the current evidence as proof that a menu call alone is the fix. The smallest reliable correction consistent with long-term FrameWork Studio is B: use the normal activating Studio window and retain the existing Photos scripting and read-only library paths. A should be a bounded prototype only if preserving the current panel interaction is a hard requirement; C belongs in a future phase if users require both focus models. The investigation does not authorize implementation.
- Diagnostic formatting: the supplied lines are consistent with the new `ApplicationLifecycle` logger in `PhotoTaggerApp.swift`. Its public interpolation emits timestamp, event, active/policy/key/main/menu-presence fields, and menu titles. `policy=0` is an unhelpful numeric rendering from `String(describing: NSApp.activationPolicy())`, not an unexpanded Swift interpolation. The quoted excerpt shows the other fields expanded and `menuAvailable=true`; it does not include `menuTitles`, so the actual menu-title payload cannot be checked from this excerpt. No evidence here ties malformed/unexpanded output to the logger; preserve the raw log line if such output is observed to distinguish Console formatting/export artifacts from the emitted message.
- Verification restrictions honored: source and Apple documentation inspected only. No executable launch, UI automation, Photos write, preference reset, signing change, installation, commit, push, or Phase 02 advancement. D1 appearance corrections remain untouched.

## Human Receipt

- Verdict: `BLOCKED_HUMAN` pending a human decision on the window-architecture direction and a follow-up graphical verification plan. This investigation is recommendation-only; no window changes were made.
- Evidence received: launch passed; all five return/activation paths failed; native menu registration persisted; regular activation policy persisted; panel became key but not main in supplied diagnostics.
- Recommendation for review: B (normal activating Studio window with existing Photos scripting) is the smallest reliable correction aligned with FrameWork Studio. A remains an experiment if non-stealing interaction is mandatory; C is a future dual-workflow architecture.
- D1 appearance corrections are preserved. No app launch, UI automation, production Photos write, preference reset, signing change, installation, commit, push, or Phase 02 work was performed.

## D1 graphical follow-up (2026-12-28)

- Confirmed cause: `FrameWorkTheme` independently selected the custom palette from `NSApp.effectiveAppearance` while SwiftUI descendants retained their own inherited `colorScheme`. During Light → System with macOS Dark, the palette and workspace background could update to dark while default SwiftUI text and native SwiftUI fields still rendered as light.
- Correction: the theme now injects its single resolved `ColorScheme` into the complete workspace subtree, together with the matching `FrameWorkPalette`. This applies through the shared root for Tag, Filters, Intelligence, Review, Dashboard, and Settings. No per-field foreground colors or local workspace appearance overrides were added.
- Verification: Xcode build passed (0 errors); focused `AppearancePreferenceTests` passed (5/5); live diagnostics reported no issues in `FrameWorkDesignSystem.swift`. No app launch or UI tests.
- Human review: required for Light → System while macOS is Dark and Dark → System while macOS is Light, then inspect all six workspaces for native controls, section headings, toolbar labels, keyword tiles and counts. Status remains `BLOCKED_HUMAN` until that visual check is complete.

## D1 live-following delay follow-up (2026-12-28)

- Additional evidence: in System mode, both macOS appearance directions eventually reached the correct Photo Tagger theme after about 30 seconds.
- Investigation: the shared theme read `NSApp.effectiveAppearance` only while SwiftUI recomputed, with no observable appearance invalidation. `TaggerModel.pollLoop()` refreshes library counts every 30 ticks (about 30 seconds), matching the observed delay and providing an unrelated later recompute. This is consistent with the timing evidence; it is not used as the fix.
- Correction: `FirstMouseHostingView.viewDidChangeEffectiveAppearance()` now forwards AppKit's effective appearance to the shared `AppAppearanceStore`. The store publishes only when the resolved system scheme changes, causing `FrameWorkTheme` to update the unified palette and SwiftUI color scheme immediately. There is no appearance polling or delay. Forced Light and Dark continue to resolve from the preference and ignore system changes.
- Diagnostics: timestamped unified logs now record store initialization, preference selection, AppKit effective-appearance callbacks, resolved system schemes, and published state changes.
- Verification: Xcode build passed (0 errors); live diagnostics found no issues in `AppearancePreference.swift`, `FrameWorkDesignSystem.swift`, or `PhotoTaggerApp.swift`. No app launch or UI tests were run under the existing host GUI restriction.
- Human receipt: `BLOCKED_HUMAN` pending runtime measurement of both system transition directions (target under one second) and visual confirmation of no mixed appearance across all six workspaces. The shared root theme and AppKit callback serve all six workspaces; runtime confirmation remains outstanding.

## D1 startup lifecycle correction (2026-12-28)

- Confirmed runtime crash: `AppAppearanceStore.init` accessed `NSApp.effectiveAppearance` before SwiftUI had completed AppKit application initialization. `NSApp` is implicitly unwrapped, so the early access trapped.
- The store now starts with `.light` when no appearance is available, without accessing `NSApp`. Once `applicationDidFinishLaunching` has attached the hosting view, it resolves the actual appearance. The existing event-driven `viewDidChangeEffectiveAppearance()` callback remains in place for live updates.
- Added focused tests for unavailable-appearance fallback and subsequent Dark Aqua resolution. Forced modes and persistence continue to use the same shared store/preference path.
- Verification: Xcode build passed (0 errors); focused appearance tests passed 6/6. No application launch or UI tests.
- Human receipt: `BLOCKED_HUMAN` until a normal Xcode Command-R startup succeeds. See `QA/PHASE_01_CORRECTIVE_IMPLEMENTATION.md`.

## Final acceptance reconciliation (2026-12-28)

See `QA/PHASE_01_FINAL_ACCEPTANCE.md` for the single current verdict. Andy accepted D8 6/6, read-only Photos 7/7, D4/D5 PASS, D1 8/8, D2 9/9, and persistence 7/7. The initially reported Light-to-System failure was an accidental selection and has been explicitly corrected; prior failure reports are historical. VoiceOver is explicitly waived, not passed. The compile-only build had 0 errors and explicit `PhotoTaggerTests` had 186/186 pass. The interrupted unrestricted test run is not a pass. D6 is deferred to Phase 02 based on unchanged Tag layout; D7 is deferred to Phase 03 with possible Phase 01 intrinsic-width contribution unresolved. Current corrected-build screenshots are missing; the existing 55 captures are historical. Relay remains `BLOCKED_HUMAN` pending the screenshot-backed visual audit. No commit, push, install, or Phase 02 work.
