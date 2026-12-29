# Phase 02G.1R5 — Thumbnail Presentation Stability

Date: 2026-12-28. Run id: `02G1R5-20261228T2035Z`.

**Disposition: PHASE 02G.1R5 — HOST VERIFICATION REQUIRED.** Phase 02G.1 remains on HOLD. No architectural acceptance is granted. Phase 02G.2 and 02G.3 remain unauthorized.

## Repository preservation

- Repository: `/Users/andymarchant/Documents/Phototagger`; branch `main`; HEAD `b56336789caded50052bfc8aa3578505d4df8efd`; version/build 4/1.
- Git index was empty before and after this work. Existing tracked and untracked changes were preserved. `default.profraw` remains present. No stage, commit, push, install, normal app interaction, Photos operation, or normal preference change occurred.
- Previous R4 reports and screenshot evidence were preserved.

## NQA-10 investigation

Inspected R4-H evidence at `QA/Phase02/Phase02G1R4HVerification/NATIVE_QA_REPORT.md`, `Screenshots/r4h_1920_badge_clip.png`, and `Screenshots/crop_r4h_1920_badge.png`, and compared it with R4 evidence at `QA/Phase02/Phase02G1R4NativeQA/NATIVE_QA_REPORT.md` and `Screenshots/crop_r4_nqa02b_thumbstrip.png`.

R4 shows a complete `+2`; R4-H shows only `+` after reset/relaunch. R4-H records the same verified binary and 1920 pt workspace, and the full screenshot shows the selection thumbnail cluster ending at the center pane's trailing edge while there is unused window space. The cropped evidence does not establish the badge's SwiftUI allocated frame or the layout pass that produced it. No live native reproduction or runtime layout trace was available in this implementation session. A root cause for the same-binary presentation difference is therefore **not established**.

Source inspection found the overflow text is already outside the horizontal thumbnail ScrollView and has horizontal `fixedSize`, but its containing thumbnail-and-badge HStack remains a participant in the flexible top-bar HStack. This is a plausible source-level compression/allocation path, not proof of the native regression cause. ViewThatFits, density, and fixture transitions were not established as causes. Existing fixture transition tests confirm model thumbnail slots refresh across all fixtures; native visual behavior still needs verification.

## Correction

In `KeywordPanelView.topBar`, the thumbnail viewport plus overflow badge cluster now uses horizontal `fixedSize`; the badge also has higher layout priority. This makes the cluster request its actual content width, including the full formatted count, while leaving title and spacer compression to the surrounding header. No fixed badge width was added. The badge stays outside the scrolling viewport, and thumbnail dimensions, aspect-fit behavior, unavailable placeholders, selection accounting, and toolbar control set are unchanged.

## Tests and build

- Xcode `BuildProject`: succeeded, zero build errors (Debug active scheme build). Log: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/7CEEAE0E-92C4-4E05-BD31-DB7F975F285C/BuildProject/BuildProject-Log-20261228-203508.txt`.
- Active test inventory: **164 enabled identifiers, 0 disabled** = **152 `PhotoTaggerTests` + 12 `Photo TaggerUITests`**. All 152 unit identifiers were selected; all 12 UI identifiers were excluded. The selected identifiers expanded to **159 cases**, all passed, 0 failed, 0 skipped, 0 not run. An initial run failed three parameter cases due to an escaped interpolation typo in the new expectation; the typo was fixed and the complete unit selection passed on rerun.
- Final result: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/7CEEAE0E-92C4-4E05-BD31-DB7F975F285C/RunSomeTests/Test-Photo Tagger-2026.12.28_20-35-47--0700.xcresult`; summary: `/var/folders/x6/d8mvz8654hzcw_f3wwkqf8rw0000gn/T/ActionArtifacts/7CEEAE0E-92C4-4E05-BD31-DB7F975F285C/RunSomeTests/2F794B9E-9DC9-4156-9543-56A6E3005615.txt`.
- Focused unit coverage retains zero/single/multi-digit formatting, adds overflow/accounting cases for selected counts 0, 1, 5, 14, and 139, and retains the fixture transition test across all synthetic fixtures. Density is not implicated by the source/evidence investigation, so no density-specific presentation abstraction or test was added.
- Unit results prove accounting and formatting only. They do not prove native rendering, allocation, non-overlap, or layout invalidation behavior.

### Test inventory change

