## D4 / R1 final menu hierarchy correction (2026-12-28)

### Evidence and root cause

The latest corrective QA report and Grok's focused visual recheck establish that the native View menu had `View > Appearance > Appearance > System / Light / Dark`, and the toolbar selector had `Appearance > Appearance > System / Light / Dark`. Grok confirmed both additional interactive submenu levels in all six corrective menu screenshots. Source inspection shows both controls use an explicit outer `Menu` containing a labeled `Picker` with adaptive presentation. In this nested menu context, that Picker was rendered as a submenu.

### Correction

Only `PhotoTaggerApp/AppearanceControls.swift` changed. Both existing native Pickers now specify `.pickerStyle(.inline)`, which tells SwiftUI to display their options in the current menu. Existing selection bindings still read `store.preference` and call `store.select(_:)`; the checkmark continues to reflect the saved preference, including System while macOS resolves light or dark. Existing accessibility labels/identifiers and store/persistence behavior remain in place. V1/V2 accepted UI and `FrameWorkDesignSystem.swift` were not changed.

Apple SwiftUI documentation describes inline Picker presentation as options displayed inline in the current container; menu Picker presentation creates a submenu when nested in a larger menu. This supports the mechanism, but it does not replace visual confirmation of macOS rendering.

### Verification and Human Receipt

- Compile-only Xcode build: PASS, 0 errors. Log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/673D01CC-4A40-470B-B5C3-27A87D3F5BD2/BuildProject/BuildProject-Log-20261228-034021.txt`.
- Confirmed active scheme `Photo Tagger` and target list before execution. Ran six relevant `AppearancePreferenceTests` identifiers, each explicitly targeted to `PhotoTaggerTests`: 6 passed, 0 failed, 0 skipped, 0 not run. Summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/673D01CC-4A40-470B-B5C3-27A87D3F5BD2/RunSomeTests/5F578157-F57C-492B-A3B4-E7660E40F95A.txt`. UI tests were not selected and remain suspended.
- Human Xcode-hosted verification required: six screenshots, both menus for each of System/Light/Dark, enough context to show no intermediate submenu; check exactly one native checkmark, two-way synchronization, System under both macOS schemes, Light → System while macOS is Dark, Dark → System while macOS is Light, forced Light/Dark independence, immediate live System following.
- Status: `BLOCKED_HUMAN`. V1 and V2 remain independently accepted. D4 and R1 are the only confirmed outstanding visual corrections. No graphical acceptance is claimed.

---

# Phase 01 corrective implementation handoff

Date: 2026-12-28 · Owner: Codex · Status: BLOCKED_HUMAN

## Phase 01 final targeted visual corrections (2026-12-28)

### Confirmed causes and implementation

- **V1 — appearance checkmarks:** both the toolbar menu and native View > Appearance submenu created ordinary `Button` rows and conditionally drew a checkmark symbol in the selected row's label. This custom label did not provide native menu selection state, so the system did not reliably render the selected item indicator. Replaced each set with an inline `Picker` whose selection binding reads `AppAppearanceStore.preference` and routes writes through the existing `store.select(_:)`. Each menu therefore exposes one exclusive selection over System, Light, and Dark, keeps its existing one-level menu structure and native styling, and uses the same persisted store. No store or window lifecycle changes.
- **V2 — status wrapping:** `FrameWorkStatusIndicator` allowed its `Label` text to wrap, while `LibraryStatusSummary` used medium horizontal capsule padding. At 600 pt, the longer selected workspace labels reduced the available width enough to increase toolbar height. The shared status label now enforces one line with a modest 0.85 minimum text scale, and the capsule uses small horizontal padding. It retains live formatted counts, all library states, green healthy indicator, tooltip, and accessibility label. The minimum window width and workspace layout are unchanged.
- **P3 — screenshot dimensions:** verified all 30 PNG pixel dimensions with `sips -g pixelWidth -g pixelHeight`. Filename/table dimensions agree. Clarified that menu/tooltip files are region captures and recorded the separate 809×1050 parent window dimension.

