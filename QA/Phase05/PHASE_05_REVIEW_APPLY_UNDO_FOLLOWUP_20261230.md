# Phase 05 Review Apply/Undo follow-up — 2026-12-30

## Scope and result

The user authorized one controlled live Review Apply/Undo check on one photo using a temporary unique keyword, followed by Undo and independent verification.

The installed Photo Tagger app was already running. The original Photos selection was one video with the existing keywords `BYU` and `Sports - Football`. To prepare a Review proposal, the selected still image `A Heart Unburdened at Dawn.png` was analyzed on-device. Intelligence reported no existing Photos keyword matches, so Review received one item with no keyword proposals and `Apply 0` stayed disabled. No Photos metadata was written.

The temporary Review item was marked skipped, then the active Review batch was cleared. The Review queue returned to zero items. The original Photos selection was restored and Photo Tagger again showed the original video with its original two keywords.

## Second read-only proposal check

After the first target produced no proposals, the user authorized one different candidate. The still image `IMG_0723.HEIC` from the Photos album `BYU WBB VS Texas Tech Jan 2024` was selected alone and analyzed on-device. It already had `BYU` and `Sports - Basketball - Women's`. Intelligence reported no existing Photos keyword matches. It was not sent to Review. The Review queue remained empty, and no Photos metadata was written. The original video selection and Tag workspace were restored afterward.

## Synthetic UI fixture attempt

The user authorized a synthetic Review fixture with isolated writes. A UI test was added first to check Apply and Undo through a deterministic temporary keyword and synthetic original metadata. The fixture routes metadata reads and writes through the UI-test model's in-memory store. It is activated only by the `reviewApplyUndo` UI-test launch scenario with `-uiTesting YES`.

The first targeted test run failed at the expected red assertion because the fixture had not yet been added. The fixture implementation was then added. A subsequent targeted run applied the temporary keyword and showed the Review row as `Applied (+1)`, with the Undo control visible. That run failed because the test searched for “Applied” as a static-text accessibility label, while XCTest exposed it as the Review row's button label/value. The query was corrected to inspect the button row.

The corrected test has not completed. A retry initially failed because Xcode could not write its default DerivedData info file. Retrying with DerivedData under `/private/tmp` reached Swift compilation but the SwiftUI macro service repeatedly returned malformed responses for `SwiftUIMacros.StateMacro`. No green result is available. The Apply result in the earlier run was confined to the synthetic UI-test metadata store. The test stopped before invoking Undo. No Apply/Undo was performed against the real Photos library.

One early attempt opened a Debug test bundle outside XCTest without `-uiTesting YES`; its UI showed a live Photos-library connection. This instance was closed. No Apply action or metadata write occurred. The installed app with bundle ID `devplaceholder.HTFF6JVN.Photo-Tagger` remained running.

## Existing verification

`QA/Phase05/PHASE_05_REVIEW_CENTER_VERIFICATION.md` records that isolated transport tests cover successful Apply/Undo, partial failures, conflicts and recovery. `PhotoTaggerTests/KeywordWriteReconciliationTests.swift` exercises Apply and Undo through an in-memory metadata transport. The live Review UI path remains unverified because no applicable proposal was available.

## Synthetic UI fixture verification (2026-12-29)

Running directly in Terminal.app outside Codex's sandbox resolved the earlier `SwiftUIMacros.StateMacro` error (which was caused by Codex's subprocess sandbox blocking `swift-plugin-server` on Xcode 27.3).

Two small test-harness fixes were applied to `Photo TaggerUITests/Photo_TaggerUITests.swift`:
- Updated the post-Undo restored-keyword assertion to query `app.buttons` (`label == "Existing Review Probe Keyword"`) instead of truncated `app.staticTexts` (`Existing Review Pr...` in `value`), and asserted `Temporary Review Probe 20261230` is absent from both `buttons` and `staticTexts`.
- Added `app?.terminate()` and `app = nil` in `tearDown()` so failures exit cleanly instead of hanging.

Verified result in Terminal.app:
- `Photo_TaggerUITests.testReviewApplyAndUndoRestoreSyntheticMetadata`: **passed (6.416 seconds)**, `** TEST SUCCEEDED **` with clean teardown.
- `KeywordWriteReconciliationTests`: **passed (3.093 seconds)**.
- All writes remained confined to the `reviewApplyUndo` in-memory fixture; no live Photos metadata changed.

## Next step

The isolated synthetic UI Apply/Undo test gap is now closed. Live Photos write/Undo acceptance remains separate and unverified because both earlier read-only candidates produced no keyword matches (do not repeat those analyses). Before further feature work, checkpoint the Phase 04–09, polling, and UI test changes on `main` (currently at `e24838e`).

## Integrity

The Review UI test and synthetic fixture source changes are verified on the in-memory fixture (`6.416 s`, `** TEST SUCCEEDED **`). No staging, commit, push, or live Photos write occurred. The user’s original selection was restored.
