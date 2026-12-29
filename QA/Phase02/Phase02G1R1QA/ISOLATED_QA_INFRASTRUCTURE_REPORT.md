# Phase 02G.1R1-QA — Isolated QA Infrastructure Report

Date: 2026-12-28
Disposition: **BLOCKED** — implementation and focused tests are complete; the complete unit suite and Release build cannot pass the current sandbox Swift macro service. Independent native QA has not been run or accepted.

## Scope and repository identity

- Authorized scope: Debug-only synthetic Tag fixtures, fail-closed isolation, observable attempted keyword writes, isolated QA preferences/transient state, and unit verification recovery. No 02G.2 work.
- Branch: `main`; initial HEAD: `b56336789caded50052bfc8aa3578505d4df8efd` (expected).
- Initial index: empty. The Xcode file-creation integration unexpectedly staged the two new source files; those entries were explicitly unstaged and the final index is empty. No other worktree files were reset or replaced.
- Initial worktree already contained extensive modified and untracked Phase 01/02 source, planning, design, and QA evidence. It remains preserved.
- Version/build remain `4` / `1`; bundle ID is `devplaceholder.HTFF6JVN.Photo-Tagger`.
- Corrected Debug app: `/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app`; executable mtime `2026-12-28 07:01:45 MST`; executable SHA-256 `27f2536a6a353b636ec58a3d633ac2948c280cbd9e0034abf134647c3d4943f9`.

## Architecture and isolation boundaries

The QA mode is an explicit `-nativeTagQA` launch argument, parsed only in `#if DEBUG`. It extends the existing `-uiTesting YES` fake-service path and renders the existing production `TagWorkspaceView` and `KeywordPanelView`.

When active, `TaggerModel` uses fixture-backed selected items and keyword/library snapshots. Its selection poll exits before Photos process/selection access; library refresh and preview use synthetic values; fixture thumbnails are generated as `NSImage` shapes in memory; `apply` updates only synthetic model state; album creation, library selection, and Review writes return before their Photos service boundaries. The injected album scripting implementation is the existing no-osascript fake. Failed recorder or suite initialization leaves QA mode active, shows an error in the separate QA utility window, exposes no keyword list, and rejects synthetic operations. It never falls through to live services.

The main app window title carries `ISOLATED NATIVE QA`. A separate floating utility window contains fixture and recorder controls, so it does not consume Tag workspace width or change responsive layout measurements. The QA main-window frame uses a different autosave name. The recorder lives in the temporary directory and has no access to preferences.

Normal launch keeps the live-service path. Existing `-uiTesting YES` mode keeps its empty Tag selection and fake album behavior. QA arguments, QA controls, and fixture code are absent from Release compilation under `#if DEBUG`.

## Exact Debug launch procedure

1. Build the `Photo Tagger` scheme with the `Photo Tagger` test plan selected, `Debug` configuration, and `My Mac` destination. Do not install or copy the app over another build.
2. In Xcode, open **Product > Scheme > Edit Scheme… > Run > Arguments**, add `-nativeTagQA` under **Arguments Passed On Launch**, and launch the Debug app. Remove the argument after QA.
3. Confirm the app title reads `Photo Tagger · ISOLATED NATIVE QA` and the separate **Isolated QA Controls** window is visible. The controls display the recorder path and a fixture picker.
4. Use the fixture picker described below. The controller is a distinct utility window and does not resize or occupy the Tag workspace.
5. Before a recorder check, click **Reset attempted-write recorder**. Inspect the displayed `.../PhotoTagger-NativeQA/keyword-write-events.jsonl` path in Terminal with `cat` or `tail -f`.
6. To end QA, quit the app and remove `-nativeTagQA` from Run arguments. Normal launch continues to use normal preferences and services.

Optional launch arguments are `-qaFixture <fixture>` and `-qaOutcome accepted|rejected`. The default fixture is `sixMixed`, and default outcome is `accepted`.

## Fixture inventory

| Fixture | Selection and content |
| --- | --- |
| `none` | Zero selected photos. |
| `oneApplied` | One synthetic selected asset with three applied keywords. |
| `sixApplied` | Six selected assets with all three representative keywords applied. |
| `sixMixed` | Six selected assets, three generated thumbnails and three unavailable thumbnails; keywords start unapplied. |
| `sixPartial` | Six selected assets; People is on all, Places on the first three. |
| `sixUnapplied` | Six selected assets with no applied keywords. |
| `thumbnailsUnavailable` | Six valid synthetic selected assets and no available thumbnails. |
| `representative139` | One selected synthetic asset and exactly 139 keywords spanning five generated categories, including long names. |