### Verification

- Compile-only Xcode `BuildProject(buildForTesting: false)`: passed, 0 errors. Final log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/830D43A5-D3F3-45A8-B372-BB51E5D92B5C/BuildProject/BuildProject-Log-20261228-023741.txt`.
- Verified the active `Photo Tagger` scheme and project targets before execution. Final `RunSomeTests` received 119 explicit identifiers, all with `targetName: PhotoTaggerTests`; 126 test cases passed, 0 failed, 0 skipped, 0 not run. No UI-test target was selected. Summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/830D43A5-D3F3-45A8-B372-BB51E5D92B5C/RunSomeTests/D05EF9BA-E57B-4380-84E4-3EA4CEA64667.txt`.
- Graphical behavior has not been verified after this correction. Human Xcode-hosted checks remain required as listed in `MD/AI_HANDOFF.md` and `MD/CURRENT_STATUS.md`.

### Human Receipt

- Status: `BLOCKED_HUMAN` pending Xcode-hosted visual verification of V1 and V2.
- No direct executable launch, automated UI test, Photos metadata write, personalization reset, signing or permission change, commit, push, installation, or Phase 02 work was performed.

## D8 — Authorized normal activating window correction (2026-12-28)

- **Dependency check:** `TaggerModel` polls `PhotosAutomation` for selected item IDs and keywords; metadata operations address items by ID through AppleScript. `PhotosLibraryReader` opens the library database read-only. None requires a nonactivating panel. Nonactivation was a convenience for keeping Photos foreground during the select-and-tag cycle, not a technical dependency.
- **Correction:** `AppDelegate` now creates one titled, resizable, closable, miniaturizable `NSWindow` without `.nonactivatingPanel`. The normal window is brought key/front on launch and on Dock reopen. Removed the panel-only `isFloatingPanel`, `becomesKeyOnlyIfNeeded`, and first-mouse handling. Kept the existing Photos automation/reader, SwiftUI `ContentView` root, shared appearance store and event-driven system appearance updates, six-workspace state ownership, `PhotoTaggerPanel` frame autosave name, initial/minimum sizing, and user Keep on Top preference.
- **Diagnostics:** confirmed malformed appearance logs used doubled backslashes around Swift interpolation. Corrected the escapes so time and values are emitted rather than literal `\\(...)` text. Application lifecycle diagnostics continue to record active/key/main/menu state.
- **Potential future enhancement:** a separate optional nonactivating companion panel may be considered later if users need the Photos-frontmost interaction alongside the standard Studio window. It is not part of this correction.
- **Verification:** latest Xcode compile-only build passed with 0 errors (`/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/DF369DF4-CA99-4945-8781-D84C1D13487D/BuildProject/BuildProject-Log-20261228-014638.txt`). An initial unrestricted `RunAllTests` operated on the shared scheme, which includes both `PhotoTaggerTests` and `Photo TaggerUITests`; Xcode entered the UI-test target and the run was canceled after a user interaction. That interrupted run has no completed pass/fail result. The complete test list showed 119 cases in `PhotoTaggerTests` and 12 in `Photo TaggerUITests`. Follow-up `RunSomeTests` explicitly selected 19 suite identifiers, each with `targetName: PhotoTaggerTests`; result: 186 executed cases passed, 0 failed, 0 skipped (`/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/DF369DF4-CA99-4945-8781-D84C1D13487D/RunSomeTests/Test-Photo Tagger-2026.12.28_01-45-10--0700.xcresult`). No further UI test target was selected. No app executable was directly launched and no production Photos metadata was written.
- **Human graphical acceptance:** see the D8 checklist in `MD/ACCEPTANCE_CRITERIA.md`. Run through Xcode-hosted launch only. Check Finder/Safari/System Settings/Photos and Dock/Command-Tab return, visible native menus, key/main/active diagnostics, selection monitoring without writes, both System appearance transitions, all six workspaces, persistence data, and window frame restoration. Keep all automated UI tests suspended.
- **Receipt:** `BLOCKED_HUMAN` pending graphical acceptance. No commit, push, install, or Phase 02 work.