Compared with R4's 163 enabled identifiers (151 unit + 12 UI), R5 has 164 enabled (152 unit + 12 UI), one additional unit identifier. The new parameterized test expanded to five cases. The active runner reports 159 expanded unit cases for this selection. This is a different count basis from R4's reported 256 expanded cases; no claim is made that the totals are directly comparable.

## Debug app identity

The successful Debug build produced:

`/Users/andymarchant/Library/Developer/Xcode/DerivedData/Phototagger-bctapibryioppvcbtmbvcbmcvkig/Build/Products/Debug/Photo Tagger.app`

- `Contents/MacOS/Photo Tagger` SHA-256: `08ac48f6715d9fca86ca2c5732d1c11d499c5120b285677eb3f1866e27b76dc9`.
- `Contents/MacOS/Photo Tagger.debug.dylib` SHA-256: `8c505bb50151d476ece6c340c74029c715ecc4afa0c91f0e69ef11a2be609de9`.
- `Contents/Info.plist` SHA-256: `e3bc4294c8c5020bfb4c6e8579c392b61e5cce2b82f9d0ae57ff2c82c95cdf21`.
- Executable and debug dylib timestamp: `2026-12-28 20:35:49 MST`. Info.plist timestamp: `2026-12-28 05:46:48 MST`.
- Version/build: 4/1; bundle id `devplaceholder.HTFF6JVN.Photo-Tagger`.

No application was launched. This is the exact Debug build artifact, but no Release build or Release QA exclusion audit was performed in this session.

## Host verification still required

Run on the authorized Xcode host with the project's configured DerivedData destination (do not set `-derivedDataPath /private/tmp/...`):

```sh
xcodebuild -project Phototagger.xcodeproj -scheme 'Photo Tagger' -configuration Debug -destination 'platform=macOS' build
xcodebuild -project Phototagger.xcodeproj -scheme 'Photo Tagger' -configuration Release -destination 'platform=macOS' build
xcodebuild -project Phototagger.xcodeproj -scheme 'Photo Tagger' -destination 'platform=macOS' -only-testing:PhotoTaggerTests test
```

Reconcile `xcodebuild -showTestPlans` / test listing to 164 enabled identifiers, select the 152 `PhotoTaggerTests` identifiers only, and confirm expanded result count from the result bundle. Preserve the 12 UI identifiers as excluded. Audit Release QA exclusion with `strings -a` and `nm -a | swift demangle`, record exact Release app identity, and confirm the Debug hashes above after the final Debug build. Do not run UI tests.

## Required native regression sequence

Use only the exact verified Debug app in isolated native QA mode. Confirm the `+2` case and multi-digit counts, no clipping/overlap/pane overflow, then exercise: (1) fresh isolated launch; (2) Reset Workspace Layout; (3) Density S/M/L; (4) fixture changes including none, one, mixed, unavailable, and representative multi-digit overflow; (5) continuous workspace resizing; (6) Light/Dark; (7) workspace navigation and return; (8) isolated relaunch; (9) repeated reset and resize sequences. Recheck placeholder slots, thumbnail aspect ratios, selection counts, toolbar compactness, and the 22 accepted default widths. Do not reopen accepted pane architecture or test real Photos operations.

## Changed-file inventory

- `PhotoTaggerApp/KeywordPanelView.swift`
- `PhotoTaggerTests/TagWorkspaceLayoutTests.swift`
- `QA/Phase02/Phase02G1R5/PHASE_02G1R5_IMPLEMENTATION_REPORT.md`
- `MD/CURRENT_STATUS.md`
- `MD/IMPLEMENTATION_ROADMAP.md`
- `MD/PHASE_02_CORRECTIVE_FINDINGS.md`
- `handoff.md`

## Remaining limitations

- Native reproduction of the same-binary difference was unavailable; NQA-10 root cause remains uncertain.
- Release build and static QA exclusion evidence are outstanding.
- Independent native rendering sequence is outstanding. Unit tests cannot establish presentation correctness.
- No 02G.1 architectural acceptance is granted; 02G.2/02G.3 remain unauthorized.

## Human Receipt

- Status: `BLOCKED_HUMAN` — host Debug/Release and test gates plus independent native regression are required. Return to ChatGPT for acceptance review after those gates; this report does not grant architectural acceptance or authorize 02G.2/02G.3.
- No UI tests, installation, normal app interaction, real Photos operation, normal preference change, version/build change, Git stage, commit, or push occurred.