Names, IDs, metadata, and thumbnail graphics are synthetic. The Recent row starts with `People - Synthetic Portrait`, which is also present in the category collection to exercise synchronization. Switching fixtures is only available in the utility window.

## Attempted-write recorder

The append-only JSONL file records two ordered events per Tag keyword operation: `attempted`, then `accepted` or `rejected`. Each entry includes a monotonically increasing `sequence`, ISO timestamp, operation (`add` or `remove`), synthetic target asset IDs, exact keyword string, and simulated outcome. `-qaOutcome rejected` makes operations observably rejected without changing synthetic selection state.

Recorder baseline: click **Reset attempted-write recorder**; the JSONL file is atomically truncated and the next sequence restarts at 1. For D4, reset, open either temporary drawer, click outside over a keyword tile, and confirm the drawer closes and the file remains empty. Repeat with keyboard and accessibility activation of the drawer dismissal/background path. Then intentionally activate a keyword with a selected fixture and confirm an `attempted` plus `accepted` (or configured `rejected`) pair appears. A hidden visual change is not sufficient evidence.

## Preference isolation and failure behavior

`AppIsolationMode.preferences` injects the `PhotoTagger.NativeQA` defaults suite into the existing SwiftUI tree. QA appearance and `keepOnTop` read/write that suite. Existing Tag workspace `@AppStorage` keys for rail width, inspector width, manual visibility, density, and preview height also use it. The main window frame name is `PhotoTaggerPanel.NativeQA`. Personalization is in-memory and saved filters use an isolated temporary store. The model's transient selected assets and Undo stack are newly initialized synthetic state on each launch.

Use **View > Reset Workspace Layout** to reset QA layout only. Change appearance from the existing toolbar control and relaunch to verify QA persistence. Normal defaults and normal window frame storage are never removed, replaced, or reset. Recorder reset affects only its JSONL file.

If the dedicated QA defaults suite cannot be opened, recorder creation fails, or existing recorder contents are malformed, the model records an explicit initialization error and does not use real Photos or user keyword data. The control window shows the error and disables fixture/recorder operations. A malformed recorder is preserved for inspection; it is not silently replaced.

## Verification and test recovery

### Build and focused tests

- Xcode `BuildProject`: PASS, 0 errors, Debug active compilation condition. Final log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/743BB8D4-EBB2-4675-BA4F-97907E39C775/BuildProject/BuildProject-Log-20261228-070146.txt`.
- New focused tests: 9 passed, 0 failed/skipped/not run. Summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/743BB8D4-EBB2-4675-BA4F-97907E39C775/RunSomeTests/81916978-B9C6-47BE-A6A1-5E0D3E0088F9.txt`; result bundle: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/743BB8D4-EBB2-4675-BA4F-97907E39C775/RunSomeTests/Test-Photo Tagger-2026.12.28_07-01-37--0700.xcresult`. Coverage includes explicit activation, deterministic fixtures, malformed-recorder fail-closed behavior, real-service isolation through model refresh/write/album routes, intentional synthetic activation, recorder reset/order, separate preference domains, normal mode, and UI-test compatibility.
- Current test plan: `Photo Tagger`, active scheme: `Photo Tagger`, target selected for test recovery: `PhotoTaggerTests` only. Xcode inventory returns 154 enabled test identifiers, 0 disabled (145 prior identifiers plus 9 new NativeQATests methods). Identifier count is not an expanded execution-case count; expanded total remains unknown.
- Existing automated UI tests were not run or resumed.

### Full unit suite failure and xcresult evidence

The writable directory `$TMPDIR` was verified before the bounded run. The unit-only `xcodebuild test` used a unique derived-data directory under `$TMPDIR`, a unique log, the existing scheme/plan, `-only-testing:PhotoTaggerTests`, and `-parallel-testing-enabled NO`. It failed during Swift compilation before test scheduling because the sandbox Swift plugin server returned malformed responses for SwiftUI `StateMacro` and Observation macros. The log ends with `Testing cancelled because the build failed`; the xcresult action has `testsCount=0`, `testsFailedCount=0`, and status `cancelled`. This is an environment/compiler-service failure, not a unit-test failure or pass.

Full log: `$TMPDIR/PhotoTagger-QA-20261228-01.log`
Result bundle: `$TMPDIR/PhotoTagger-QA-20261228-01.xcresult`
Read-only xcresult export: `$TMPDIR/PhotoTagger-QA-20261228-01-xcresult.json`

The earlier DerivedData denial is avoided by the writable custom path, but compilation now stops at the sandbox plugin service. The separate Xcode focused run returned successfully; the earlier nonreturning full Xcode integration action was not repeated. No test was omitted from a segmented full run because no test execution began.

### Host recovery command

Run from a normal Terminal outside this coding-assistant sandbox. It creates a unique DerivedData directory and result bundle, uses the current scheme/plan, selects only unit tests, disables parallel testing, and bounds each Xcode action to 20 minutes:

```sh
cd /Users/andymarchant/Documents/Phototagger
set -o pipefail
qa_run_id="$(date -u +%Y%m%dT%H%M%SZ)"
qa_derived_data="$HOME/Library/Developer/Xcode/DerivedData/PhotoTagger-02G1R1QA-$qa_run_id"
qa_logs="$HOME/Library/Logs/PhotoTagger-02G1R1QA-$qa_run_id"
mkdir -p "$qa_logs"
perl -e 'alarm shift; exec @ARGV' 1200 xcodebuild build-for-testing \
  -project Phototagger.xcodeproj -scheme 'Photo Tagger' -testPlan 'Photo Tagger' \
  -destination 'platform=macOS' -only-testing:PhotoTaggerTests \
  -parallel-testing-enabled NO -derivedDataPath "$qa_derived_data" \
  2>&1 | tee "$qa_logs/build-for-testing.log"
