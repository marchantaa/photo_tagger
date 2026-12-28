# Phase 01 — FrameWork Studio Design System and Application Shell QA

Date: 2026-12-27

## Result

**Implementation and compile verification pass. Four focused Phase 01 unit tests pass. Independent visual QA remains outstanding.** Andy completed five independent cold launches from Xcode with Command-R: 5 passed, 0 failed, 0 crashes. This closes the startup incident as a direct-launch environment limitation. LaunchServices ASN acquisition failure was observed in the two Codex direct-executable crashes; its underlying cause is unconfirmed. The relay remains `BLOCKED_HUMAN` only for the outstanding visual and manual acceptance gate. Phase 02 has not started.

Startup incident update: Andy's five successful Command-R cold launches establish normal Xcode startup as passing. The two Codex direct-executable aborts (one also reproduced with isolated Phase 00) are closed as a direct-launch environment limitation. The system's underlying reason for failing to provide an application ASN remains unconfirmed. Permanent restrictions remain: no direct executable invocation or temporary app copy launch; UI automation remains suspended until a supported UI-test launch path is verified. Evidence is in [`PHASE_01_STARTUP_CRASH.md`](PHASE_01_STARTUP_CRASH.md).

## Files created or modified

Created:

- `PhotoTaggerApp/AppearancePreference.swift`
- `PhotoTaggerApp/AppearanceControls.swift`
- `PhotoTaggerApp/FrameWorkDesignSystem.swift`
- `PhotoTaggerTests/AppearancePreferenceTests.swift`
- `QA/Phase01/Screenshots/` (empty; see capture blocker)

Modified:

- `PhotoTaggerApp/PhotoTaggerApp.swift`
- `PhotoTaggerApp/ContentViews.swift`
- `PhotoTaggerApp/AppNavigation.swift`
- `PhotoTaggerApp/KeywordPanelView.swift` (search accessibility identifier only)
- `Photo TaggerUITests/Photo_TaggerUITests.swift`
- `MD/CURRENT_STATUS.md`
- `MD/CHANGELOG.md`
- `MD/IMPLEMENTATION_ROADMAP.md`
- `MD/ACCEPTANCE_CRITERIA.md`
- `MD/AI_HANDOFF.md`

Pre-existing untracked `.agents/` and `scripts/project-status/` directories and all Phase 00 documentation were preserved.

## Architecture and design decisions

- `PhotoTaggerApp` owns one `AppAppearanceStore` for the app lifetime and injects it into `ContentView` and the scene's native commands. The toolbar selector and View menu both write to that instance and the same `appearancePreference` UserDefaults key.
- The preference is `System`, `Light`, or `Dark`. System sets no SwiftUI color-scheme override and resolves palette tokens from the current environment. Light and Dark use `.preferredColorScheme` for the app presentation; they do not alter global macOS settings.
- UI-test launches use `PhotoTagger.UITests.Appearance`, a separate defaults suite cleared only in test mode. Existing production preferences are not reset by tests.
- The root content/state owner remains in place. Appearance changes do not add an identity reset or replace the current workspace subtree.
- The top shell retains all six existing destinations and shortcuts. It displays live keyword count from `TaggerModel.library` when available and a Review badge from `ReviewBatchStore.readyToApplyCount`. Prototype sample totals are not used.
- The AppKit panel/window model is preserved. Existing workspace content is not broadly restyled in this phase.

## Design system inventory

`PhotoTaggerApp/FrameWorkDesignSystem.swift` centralizes the approved light/dark palette values from the Decision Guide: window, toolbar/sidebar, surface/inset/control, primary/secondary/tertiary text, accent, selected, success, warning, destructive, border/separator, focus, hover, pressed, and disabled roles. It also defines a type ramp, spacing rhythm, corner radii, primary/secondary/destructive button style, selected navigation style, status indicator, count badge, section header, card, and search field.

`PhotoTaggerApp/AppearanceControls.swift` contains the global appearance menu and live library status summary. `AppNavigation.swift` uses the palette navigation style and supported live Review count.

The shared card/button/search styles are available for later workspace phases; workspace controls were not broadly replaced here.

## Tests and build

