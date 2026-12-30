# Phase 02G.2R3.0 — Engineering Preflight

**Date:** 2026-12-29  
**Disposition:** PREFLIGHT COMPLETE; corrective implementation not authorized by this task.  
**Architectural acceptance:** HOLD. Independent native QA: HOLD. Phase 02G.3+: unauthorized.

## Scope and evidence handling

This is a read-only engineering preflight report. No production/test source was changed, and no app, hosted test suite, automated UI test, or real Photos service was launched or accessed during this preflight. No metadata operation, preference mutation, build, install, version change, commit, push, process termination, artifact deletion, or intentional staging was performed. Historical evidence and existing dirty worktree files were preserved.

Inputs reviewed include `MD/AI_HANDOFF_02G2R2_HV2_RECONCILIATION_20261229.md`, the HV2 reconciliation addendum and original independent host report, the 02G.2R2 implementation report, the 02G.2 host handoff, `MD/DEVELOPMENT_RULES.md`, `MD/PHASE_02_PRODUCT_DECISION_REGISTER.md`, and current source/configuration. The authoritative R2 clean Debug artifact and prior test results remain historical R2 evidence only; they do not represent any future R3 source.

## Git index and unexpected auto-staging investigation

### Beginning and ending snapshots

- **Beginning:** branch `main`, HEAD `31cdb6b428bfc1bc3b5eb0d8d80f47c4866f81aa`; `git status --short --branch` showed the pre-existing modified and untracked R2 source, reports, screenshots, archives and other artifacts; `git diff --cached --name-status` was empty.
- **Ending:** same branch and HEAD; the newly created report appeared as staged (`A`) without an intentional `git add` or other Git staging command. This is an unexpected staging event during report creation. It is preserved for adjudication; the index was not normalized. The extensive pre-existing dirty worktree remains intact.

### Findings

**Confirmed:** repository/local/system Git configuration inspection found no `alias.*`, `core.hooksPath`, `core.fsmonitor`, or maintenance/GC automation setting. The repository hook directory contains only `README.sample`; no active hook was found. The inspected repository automation references status reading and does not show a `git add`/staging command. The project status helper is documented as read-only. There are no staged paths at either recorded snapshot.

**Tool behavior:** after the Xcode file-writing interface wrote this report, the report appeared staged in the final snapshot. No intentional Git staging command was run. This establishes that staging happened in temporal proximity to the write, not which component caused it. The Xcode project file-writing tool’s documented responsibility is writing files/project structure; no Git staging behavior is documented. Neither the current nor earlier event can be attributed to the writer versus another active process from available evidence.

**Unavailable evidence:** the host denied process-table inspection (`ps`: operation not permitted). No authorized assistant-session, IDE-internal, filesystem-event, unified-log, or scheduled-job log source was available through this session. Therefore active coding-assistant processes, repository monitors, IDE integrations, background agents, and scheduled automation could not be ruled in or out. No unrelated personal data, credentials, or other projects were inspected.

### Assessment

- **Confirmed cause:** none.
- **Suspected causes:** an independent active agent/session or IDE/repository-monitor integration that stages changed files; confidence **low**, because no process/log evidence is available.
- **File-writing tool as cause:** unresolved; confidence **low** either way. Staging followed the report write, while process provenance could not be inspected.
- **Git index stability:** not stable during this preflight (empty at start, report staged at end). Treat the index as **unstable under current conditions** until provenance is established.

### Recommended diagnostic/correction

Do not disable or reconfigure anything based on current evidence. For a future authorized reproduction, record `git status --porcelain=v2` and `git diff --cached --raw` immediately before and after one uniquely identified report write, with timestamps; simultaneously capture process-start/file-system event provenance using an approved host tracing facility and correlate the responsible PID/app/session to its own logs. Do not create experimental repository files: use the already authorized report path or a separately approved disposable worktree. Preserve any newly staged index entries and capture `git diff --cached --binary` before adjudication; do not unstage or reset them. If a process is identified, correct its explicit auto-stage setting/behavior only after separate authorization. No process should be stopped as part of this diagnostic.

## V-HV2-01 — hosted unit-test isolation

### Established findings

The shared scheme’s `PhotoTaggerTests` target is an app-hosted test target (`TEST_HOST` and `BUNDLE_LOADER` point at Photo Tagger). The TestAction uses launch-scheme arguments, but the app LaunchAction supplies no isolation argument/environment. The recorded HV2 unit command supplied no `-uiTesting` or `-nativeTagQA` marker. `AppIsolationMode` currently recognizes only those explicit launch modes. `AppDelegate` owns `TaggerModel()` at property initialization, before `applicationDidFinishLaunching`; `ContentView.task` starts `pollLoop`, which calls `refreshLibrary`, then selection polling. In normal mode, selection polling can enumerate Photos and run AppleScript; library refresh reads the configured Photos library database. The retained HV2 unified-log evidence records a background `Z_1KEYWORDS` SQLite query during the host process. No source/project change or new test run was made to this behavior.