perl -e 'alarm shift; exec @ARGV' 1200 xcodebuild test-without-building \
  -project Phototagger.xcodeproj -scheme 'Photo Tagger' -testPlan 'Photo Tagger' \
  -destination 'platform=macOS' -only-testing:PhotoTaggerTests \
  -parallel-testing-enabled NO -derivedDataPath "$qa_derived_data" \
  -resultBundlePath "$qa_logs/PhotoTagger-02G1R1QA.xcresult" \
  2>&1 | tee "$qa_logs/test-without-building.log"
```

The host run must finish with an xcresult. Record test counts and inspect expanded cases and failures; do not infer them from identifier count. If the host result is a failure or timeout, account for all identifiers and any expanded cases before reporting a final result.

### Release isolation

`NativeQALaunch`, controls, launch argument handling, synthetic fixtures, and QA-only model paths are enclosed in `#if DEBUG`. Release source expansion therefore excludes the launch argument and QA windows. A separate Release CLI build was attempted with a unique writable `$TMPDIR` DerivedData location and failed in the same sandbox `StateMacro` plugin with malformed response. No Release binary is certified here; perform the final Release build on the host using Xcode.

## Independent native QA checklist

Independent QA has not been performed or accepted. After host full-unit and Release gates pass, inspect D4 drawer background isolation with the recorder; D1 header containment; D8 thumbnail containment; D2 approximately 1:1 divider tracking; D3 dismissal/focus restoration; D5 feasible drag clamps; D6 pane access/reopening; and D9 divider accessibility/keyboard resizing.

Use widths **600, 699, 700, 701, 809, 859, 860, 861, 960, 961, 962, 1139, 1140, 1141, 1280, and 1440 pt**, default/custom pane sizes, Light/Dark, reset/relaunch, and the lifecycle `1280 → 809 → 600 → 1280`. Capture synthetic screenshots only. Do not grant acceptance from this implementation report.

## Changed files

- `PhotoTaggerApp/NativeQA.swift` — Debug fixtures, deterministic recorder, QA controls, isolated preferences selector.
- `PhotoTaggerApp/TaggerModel.swift` — synthetic model selection/read/write/album boundaries.
- `PhotoTaggerApp/PhotoTaggerApp.swift` — QA suite selection, title indicator, separate control window, separate frame persistence.
- `PhotoTaggerApp/ContentViews.swift` — QA-only preferences/storage wiring and isolated transient stores.
- `PhotoTaggerTests/NativeQATests.swift` — launch parsing, fixture, recorder, preference-domain, and UI-test compatibility tests.
- `MD/CURRENT_STATUS.md`, `MD/IMPLEMENTATION_ROADMAP.md`, `MD/PHASE_02_PRODUCT_DECISION_REGISTER.md`, `handoff.md` — current relay and decision record.
- This report.

## Reuse and limitations

Later authorized phases can reuse the Debug launch parser, synthetic Tag fixture vocabulary, separate QA preference domain, utility-window controls, and JSONL attempted-write recorder. The recorder intentionally does not implement per-asset production write outcomes, reconciliation, or shared Undo changes. The main remaining gates are full unit completion, Release host build, independent native QA, and human acceptance. No app was installed; no real Photos or AppleScript operation, production preference reset, automated UI test, screenshot capture/sharing, staging, commit, or push was performed.
