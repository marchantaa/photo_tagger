# Phase 04 & 05 Live Intelligence Eval & Review Center UX Verification (2026-12-30)

## Scope

- Committed Phase 04–09 baseline, polling backoff, and passing synthetic UI test (`66d22ea`).
- Upgraded `IntelligenceEngine.swift`, `IntelligenceModeView.swift`, and `IntelligenceEngineTests.swift` (`4fb8a18`):
  - Normalized straight/curly apostrophes (`'` / `’`) in `VocabularyMatcher.normalize(_:)` while preserving exact Photos spelling on output.
  - Indexed every `" - "` segment (root, intermediate, leaf) and added multi-segment disambiguation (`2+` distinct segments beat siblings; ties remain unmapped).
  - Added 2- and 3-word OCR sliding-window phrases preserving intra-word apostrophes, plus digit-only and stopword-only filtering.
  - Added **Copy Analysis Log** JSON export button in `IntelligenceModeView`.
- Merged 15 verified aliases into `Personalization.json` (16 total aliases + 3 learned signals, backed up to `Personalization.json.bak`).

## Live 12-Photo Evaluation Results

| Metric | Before Aliases | After 15 Aliases + Relaunch |
| --- | --- | --- |
| Photos matched | 3 / 12 (25%) | **8 / 12 (67%)** |
| False positives | 0 | **0** |

Matched photos in the 12-photo batch:
- `3EF6553A`: `Holiday - Christmas` (100%, High — OCR `CHRISTMAS` + Vision `christmas tree`, `christmas decoration`)
- `A6BB8D39`: `BYU` (100%, High — OCR `Satuala`), `Sports - Football` (100%, High — OCR `Pick Six`)
- `FF33B13C`: `BYU` (100%, High — OCR `COUGAR`, `KYLER KASPER`), `Sports - Football` (50%, Medium — OCR `CFP`)
- `BDA73A53`: `BYU` (100%, High — OCR `Coach Sitake`, `Sitake`, `GoCougs`), `Sports - Football` (100%, High — OCR `CFBPlayoff`, `CFP`)
- `2B0057C3`: `BYU` (100%, High — OCR `BYU`)
- `2F5722C2`: `BYU` (100%, High — OCR `BYU`)
- `C2D17C4F`: `BYU` (100%, High — OCR `Coach Sitake`, `Cougs`, `Sitake`)
- `D9802CCA`: `Sports - Football` (55%, Medium — Vision `scoreboard`); bonus `BYU` aliases identified from OCR `BRIGHAM YOUNG UNIVERSITY`.

Remaining 4 unmatched photos (`676D61CF`, `36294852`, `9597EE48`, `EBEB486E`) were genuinely outside those three tags.

## Review Center UX & Safety Fixes (`ReviewCenterView.swift`)

Visual testing on the 12-photo batch caught three UX ambiguities in Review Center:
1. Header **`Apply N`** button was batch-wide, making it look like clicking it targeted the selected photo.
2. Queue rows all displayed **`Pending`** with no distinction between ready-to-apply, already-tagged, and no-match items.
3. Existing Apple Photos keywords not in `proposedKeywords` (e.g., `Album Art (Music/Book/Movie/TV Show)`) were hidden on `ReviewItemCard`.

Fixes implemented and visually verified on live **Photo Tagger**:
- Renamed header button to **`Apply All (N)`**.
- Added **`+N to apply`**, **`Already tagged`**, and **`No matches`** subtitles in the Review queue sidebar.
- Added **`Already on photo`** badge next to proposed keywords already present in `currentKeywords`.
- Added **`On photo now:`** line on `ReviewItemCard` showing all existing Apple Photos keywords (or `None`).
- Added **`Apply This Photo`** button on `ReviewItemCard` with subset validation in `applyPending(_:)`.

Visual inspection confirmed on `3EF6553A`: queue shows `Photo 1 · Already tagged`, `On photo now: Album Art (Music/Book/Movie/TV Show), Holiday - Christmas`, proposal shows `Holiday - Christmas 100% [Already on photo]`, and header shows `Apply All (0)` disabled.

## Remaining Open Items

- Optional: add `brigham young university` → `BYU` and `brigham young` → `BYU` aliases.
- In-session live **Apply → Undo** verification on an untagged photo (in this session `3EF6553A` already had `Holiday - Christmas` applied and the Undo button was disabled).
- Push `main` to `origin/main` when ready.
- Deferred: VoiceOver, public distribution/notarization (personal use selected), exact physical input-to-display latency.