### Smallest reliable correction proposal

Add a centralized, fail-closed **hosted XCTest process detector** to the existing isolation-mode boundary, based on XCTest’s host-process environment marker (`XCTestConfigurationFilePath`) and, if needed for supported runners, a second corroborating XCTest host marker. Treat marker ambiguity as isolated. Make the result available before `AppDelegate` constructs its model. For this host-only mode, construct the existing isolated fake `UITestLaunch`/`UITestPhotosScripting` route (or a narrowly equivalent no-op test-host service bundle) at `TaggerModel` initialization, without requiring each test to remember setup. Reuse the existing `AppIsolationMode` for isolated app-owned stores. Do not rely on a scheme-only `-uiTesting` argument as the sole barrier.

The early host mode must guarantee all of the following before any live service construction/call: no `LivePhotosScripting`; no `NSRunningApplication` check for Photos; no Photos SQLite reader; no selection polling or AppleScript; no album/metadata service execution; and inert/fake model operations if called. Ensure `pollLoop` and the methods it can reach fail closed even if a test invokes them directly. Keep normal launch routing unchanged when no test-host marker exists. Preserve Debug-only Native QA behavior and its existing explicit launch/recorder gates. A host-detection guard is test isolation, not a new Release QA mode; do not add Release command-line QA routing.

`XCTestConfigurationFilePath` is the primary proposed recognition signal because it is supplied by XCTest to a hosted test process rather than authored independently by each test. Confirm its presence/behavior in the actual supported host runner as a non-Photos unit test before relying on it; if a supported runner omits it, use a scheme-injected host marker **in addition** to a fail-closed runtime detector and establish an explicit runner contract. No hosted suite is to be rerun during this preflight.

### Focused tests and gates

- Pure detector tests: XCTest-host markers isolate; ordinary production launch does not; explicit UI-test and Debug Native QA routing retain their behavior.
- Construction probe/fake service test: isolated host mode never constructs the live Photos scripting adapter or library reader.
- Poll/refresh tests: host-mode `pollLoop`/refresh/selection path never calls fake counters representing Photos enumeration, AppleScript, SQLite, or metadata methods, including across multiple refresh ticks.
- Metadata/album tests: direct attempted operations in host mode remain inert and cannot reach a live adapter.
- Injection test: `AppDelegate`’s startup model receives the isolated service bundle before app launch callbacks/tasks.
- Production-routing test: no XCTest marker selects existing normal live service construction; do not execute that route in a real Photos-connected test.
- Independent host verification: inspect scheme/build settings, verify marker in the launched test-host environment, instrument counters around every live boundary, and run the unit suite only after approval of the correction. Use the separate test DerivedData/artifact plan below.

## H-1 — New Keyword selection integrity

### Established operation boundary

Opening `.newKeyword` currently snapshots no asset identities. Add eligibility checks nonempty draft and live selection count only. Submission copies the keyword and dismisses, then schedules `model.addNewKeyword`. `addNewKeyword` persists the exact trimmed keyword in `extraKeywords` and, unless state is `.all`, calls `toggle`. `toggle` waits for `busy`, calls `fetchSelection`, and computes/writes updates from that freshly polled live selection. Thus the final target is captured after submission, not when the modal opened. Equal counts with different IDs pass current eligibility; a replacement selection that already has the keyword can trigger toggle removal. A view-only validation before scheduling does not close the race while waiting for `busy` or the fresh fetch.

### Smallest coherent correction proposal

Keep exact-string keyword identity and existing `addNewKeyword` semantics, but add a narrow expected-asset-ID parameter/operation path for this modal. Capture the intended ID set when the New Keyword presentation opens. Compare identity, not count. If current selection differs or is invalid, keep the nonempty draft and block Add/Return; expose a clear changed-selection state and require a deliberate acknowledgment. Acknowledgment must explicitly recapture the then-current valid IDs as the new intended target (or allow a separately specified create-only path); it must never silently update the snapshot.

At the model boundary, acquire the existing `busy` serialization first, perform the final fresh selection read, then compare its identity set with the acknowledged expected IDs **before** persisting the keyword or making any metadata call. Construct updates from that same validated fresh selection without another target-selection read. Mismatch/invalid selection returns a non-success result with no keyword persistence, no write, and the draft retained. This closes the validation-to-target-capture async race without a broader selection-validity or per-asset reconciliation framework. Keep a deliberate create-without-apply route only if ChatGPT confirms how that route interacts with the requirement that changed/invalid selection blocks submission and with AD-02-03.