## D8 — Application activation/native menu investigation (2026-12-28)

- **Confirmed observation:** after normal Xcode Command-R startup, switching away and clicking the Photo Tagger panel does not restore its native menu; restarting restores it. This is a distinct native-menu availability finding.
- **Related open observations:** D4's current-selection checkmark failed and native System selection failed with mechanism unresolved; D5's healthy-status hover tooltip remains absent in the human report. D7 clipping attribution remains unresolved. D8 was prioritized; these findings were not changed in this pass.
- **Confirmed source facts:** Phase 00 baseline commit `751c2f7` already creates the main window as an `NSPanel` with `.nonactivatingPanel` and presents it with `orderFrontRegardless()`. Phase 01 did not add activation-policy changes, explicit activate/deactivate calls, menu replacement, or menu lifecycle code. Its appearance bridge only forwards effective-appearance changes to the shared observable store.
- **Cause status:** unresolved. The nonactivating panel is a plausible activation factor, but the code history alone does not establish whether the app becomes active when clicked or whether SwiftUI's native menu remains registered. No fix is justified yet because changing activation behavior could interfere with the panel's existing non-stealing interaction model.
- **Diagnostics added:** `ApplicationLifecycle` unified logs capture app activation/deactivation and panel key/resign-key callbacks, `NSApp.isActive`, activation policy, panel key/main status, and `NSApp.mainMenu` presence plus top-level titles. These diagnostics do not change activation or menu state.
- **Verification:** final Xcode `BuildProject(buildForTesting: false)` passed with 0 errors. `AppearancePreferenceTests` passed 6/6. UI tests were not run and the app was not launched. Build log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/96B22F0A-C8BD-4836-B17C-11E01FD27C2B/BuildProject/BuildProject-Log-20261228-012411.txt`. Test result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/96B22F0A-C8BD-4836-B17C-11E01FD27C2B/RunSomeTests/Test-Photo Tagger-2026.12.28_01-24-14--0700.xcresult`.
- **Appearance bridge:** no activation APIs or observers are used by the bridge; no evidence currently connects it to D8.
- **Human verification:** use Xcode Command-R, switch to System Settings, click the Photo Tagger panel, and inspect both the visible native menu and the `ApplicationLifecycle` logs. Repeat the switch. Determine whether the app activates, whether its panel becomes key/main, and whether `NSApp.mainMenu` remains present. Verify View > Appearance remains available and appearance/workspace state remains unchanged.
- **Disposition:** unresolved pending graphical verification; no activation workaround applied.

## Human Receipt

- Status: `BLOCKED_HUMAN` pending Xcode Command-R reproduction and review of D8 diagnostics and native menus.
- Required check: after returning from System Settings, confirm app active state, panel key/main state, and `NSApp.mainMenu` presence/titles; repeat at least twice. Confirm View > Appearance remains available, existing appearance behavior remains unchanged, and the selected workspace and its state remain intact.
- D4, D5, and D7 remain open as described above. UI tests remain suspended.
- No app was launched, and no preferences, Photos production data, signing, permissions, commit, push, install, or Phase 02 work was changed.

## Scope completed