- Latest Xcode `BuildProject({ buildForTesting: false })`: **success**, no errors (0.308 seconds). Log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/FE8C5E5F-5680-465B-8AB9-6C26E44B4097/BuildProject/BuildProject-Log-20261227-234304.txt`.
- Fresh isolated `RunSomeTests` for the four `AppearancePreferenceTests`: **4 passed, 0 failed, 0 skipped**. Result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/FE8C5E5F-5680-465B-8AB9-6C26E44B4097/RunSomeTests/Test-Photo Tagger-2026.12.27_23-43-09--0700.xcresult`. No UI tests were run.
- Historical Xcode `RunAllTests`: **196 passed, 0 failed, 0 skipped, 0 not run**. This result predates the current restrictions and remains historical evidence only; it is not a fresh result.
- Xcode `RunAllTests({})`: **196 passed, 0 failed, 0 skipped, 0 expected failures, 0 not run**. Result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/18EEABE4-390E-4D4A-B2AC-3472D2FC5393/RunAllTests/Test-Photo Tagger-2026.12.27_23-18-37--0700.xcresult`.
- The historical 196/196 full plan included UI tests. It has not been rerun after the restriction, because automated UI testing remains suspended pending verification of a supported UI-test launch mechanism. This is automated test evidence only, not human visual acceptance.
- Baseline was 189 passing tests; four preference unit tests and three UI tests were added.
- Focused checks verified System default/resolution, persistence across store recreation, both controls sharing one store, test launch override parsing, appearance changes preserving Tag search/active workspace, menu-toolbar synchronization, and availability of all six workspaces.
- Test fixtures use the existing fake Photos scripting seam. No production Photos metadata was intentionally modified and no production personalization was reset.

An initial run included a screenshot test that held the complete suite for over six minutes. It was stopped. The screenshot test was replaced with deterministic navigation coverage; the full suite then completed. Capture calls remain opt-in in the existing UI test helper.

## Visual reference comparison

Code-level shell topology follows the reference: top-row workspace navigation, live library information where available, a persistent appearance selector, compact navigation at narrow widths, an active workspace treatment, and semantic palette roles matching the guide. The prototype’s individual workspace panes remain intentionally out of scope.

Actual pixels could not be captured in this environment, so color contrast, toolbar spacing, panel cropping, visual alignment, hover/focus appearance, and native menu presentation have not been visually compared to the prototype. No visual pass is claimed.

## Screenshot evidence and window sizes

Required captures are not present. Intended destination: `QA/Phase01/Screenshots/`.

- Six workspaces × Light and Dark: not captured.
- Toolbar appearance selector expanded: not captured.
- Native View > Appearance menu expanded: not captured.
- Compact and large desktop: not captured.

The shell keeps a 600-point minimum window width and activates compact navigation below 860 points. The requested 1000, 1200, 1440, and 1920-point widths were not visually exercised.

Capture attempts:

- Xcode Device Interaction rejected `My Mac`; it reports support only for iOS, watchOS, and tvOS simulators.
- `screencapture -x` returned `could not create image from display`.
- Direct execution of the Xcode debug app exited with status 134.

The direct executable crash was reproduced on an isolated Phase 00 build and is documented as an automated launch-environment issue. It is not evidence of a Phase 01 source regression. No manual Xcode Run has yet been reported.

## Known limitations and remaining manual checks

1. **Done:** Andy opened the project in Xcode, selected `Photo Tagger` / `My Mac`, and completed five independent Command-R cold launches: 5 passed, 0 failed, 0 crashes.
2. Capture all six workspaces in Light and Dark, the expanded toolbar appearance selector, the expanded native View > Appearance menu, and compact/large window states from the actual debug build. Save captures under `QA/Phase01/Screenshots/` and compare to the approved prototype and Decision Guide.
3. Check widths near 1000, 1200, 1440, and 1920 points where available; include the 600-point minimum and 860-point compact-navigation transition.
4. Check tab/keyboard focus, icon-only accessibility names, VoiceOver announcement of selected appearance, increased contrast, and native window controls.
5. Confirm System appearance follows macOS changes during an active session and preference selections persist after relaunch.
6. Keep automated UI tests suspended until a supported UI-test launch mechanism is verified. Then report that gate separately; do not infer it from the successful manual launches.

## Recovery checkpoint

A verified 112 MB full-tree pre-Phase-01 checkpoint, including Phase 00 documentation and pre-existing user paths, is at `/Volumes/X9 Pro/Phototagger-Phase01-Checkpoints/Phototagger-pre-Phase-01-2026-12-27`.