### Focused tests and isolated native QA

- ID-set helper: same count/different IDs is changed; same IDs with different ordering follows the selected set semantics; empty/invalid IDs fail closed.
- Modal open captures IDs; live ID change blocks Add and Return while retaining draft; explicit acknowledgment updates expected identity; subsequent change blocks again.
- Model boundary re-reads under `busy`, detects change after UI validation, and records zero metadata events and leaves exact keyword storage unchanged on mismatch.
- Matching IDs cause exactly one existing-semantic operation; exact string/case behavior and trimming remain unchanged; already-all behavior remains unchanged; intended create-without-apply behavior is covered after adjudication.
- Race test holds `busy`/selection refresh, changes IDs between click and operation boundary, and proves no retarget/write.
- Isolated Native QA: open modal on a synthetic selection, change fixture to equal-count/different IDs while modal is open, verify retained text and disabled submission, explicitly acknowledge, verify target IDs in recorder, then change selection after click but before model capture and verify rejection/no event. Include empty selection and a target that already has the keyword to prove no accidental removal.

## O-1 — drawer presentation lifecycle

### Established findings

R2 moved temporary `TagWorkspacePresentation` ownership to `ContentView`, which survives section switches. Navigation controls can set `section` while a drawer is open; the Go-menu section task also changes section when no New Keyword modal is active. The presentation is not cleared on leaving Tag. Reentering Tag at drawer widths can render the prior drawer without a presentation transition, so focus policy does not rerun. Width changes above 700 can incidentally close it, making behavior depend on resize timing. Saved pane visibility/width, density and preview-height preferences are separate and must stay untouched. Modal navigation protection should remain unchanged.

### Smallest targeted correction proposal

At the shared-shell section ownership boundary, clear only a temporary drawer presentation whenever the destination leaves `.tag` (and defensively normalize any non-Tag presentation to `.none`). Preserve `newKeyword`’s existing navigation protection/dismiss-only interaction; do not reset saved pane visibility preferences or redesign drawer state. Clearing the ephemeral state as part of navigation prevents stale modal/drawer ownership. Returning to Tag then resolves the effective layout from saved preferences and measured width, with no drawer to own focus. Make the transition explicit and test the direct nav buttons, Go menu, and in-section navigation callbacks.

### Focused tests

- Leaving Tag from each drawer pane produces `.none`; returning to Tag does not restore drawer.
- Existing saved preferences remain byte/value-equivalent through leave/return and responsive width calculation still applies.
- New Keyword/shared-shell dismissal rules remain intact; no metadata/recorder call occurs on navigation.
- Native QA at ≤700 pt: open each drawer, navigate away through each supported route, return, verify no drawer, no stale modal, focus goes to normal Tag content, and recorder/selection remain unchanged. Repeat with a width change during the intervening workspace and with non-Tag workspace preservation.

## Source, tests and dependency review

Proposed source scope (no files changed by this preflight):

| Area | Source files | Existing seams to reuse |
| --- | --- | --- |
| Test-host isolation | `PhotoTaggerApp/NativeQA.swift` (central mode detection), `PhotoTaggerApp/PhotoTaggerApp.swift` (model construction before callbacks), `PhotoTaggerApp/TaggerModel.swift` (fake injection and fail-closed operation boundary), scheme/test config only if the host marker contract requires it | `AppIsolationMode`, `UITestLaunch`, `UITestPhotosScripting`, `PhotosLibraryReader`, `PhotosScripting`, current `TaggerModel` isolation gates |
| New Keyword integrity | `PhotoTaggerApp/TagWorkspaceView.swift`, `PhotoTaggerApp/KeywordPanelView.swift` (open/capture/ack routes), `PhotoTaggerApp/TagWorkspaceLayout.swift` (small identity/policy value if useful), `PhotoTaggerApp/TaggerModel.swift` (expected-ID guard after fresh read) | `TagWorkspacePresentation`, `NewKeywordInputPolicy`, `SelectedItem.id`, `busy`, existing `addNewKeyword`/toggle/apply/Native QA recorder |
| Drawer lifecycle | `PhotoTaggerApp/ContentViews.swift` (shared-shell section transition); `TagWorkspaceLayout.swift` only if a pure transition helper is warranted | root section owner, single presentation enum, existing drawer focus/effective-layout policies |
| Unit tests | `PhotoTaggerTests/KeywordPresentationTests.swift`, `PhotoTaggerTests/NativeQATests.swift`, `PhotoTaggerTests/TagWorkspaceLayoutTests.swift`; add a dedicated test file only if needed | existing Swift Testing suites, fake scripting, synthetic write recorder, pure layout/presentation policies |