- **D1:** System palette resolution now maps `NSApp.effectiveAppearance` through `AppAppearancePreference.systemColorScheme(for:fallback:)` at render time. SwiftUI environment remains the fallback and continues to invalidate the view for system changes. Added unit coverage for Aqua and Dark Aqua mapping.
- **D2:** The selected compact navigation label uses its intrinsic width so it remains readable at the minimum panel width.
- **D3:** Navigation buttons expose an explicit accessible element, workspace name, combined selected/Review-ready value, and selected trait. The appearance selector exposes the explicit name “Appearance” and current value.
- **D4:** Toolbar and native View appearance choices are direct menu items with a checkmark on the current choice; redundant nested Appearance/Picker menus were removed.
- **D5:** The library status summary remains in the shared toolbar at compact widths and retains its live keyword count and unavailable/loading state.
- **D6:** Compared `KeywordPanelView.swift` with baseline `751c2f7`. Its only Phase 01 change is the search-field accessibility identifier; the reported fixed-width Tag toolbar controls are unchanged. No Phase 01-caused overflow is indicated by the diff.
- **D7:** Compared `FiltersModeView.swift` with baseline `751c2f7`. The three-pane layout and its minimum widths are unchanged, but Phase 01 added a second side-by-side preview action that could affect intrinsic content width. Static comparison cannot rule out a contribution to clipping, so this remains deferred to the Filters redesign phase.

No shared-shell redesign beyond D1–D5 was made. Existing palettes, accent colors, navigation organization, appearance placement, count behavior, and workspace interiors remain in scope as before. Existing screenshots and historical QA reports were left intact.

## Verification

- Xcode `BuildProject(buildForTesting: false)`: passed, 0 errors. Log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/B3E3ECE1-5028-488B-8B63-41B05FBDDD4C/BuildProject/BuildProject-Log-20261228-002150.txt`.
- Focused `AppearancePreferenceTests`: 5 passed, 0 failed, 0 skipped. Result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/B3E3ECE1-5028-488B-8B63-41B05FBDDD4C/RunSomeTests/Test-Photo Tagger-2026.12.28_00-21-54--0700.xcresult`.
- Xcode live diagnostics: no issues in `FrameWorkDesignSystem.swift`, `AppNavigation.swift`, `AppearanceControls.swift`, or `ContentViews.swift`.
- No app executable was launched. UI tests remain suspended pending a verified supported launch path.

## Independent regression QA still required

Confirm Light → System while macOS is Dark and Dark → System while macOS is Light, plus live System following; inspect the 600-point minimum and compact transition for navigation label and library status visibility; verify VoiceOver names, values, and selected announcements; and inspect the simplified toolbar and native menus. Keep visual/pixel comparisons and all workspace-specific resizing work with the independent QA and dedicated workspace phases. Existing evidence remains in `QA/Phase01/Screenshots/`.

## Human receipt

- Verdict: `BLOCKED_HUMAN` for independent regression QA. The implementation pass is complete; visual/accessibility validation requires a human-hosted GUI session.
- No commit, push, install, Phase 02 work, or direct application launch was performed.
- No production Photos metadata, personalization, or saved user data was intentionally modified.

## D1 graphical follow-up (2026-12-28)

The additional Light → System screenshot showed a mixed appearance: the custom workspace palette resolved to dark while text and native SwiftUI controls still used the inherited light environment. `FrameWorkTheme` previously derived these independently, so the AppKit-based palette correction did not propagate the resolved scheme to descendants.

`FrameWorkTheme` now injects the same resolved `ColorScheme` used to build `FrameWorkPalette` into its complete content subtree. Because `ContentView` places all six workspaces inside this shared theme, default foreground styles and native SwiftUI controls now receive that same scheme on appearance changes. No per-field hardcoded foreground colors or workspace-local appearance overrides were added.

Verification for this follow-up: Xcode build passed (0 errors); all five focused `AppearancePreferenceTests` passed; Xcode live diagnostics reported no issues in `FrameWorkDesignSystem.swift`. No app launch or UI tests were performed under the existing relay restriction. Graphical acceptance is still required in both System transition directions and all six workspaces; see the latest `handoff.md` Human Receipt.

## Follow-up pass (2026-12-28, after static regression review)

### Changes (`PhotoTaggerApp/AppearanceControls.swift` only)

