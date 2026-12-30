# Phase 04 Intelligence workspace verification

## Scope

Modernized the existing read-only Intelligence workspace. The analysis providers, Photos vocabulary matching, review handoff and personalization remain in use.

- Show a larger photo preview and a compact evidence panel, stacking them at narrow widths.
- Keep preview selection local and associate evidence with the displayed asset ID.
- Identify Vision classification and OCR sources separately in matched and unmatched detections.
- Show proposal scores separately from detection confidence and retain personalization notes.
- Disable analysis until the Photos selection is valid and disable sending stale results to Review.

## Verification

- Debug unit regression passed, 214 tests in 24 suites.
- Release build succeeded.
- Added assertions for provider attribution through the composite and vocabulary matcher.
- Automated UI tests and live Photos writes were not run. The existing saved-filter location test remains excluded.

## Remaining acceptance

Isolated native QA confirmed the wide layout, preview switching, empty-match display, and forward/reverse keyboard traversal through Analyze Selection and photo preview buttons. Space activated the focused photo. Keyboard navigation was restored to its original off setting.

Synthetic analysis initially could not access prepared fixture images. The image lookup now uses the prepared selection thumbnail, and the final Debug regression (214 tests) and Release build passed.

A Debug-only isolated evidence fixture was then added to exercise populated results. Native checks at the 600- and 960-point test window presets confirmed stacked and side-by-side layouts, long keyword wrapping, expanded source details, separate detection confidence and proposal score, and unmatched OCR disclosure. The width readout measures the Tag workspace before switching to Intelligence. Synthetic evidence is explicitly labeled and the fixture launch flag is absent from Release.

The final isolated regression passed 214 tests in 24 suites and the Release build succeeded. The isolated instance was closed. VoiceOver remains deferred. Real-library recognition quality and native results on real photos remain unverified. No release installation, staging, commit or push was performed for this checkpoint.
