# Intelligence Recognition Provider Evaluation

This note evaluates eligible recognition options for **Phase 4 — Intelligence Engine** behind the `RecognitionProvider` protocol (`PhotoTaggerApp/IntelligenceEngine.swift`), measured against Photo Tagger's privacy-first rules in [PHOTOTAGGER_EXTREME_MASTER_PLAN.md](PHOTOTAGGER_EXTREME_MASTER_PLAN.md).

## Comparison

| Option | Runs On | macOS / Hardware | Privacy | Typical Latency | Keyword Matching Quality | Title / Caption Quality | Current Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Apple Vision (`VNClassifyImageRequest`)** | On-device (Neural Engine / CPU) | Built into macOS; no download | High — no media leaves Mac | Fast (~50–150 ms/photo on Apple silicon) | Good for general objects/scenes; weak on niche/personal tags (e.g. specific teams or people) | None on its own | **Implemented** (`AppleVisionProvider`) |
| **Apple Vision OCR (`VNRecognizeTextRequest`)** | On-device | Built into macOS; no download | High — no media leaves Mac | Fast (~100–250 ms/photo) | Strong supplement for jerseys, banners, scoreboards, signs, and event flyers | Provides grounded text cues only | Recommended next add-on |
| **Core ML / Local Vision-Language (e.g. CLIP)** | On-device | Apple silicon recommended; extra model bundle (100–600+ MB) | High — no media leaves Mac | Moderate (~150–400 ms/photo after warm-up) | Best on-device semantic match to custom Photos vocabularies | Weak alone; excels at ranking tags | Candidate for custom-tag recall |
| **On-device LLM / Foundation Models** | On-device | Newer macOS & Apple silicon only; feature-gated | High — no media leaves Mac | Moderate (0.5–2 s/photo) | Good at synthesizing Vision + OCR + EXIF signals into existing keywords | Good editable short titles/captions when grounded in detected facts | Candidate for Phase 4/5 text proposals |
| **Cloud Multimodal APIs (opt-in only)** | Remote server | Any Mac with internet | Lower — uploads media outside the Mac | Variable (0.8–3+ s/photo + network) | Highest zero-shot accuracy on niche events/brands | Highest natural phrasing | **Out of scope** unless explicitly opted in |

## Architectural Recommendation

1. **Default baseline (shipped):** Keep `AppleVisionProvider` (`VNClassifyImageRequest`) as the default provider. It is zero-dependency, fast, private, and already feeds `VocabularyMatcher` with exact-spelling preservation, confidence levels, and provenance.
2. **Highest-ROI addition:** Add an optional on-device `VisionOCRProvider` (`VNRecognizeTextRequest`) combined via a composite provider so text on jerseys, scoreboards, or signs can match existing keywords (e.g., matching `"BYU"` when a banner or jersey reads `BYU`) with full provenance.
3. **Titles & captions:** Generate editable title/caption proposals only when grounded in verified signals (Vision labels, OCR text, capture date, and existing album/location metadata if approved), keeping every suggestion marked `needsReview` until accepted in **Phase 5 — Review Center**.
4. **Cloud boundary:** Keep cloud providers disabled and out of scope unless the user separately approves an explicit opt-in toggle, per-batch upload warning, and cost/privacy review.

## Privacy & Safety Constraints

- No provider may write directly to Apple Photos or mutate the Photos SQLite database.
- Raw detections that do not exist in the user's Photos keyword vocabulary remain in `unmappedDetections` and never silently expand the vocabulary.
- All proposals carry `confidence`, `level` (`high` / `medium` / `low`), and `SignalProvenance`.