- **View menu:** `AppAppearanceCommands` now places exactly one `Menu("Appearance")` after the toolbar group. It holds System / Light / Dark as direct items with a checkmark on the current choice. It still uses the same shared `AppAppearanceStore`. The toolbar selector is unchanged: one click shows the three choices directly, with no nested submenu.
- **Library status tooltips:** healthy is "Photos library connected: N keywords". Loading is "Reading the Photos library keyword list." The unavailable state keeps its existing tooltip with the read error. The status is the same view at every width, so the tooltips and accessibility labels apply in compact presentation too.

### Static risk review (source only; no GUI observation)

- **R1 (System follows macOS):** no concrete defect established. `FrameWorkTheme` reads `@Environment(\.colorScheme)`, so it re-renders when the system scheme changes while System is selected. `NSApp.effectiveAppearance` is app-level and is not changed by the window-level `preferredColorScheme`. Residual risk: the ordering of the AppKit and SwiftUI updates during a live flip. This needs a live macOS Light↔Dark flip.
- **R3 (compact width):** no concrete defect established. A rough estimate gives about 590–640 pt of content at compact width, depending on the selected label. The nav labels are `fixedSize`, and the status and selector are not. If space runs out, the likely result is that the status text truncates, not that views overlap. The actual result at 600 pt is unobserved and depends on font metrics and keyword-count digits. No refactor was made.
- **R4 (accessibility):** the duplicate selection information is real in source. The selected nav button has the `.isSelected` trait and also the value "Selected". Whether VoiceOver announces it twice is unverified, so it was left as is. `.accessibilityElement(children: .ignore)` on a `Button` or `Menu` normally keeps the press action, but this needs a real VoiceOver check.
- **D6/D7:** still deferred. D7 attribution is unresolved. Those workspaces were not touched.

### Verification

- Xcode `BuildProject(buildForTesting: false)`: passed, 0 errors. Log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/617C5DE3-29C4-4FE6-99B2-B3AB27D871B9/BuildProject/BuildProject-Log-20261228-003029.txt`.
- Focused `AppearancePreferenceTests`: 5 passed, 0 failed. Result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/617C5DE3-29C4-4FE6-99B2-B3AB27D871B9/RunSomeTests/Test-Photo Tagger-2026.12.28_00-30-39--0700.xcresult`. These tests don't cover the menu structure or tooltips.
- The app was not launched and UI tests were not run. The Xcode-launched copy in the earlier session predates this change, so the human must relaunch it from Xcode before GUI testing.

### Human receipt

- Status: `NEEDS_QA`. Ready for human graphical verification.
- Please check: View > Appearance > System/Light/Dark with checkmarks and toolbar sync; tooltips for healthy and unavailable status; the D1 transitions; 600–859 pt toolbar fit; VoiceOver (R4). Reuse the checklist in `QA/PHASE_01_CORRECTIVE_REGRESSION_QA_REPORT.md`.
- No commit, push, install, Phase 02 work, or production Photos change.

## Latest D1 receipt (2026-12-28)

- Status: `BLOCKED_HUMAN`. The additional screenshot revealed a mixed scheme during Light → System while macOS is Dark. `FrameWorkTheme` now sends one resolved scheme to the full themed SwiftUI subtree and uses it to build the custom palette.
- Build passed; five focused appearance unit tests passed; live diagnostics found no issues in `FrameWorkDesignSystem.swift`. No app launch or UI tests were performed under the active relay restriction.
- Human graphical acceptance is required for Light → System in macOS Dark and Dark → System in macOS Light, across Tag, Filters, Intelligence, Review, Dashboard, and Settings. Inspect native fields, default text, section headings, toolbar labels, keyword tiles, and counts.
- `handoff.md` contains the current relay state and Human Receipt.


## D1 startup lifecycle correction (2026-12-28)

### Confirmed root cause