Dependencies: host isolation is a prerequisite for safely running the hosted unit tests needed to validate H-1 and O-1. H-1 UI acknowledgment and model expected-ID guard are one coherent fix; implementing only the UI check leaves the asynchronous retarget race. O-1 is independent of H-1 and host isolation at runtime, but its tests should use the isolated host after V-HV2-01 is corrected. No Phase 02G.3+ scope is needed.

Potential regressions to guard: normal Photos polling and `addNewKeyword` exact semantics; UI-test and Debug Native QA fake routing; app-local preference domain; New Keyword draft and focus preservation; R2 workspace-wide modal safety and shared-shell navigation protection; submission eligibility; light contrast; compact trigger sizing; accessibility grammar; responsive saved/effective pane separation; thumbnail accounting; non-Tag workspaces; no unintended metadata operations. Keep NQA-02G2-06 closed as a synthetic fixture limitation.

## Verification and artifact plan

After ChatGPT adjudicates and implementation is separately authorized:

1. Run isolated hosted unit tests with test-host isolation active before app/model initialization. Use a dedicated persistent test DerivedData directory that is distinct from the authoritative app artifact directories; record full command, host environment, test counts, result bundle, and live-service counters.
2. Build a separate clean Debug artifact into a new, dedicated Debug DerivedData directory. Do not run hosted tests in that directory. Hash the launcher, debug dylib, preview dylib and Info.plist immediately after the build and again after inspection.
3. Build a separate Release artifact into a separate Release verification DerivedData directory. Check symbols/strings and routing to ensure no Native QA code/controls/recorder are available in Release; preserve existing Release behavior and record any test-host-only isolation code as test containment, not a user-facing QA bypass.
4. Have an independent host verifier inspect build/test logs, isolation counters, artifact identity/hashes, source/configuration boundaries, and the absence of the test plugin from the authoritative Debug native QA app.
5. Have independent native QA use only the fresh clean Debug app with the captured hashes, synthetic fixtures and recorder. The authoritative app must contain no embedded `PhotoTaggerTests.xctest`/test plugin. Do not run tests against it.
6. Keep all manual/accessibility/visual gates pending until evidence is reviewed. A successful build or unit-test pass is not architectural acceptance or release approval.

No part of this verification was run during preflight. Preserve the existing clean R2 Debug artifact and all R2 test/build evidence as historical evidence; they cannot represent R3 after future source edits.

## Established findings, assumptions, proposals and approval gates

### Established findings

- V-HV2-01 host was not isolated; retained log evidence shows a Photos SQLite keyword query.
- H-1 can silently retarget: view checks count/live state, then the model re-fetches and writes later selection.
- O-1 temporary drawer presentation can survive leaving Tag and reappear.
- This preflight’s Git index stayed empty from start to finish; source/worktree was already dirty.
- No application/test execution, Photos access, metadata operation, or source correction occurred during this preflight.

### Unverified assumptions

- The currently available host runner supplies `XCTestConfigurationFilePath` to the hosted app process; this must be verified before implementation is considered reliable.
- The earlier unexpected staging source is an external concurrent process/integration; evidence is insufficient to identify it.
- Native focus, visual appearance, accessibility, and drawer behavior described above are static findings until isolated native QA.

### Decisions requiring ChatGPT approval

- Approve the specific XCTest host marker and fail-closed isolated service construction strategy, including whether the existing UI-test fake route is suitable for non-UI hosted tests.
- Approve that changed selection acknowledgment explicitly recaptures the current nonempty ID set, and decide whether create-without-apply remains possible when selection is changed/invalid.
- Approve the bounded source/test scope and subsequent host/native verification gates. No acceptance or Phase 02G.3+ permission is implied.

### Pending gates

- Authorization for corrective source implementation.
- Verify XCTest host marker contract without connecting to real Photos.
- Isolated unit tests, separate Debug and Release verification, fresh hashes, independent host review, and independent synthetic native QA.
- Architectural acceptance remains on HOLD. Native QA remains on HOLD.

## Preserved deferrals

Multi-digit overflow: 02G.3. NQA-09: low-priority window restoration. V-003: mandatory 02G.5 investigation. Direct AX activation: not performed. Automated UI tests: suspended. Earlier thumbnail clipping root cause: uncertain unless regression recurs. Richer New Keyword dialog: outstanding design requirement. NQA-02G2-06 is not reopened.

## Human Receipt

- Status: `BLOCKED_HUMAN` — preflight is complete; implementation is not authorized. The report was unexpectedly staged after writing and remains staged as evidence. ChatGPT decisions above and a controlled host-level staging provenance investigation remain pending. Architectural acceptance and independent native QA remain on HOLD. No commit or push occurred.