`AppAppearanceStore.init` read `NSApp.effectiveAppearance` from `PhotoTaggerApp.init`. SwiftUI constructs the `App` value before the `NSApplication` singleton is available; because `NSApp` is implicitly unwrapped, this early dereference trapped. The failure matches the reported stack and source line. No additional debugger state was available in this session; the runtime report and source establish the initialization-order failure.

### Correction

- `AppAppearanceStore` no longer reads `NSApp`. When no AppKit appearance is supplied, it initializes `systemColorScheme` to `.light`.
- During `AppDelegate.applicationDidFinishLaunching`, after attaching the hosting view, the shared store resolves from `hostingView.effectiveAppearance`. This removes the temporary fallback once AppKit lifecycle state is available.
- `FirstMouseHostingView.viewDidChangeEffectiveAppearance()` remains the event-driven path for later system changes. All theme/palette consumers still observe the same `AppAppearanceStore`.
- Forced Light/Dark continue to resolve from the stored preference; System follows the published system scheme. Persistence and the shared toolbar/menu preference are unchanged.
- Review of other AppKit accesses found no matching pre-application singleton dereference: remaining `NSApp` calls are in application/window delegate callbacks or the UI-test-only surface path; the hosting view appearance is read after launch in the application delegate.

### Regression verification

- Added `initializesWithSafeFallbackWhenApplicationAppearanceIsUnavailable` and `resolvesFallbackWhenAppearanceBecomesAvailable`.
- Xcode `BuildProject(buildForTesting: false)`: passed, 0 errors. Log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/54789B44-FF09-4586-AD6E-7497FC91B7AA/BuildProject/BuildProject-Log-20261228-005920.txt`.
- Focused `AppearancePreferenceTests`: 6 passed, 0 failed. Result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/54789B44-FF09-4586-AD6E-7497FC91B7AA/RunSomeTests/Test-Photo Tagger-2026.12.28_00-59-10--0700.xcresult`.
- No app executable was launched and automated UI tests remain suspended.

### Human receipt

- Status: `BLOCKED_HUMAN` pending a human-performed Xcode Command-R startup check of this corrected build.
- Confirm the app opens without crashing, then check System follows macOS and forced Light/Dark remain independent. Automated build and focused unit coverage are complete.
- No preferences were reset, no Photos data was modified, and no signing, permission, or bundle identifier settings were changed. No commit, push, install, or Phase 02 work.


## Final acceptance reconciliation — 2026-12-28

Final Phase 01 disposition: **ACCEPTED — PASS WITH DEFERRALS**. Andy supplied final acceptance: menu 10/10, V1 8/8, V2 14/14. Claude's final appearance regression passed 7/7. Grok accepted all six final menu screenshots. ChatGPT accepted the Phase 01 milestone; no known shared-shell visual blockers remain.

The latest compile-only build had 0 errors and the latest targeted `AppearancePreferenceTests` passed 6/6. Preserve the previous corrective targeted 126/126 and earlier explicit unit-only 186-case zero-failure run separately; do not combine run counts. Automated UI tests remain suspended.

D6 Tag toolbar overflow remains deferred to Phase 02. D7 Filters clipping remains deferred to Phase 03 with source attribution unresolved; Phase 03 must assess whether Open in Tag Queue increases intrinsic width pressure when active preview results are present.

VoiceOver was explicitly waived. Other unperformed accessibility checks, Keep on Top re-verification, unavailable-library warning appearance, production Photos metadata writes and Undo, direct running-binary inspection, and every individual appearance regression frame remain unverified. Earlier application closure was intentional and user-initiated, not a crash.

No standalone Grok final report is available in the repository. The summary above is attributed to Andy's supplied handoff; no report has been fabricated. Screenshot captures and the evidence ZIP are preserved locally but excluded from Git because they include real Photos thumbnails and unrelated desktop/menu-bar context.

### Human Receipt

- Status: `READY_TO_COMMIT`.
- Andy authorized the local Phase 01 checkpoint. Phase 02 work has not started.
