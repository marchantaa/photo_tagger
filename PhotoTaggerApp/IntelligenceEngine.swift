import Foundation
import CoreGraphics
import Vision

// MARK: - Phase 4: Intelligence Engine -------------------------------------------
//
// Read-only analysis pipeline behind a provider protocol. Nothing here writes to
// Apple Photos, uploads media, or silently adds new keywords to the user's vocabulary.
//
// Design principles:
// - Existing Photos keywords are the authoritative vocabulary. Matches always emit
//   the exact Photos spelling and casing.
// - Unmatched detections stay in `unmappedDetections` so the user can inspect them
//   without silently polluting the keyword list.
// - Every proposal carries confidence and provenance; scores below `highThreshold`
//   are marked `needsReview`.

nonisolated enum ConfidenceLevel: String, Codable, Equatable, Sendable {
    case high
    case medium
    case low

    var needsReview: Bool { self != .high }

    static func classify(_ score: Double, highThreshold: Double = 0.75, mediumThreshold: Double = 0.45) -> ConfidenceLevel {
        if score >= highThreshold { return .high }
        if score >= mediumThreshold { return .medium }
        return .low
    }
}

nonisolated struct SignalProvenance: Equatable, Codable, Sendable {
    var providerID: String
    var providerName: String
    var rawLabel: String
    var confidence: Double
    var note: String?

    init(providerID: String, providerName: String, rawLabel: String, confidence: Double, note: String? = nil) {
        self.providerID = providerID
        self.providerName = providerName
        self.rawLabel = rawLabel
        self.confidence = confidence
        self.note = note
    }
}

nonisolated struct RawDetection: Equatable, Codable, Sendable {
    var label: String
    var confidence: Double
    var note: String?
    var providerID: String?
    var providerName: String?

    init(label: String, confidence: Double, note: String? = nil, providerID: String? = nil, providerName: String? = nil) {
        self.label = label
        self.confidence = confidence
        self.note = note
        self.providerID = providerID
        self.providerName = providerName
    }
}

nonisolated struct RawRecognitionResult: Equatable, Sendable {
    var detections: [RawDetection]
    var proposedTitle: String?
    var proposedCaption: String?
    var titleConfidence: Double?
    var captionConfidence: Double?

    init(
        detections: [RawDetection] = [],
        proposedTitle: String? = nil,
        proposedCaption: String? = nil,
        titleConfidence: Double? = nil,
        captionConfidence: Double? = nil
    ) {
        self.detections = detections
        self.proposedTitle = proposedTitle
        self.proposedCaption = proposedCaption
        self.titleConfidence = titleConfidence
        self.captionConfidence = captionConfidence
    }
}

nonisolated struct KeywordProposal: Identifiable, Equatable, Codable, Sendable {
    var keyword: String
    var confidence: Double
    var level: ConfidenceLevel
    var provenance: [SignalProvenance]

    var id: String { keyword }
    var needsReview: Bool { level.needsReview }
}

nonisolated struct TextProposal: Equatable, Codable, Sendable {
    var text: String
    var confidence: Double
    var level: ConfidenceLevel
    var provenance: SignalProvenance

    var needsReview: Bool { level.needsReview }
}

nonisolated struct PhotoAnalysisProposal: Identifiable, Equatable, Codable, Sendable {
    var assetID: String
    var providerID: String
    var analyzedAt: Date
    var keywordProposals: [KeywordProposal]
    /// High-confidence or notable raw labels that did not match any existing Photos keyword.
    /// Kept separate so the app never expands the user's keyword vocabulary silently.
    var unmappedDetections: [RawDetection]
    var titleProposal: TextProposal?
    var captionProposal: TextProposal?

    var id: String { assetID }
}

nonisolated struct AnalysisInput: Sendable {
    var assetID: String
    var image: CGImage?

    init(assetID: String, image: CGImage? = nil) {
        self.assetID = assetID
        self.image = image
    }
}

nonisolated enum RecognitionError: Error, Equatable, Sendable {
    case missingImage
    case providerFailed(String)

    var message: String {
        switch self {
        case .missingImage: return "No readable image was available for analysis."
        case .providerFailed(let why): return "Analysis failed: \(why)"
        }
    }
}

// MARK: - Provider protocol -------------------------------------------------------

nonisolated protocol RecognitionProvider: Sendable {
    var id: String { get }
    var displayName: String { get }
    var runsOnDevice: Bool { get }

    func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult
}

// MARK: - Vocabulary matcher ------------------------------------------------------

nonisolated struct VocabularyMatcher: Sendable {
    var minDetectionConfidence: Double
    var highThreshold: Double
    var mediumThreshold: Double

    init(minDetectionConfidence: Double = 0.25, highThreshold: Double = 0.75, mediumThreshold: Double = 0.45) {
        self.minDetectionConfidence = minDetectionConfidence
        self.highThreshold = highThreshold
        self.mediumThreshold = mediumThreshold
    }

    struct MatchOutput: Equatable, Sendable {
        var proposals: [KeywordProposal]
        var unmapped: [RawDetection]
    }

    /// Maps raw detections onto the user's exact Photos keyword vocabulary.
    /// Checks exact keyword match, optional user-taught `aliases`, unique `" - "` segments
    /// (root, intermediate, or leaf), and multi-segment disambiguation for hierarchical tags
    /// like `"Sports - Basketball - Women's"`. Never invents new keywords.
    func match(
        detections: [RawDetection],
        vocabulary: [String],
        providerID: String,
        providerName: String,
        aliases: [String: String] = [:]
    ) -> MatchOutput {
        // Build normalized lookup tables preserving exact Photos spelling.
        var exactLookup: [String: String] = [:]
        var segmentLookup: [String: [String]] = [:]
        var normalizedAliases: [String: String] = [:]

        for (rawKey, rawValue) in aliases {
            let normKey = Self.normalize(rawKey)
            if !normKey.isEmpty {
                normalizedAliases[normKey] = rawValue
            }
        }

        for kw in vocabulary {
            let trimmed = kw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            exactLookup[Self.normalize(trimmed)] = kw

            let parts = trimmed
                .components(separatedBy: " - ")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if parts.count > 1 {
                var seenSegments = Set<String>()
                for part in parts {
                    let normPart = Self.normalize(part)
                    guard !normPart.isEmpty, seenSegments.insert(normPart).inserted else { continue }
                    segmentLookup[normPart, default: []].append(kw)
                }
            }
        }

        var merged: [String: (confidence: Double, provenance: [SignalProvenance])] = [:]
        var unmapped: [RawDetection] = []
        // Ambiguous segment hits grouped by normalized segment label, plus per-keyword segment hits.
        var ambiguousHits: [(index: Int, detection: RawDetection, norm: String, candidates: [String])] = []
        var keywordSegmentHits: [String: [String: RawDetection]] = [:]

        func recordMatch(keyword: String, detection: RawDetection, note: String?) {
            let prov = SignalProvenance(
                providerID: detection.providerID ?? providerID,
                providerName: detection.providerName ?? providerName,
                rawLabel: detection.label,
                confidence: detection.confidence,
                note: note
            )
            if var existing = merged[keyword] {
                existing.confidence = max(existing.confidence, detection.confidence)
                existing.provenance.append(prov)
                merged[keyword] = existing
            } else {
                merged[keyword] = (detection.confidence, [prov])
            }
        }

        for (idx, detection) in detections.enumerated() {
            guard detection.confidence >= minDetectionConfidence else { continue }
            let norm = Self.normalize(detection.label)
            guard !norm.isEmpty else { continue }

            if let exact = exactLookup[norm] {
                recordMatch(keyword: exact, detection: detection, note: detection.note)
            } else if let rawAliasTarget = normalizedAliases[norm],
                      let exactAliasTarget = exactLookup[Self.normalize(rawAliasTarget)] {
                let note = detection.note ?? "Mapped via custom alias “\(detection.label)” → “\(exactAliasTarget)”"
                recordMatch(keyword: exactAliasTarget, detection: detection, note: note)
            } else if let candidates = segmentLookup[norm], candidates.count == 1 {
                let target = candidates[0]
                let note = detection.note ?? "Matched segment of “\(target)”"
                recordMatch(keyword: target, detection: detection, note: note)
            } else if let candidates = segmentLookup[norm], candidates.count > 1 {
                ambiguousHits.append((idx, detection, norm, candidates))
                for kw in candidates {
                    if let existing = keywordSegmentHits[kw]?[norm], existing.confidence >= detection.confidence {
                        continue
                    }
                    keywordSegmentHits[kw, default: [:]][norm] = detection
                }
            } else {
                unmapped.append(detection)
            }
        }

        // Resolve ambiguous segment hits using multi-segment evidence:
        // If one candidate keyword matched 2+ distinct segments and strictly beats its siblings,
        // promote it and attribute every matching detection. Remaining ties stay unmapped.
        var consumedAmbiguousIndices = Set<Int>()
        for hit in ambiguousHits {
            let ranked = hit.candidates
                .map { kw -> (keyword: String, segmentCount: Int) in
                    (kw, keywordSegmentHits[kw]?.count ?? 0)
                }
                .sorted { a, b in
                    if a.segmentCount != b.segmentCount { return a.segmentCount > b.segmentCount }
                    return a.keyword.localizedCaseInsensitiveCompare(b.keyword) == .orderedAscending
                }

            guard let best = ranked.first, best.segmentCount >= 2 else { continue }
            let secondCount = ranked.count > 1 ? ranked[1].segmentCount : 0
            if best.segmentCount > secondCount {
                let matchedSegments = keywordSegmentHits[best.keyword]?.keys.sorted().joined(separator: ", ") ?? hit.norm
                let note = hit.detection.note ?? "Matched \(best.segmentCount) segments (\(matchedSegments)) of “\(best.keyword)”"
                recordMatch(keyword: best.keyword, detection: hit.detection, note: note)
                consumedAmbiguousIndices.insert(hit.index)
            }
        }

        for hit in ambiguousHits where !consumedAmbiguousIndices.contains(hit.index) {
            unmapped.append(hit.detection)
        }

        let proposals = merged.map { keyword, entry in
            KeywordProposal(
                keyword: keyword,
                confidence: entry.confidence,
                level: ConfidenceLevel.classify(entry.confidence, highThreshold: highThreshold, mediumThreshold: mediumThreshold),
                provenance: entry.provenance.sorted { $0.confidence > $1.confidence }
            )
        }
        .sorted { a, b in
            if a.confidence != b.confidence { return a.confidence > b.confidence }
            return a.keyword.localizedCaseInsensitiveCompare(b.keyword) == .orderedAscending
        }

        let sortedUnmapped = unmapped.sorted { a, b in
            if a.confidence != b.confidence { return a.confidence > b.confidence }
            return a.label.localizedCaseInsensitiveCompare(b.label) == .orderedAscending
        }

        return MatchOutput(proposals: proposals, unmapped: sortedUnmapped)
    }

    nonisolated static func normalize(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "’", with: "")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .lowercased()
    }
}

// MARK: - On-device Apple Vision provider -----------------------------------------

/// 100% on-device image classification using Apple's Vision framework.
/// No media leaves the Mac.
nonisolated struct AppleVisionProvider: RecognitionProvider {
    let id = "apple.vision.classify"
    let displayName = "Apple Vision (On-Device)"
    let runsOnDevice = true

    var maxResults: Int
    var minObservationConfidence: Float

    init(maxResults: Int = 25, minObservationConfidence: Float = 0.25) {
        self.maxResults = maxResults
        self.minObservationConfidence = minObservationConfidence
    }

    func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult {
        guard let image = input.image else { throw RecognitionError.missingImage }
        return try await Task.detached(priority: .userInitiated) {
            let request = VNClassifyImageRequest()
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                throw RecognitionError.providerFailed(error.localizedDescription)
            }
            let observations = (request.results ?? [])
                .filter { $0.confidence >= minObservationConfidence }
                .prefix(maxResults)
            let detections = observations.map { obs in
                RawDetection(
                    label: obs.identifier.replacingOccurrences(of: "_", with: " "),
                    confidence: Double(obs.confidence)
                )
            }
            return RawRecognitionResult(detections: detections)
        }.value
    }
}

// MARK: - On-device Apple Vision OCR provider -------------------------------------

/// 100% on-device text recognition using Apple's Vision framework.
/// Useful for jerseys, scoreboards, banners, signs, and event flyers.
nonisolated struct VisionOCRProvider: RecognitionProvider {
    let id = "apple.vision.ocr"
    let displayName = "Apple Vision OCR (On-Device)"
    let runsOnDevice = true

    var recognitionLevel: VNRequestTextRecognitionLevel
    var usesLanguageCorrection: Bool
    var minObservationConfidence: Float

    init(
        recognitionLevel: VNRequestTextRecognitionLevel = .accurate,
        usesLanguageCorrection: Bool = true,
        minObservationConfidence: Float = 0.3
    ) {
        self.recognitionLevel = recognitionLevel
        self.usesLanguageCorrection = usesLanguageCorrection
        self.minObservationConfidence = minObservationConfidence
    }

    func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult {
        guard let image = input.image else { throw RecognitionError.missingImage }
        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = recognitionLevel
            request.usesLanguageCorrection = usesLanguageCorrection
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                throw RecognitionError.providerFailed(error.localizedDescription)
            }
            let lines: [(text: String, confidence: Double)] = (request.results ?? []).compactMap { obs in
                guard let top = obs.topCandidates(1).first,
                      top.confidence >= minObservationConfidence else { return nil }
                return (top.string, Double(top.confidence))
            }
            return RawRecognitionResult(detections: Self.detections(from: lines))
        }.value
    }

    private nonisolated static let stopWords: Set<String> = [
        "a", "an", "and", "are", "as", "at", "be", "but", "by", "can", "could",
        "for", "from", "had", "has", "have", "he", "her", "his", "in", "is",
        "it", "its", "my", "not", "of", "on", "or", "our", "shall", "she",
        "should", "that", "the", "their", "they", "this", "to", "was", "we",
        "were", "will", "with", "would", "you", "your",
    ]

    private nonisolated static func isDigitOnly(_ token: String) -> Bool {
        !token.isEmpty && token.allSatisfy(\.isNumber)
    }

    private nonisolated static func isNoiseToken(_ token: String) -> Bool {
        let lower = token.lowercased()
        return isDigitOnly(lower) || stopWords.contains(lower)
    }

    /// Converts recognized text lines into deduplicated `RawDetection`s containing each
    /// full line, meaningful word tokens (`>= 2` chars), and meaningful 2-/3-word phrases.
    /// Digit-only and stopword-only tokens/n-grams are skipped so noisy OCR timestamps and
    /// filler words don't crowd out Apple Vision labels.
    nonisolated static func detections(from lines: [(text: String, confidence: Double)]) -> [RawDetection] {
        var best: [String: RawDetection] = [:]

        func record(_ label: String, confidence: Double, note: String?) {
            let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count >= 2 else { return }
            let norm = VocabularyMatcher.normalize(trimmed)
            guard !norm.isEmpty else { return }
            if let existing = best[norm], existing.confidence >= confidence { return }
            best[norm] = RawDetection(label: trimmed, confidence: confidence, note: note)
        }

        for line in lines {
            let trimmedLine = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedLine.isEmpty else { continue }
            record(trimmedLine, confidence: line.confidence, note: "Recognized text")

            let words = trimmedLine
                .split { !$0.isLetter && !$0.isNumber && $0 != "'" && $0 != "’" }
                .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'’")) }
                .filter { $0.count >= 2 }
            if words.count > 1 {
                for word in words where !isNoiseToken(word) {
                    record(word, confidence: line.confidence, note: "From OCR line “\(trimmedLine)”")
                }
                if words.count >= 2 {
                    for windowSize in 2...min(3, words.count) {
                        guard windowSize < words.count else { continue }
                        for start in 0...(words.count - windowSize) {
                            let slice = words[start..<(start + windowSize)]
                            guard slice.contains(where: { !isNoiseToken($0) }) else { continue }
                            let phrase = slice.joined(separator: " ")
                            record(phrase, confidence: line.confidence, note: "From OCR line “\(trimmedLine)”")
                        }
                    }
                }
            }
        }

        return best.values.sorted { a, b in
            if a.confidence != b.confidence { return a.confidence > b.confidence }
            return a.label.localizedCaseInsensitiveCompare(b.label) == .orderedAscending
        }
    }
}

// MARK: - Composite provider ------------------------------------------------------

/// Runs multiple `RecognitionProvider`s and merges their raw detections.
/// Tolerates partial failure: if at least one provider succeeds, returns its results.
nonisolated struct CompositeRecognitionProvider: RecognitionProvider {
    let id: String
    let displayName: String
    let providers: [any RecognitionProvider]

    var runsOnDevice: Bool { providers.allSatisfy(\.runsOnDevice) }

    init(
        id: String = "apple.vision.composite",
        displayName: String = "Apple Vision + OCR (On-Device)",
        providers: [any RecognitionProvider] = [AppleVisionProvider(), VisionOCRProvider()]
    ) {
        self.id = id
        self.displayName = displayName
        self.providers = providers
    }

    func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult {
        var detections: [RawDetection] = []
        var proposedTitle: String?
        var proposedCaption: String?
        var titleConfidence: Double?
        var captionConfidence: Double?
        var succeeded = 0
        var lastError: Error?

        for provider in providers {
            do {
                let result = try await provider.analyze(input, vocabulary: vocabulary)
                succeeded += 1
                detections.append(contentsOf: result.detections.map { detection in
                    var attributed = detection
                    if attributed.providerID == nil { attributed.providerID = provider.id }
                    if attributed.providerName == nil { attributed.providerName = provider.displayName }
                    return attributed
                })
                if proposedTitle == nil, let t = result.proposedTitle {
                    proposedTitle = t
                    titleConfidence = result.titleConfidence
                }
                if proposedCaption == nil, let c = result.proposedCaption {
                    proposedCaption = c
                    captionConfidence = result.captionConfidence
                }
            } catch {
                lastError = error
            }
        }

        guard succeeded > 0 else {
            throw lastError ?? RecognitionError.providerFailed("No recognition providers ran.")
        }

        return RawRecognitionResult(
            detections: detections,
            proposedTitle: proposedTitle,
            proposedCaption: proposedCaption,
            titleConfidence: titleConfidence,
            captionConfidence: captionConfidence
        )
    }
}

// MARK: - Intelligence engine coordinator -----------------------------------------

nonisolated struct IntelligenceEngine: Sendable {
    let provider: any RecognitionProvider
    let matcher: VocabularyMatcher

    init(provider: any RecognitionProvider = AppleVisionProvider(), matcher: VocabularyMatcher = VocabularyMatcher()) {
        self.provider = provider
        self.matcher = matcher
    }

    func analyze(
        _ input: AnalysisInput,
        vocabulary: [String],
        aliases: [String: String] = [:],
        now: Date = Date()
    ) async throws -> PhotoAnalysisProposal {
        let raw = try await provider.analyze(input, vocabulary: vocabulary)
        let matched = matcher.match(
            detections: raw.detections,
            vocabulary: vocabulary,
            providerID: provider.id,
            providerName: provider.displayName,
            aliases: aliases
        )

        let titleProposal = makeTextProposal(
            text: raw.proposedTitle,
            confidence: raw.titleConfidence,
            rawLabel: "title"
        )
        let captionProposal = makeTextProposal(
            text: raw.proposedCaption,
            confidence: raw.captionConfidence,
            rawLabel: "caption"
        )

        return PhotoAnalysisProposal(
            assetID: input.assetID,
            providerID: provider.id,
            analyzedAt: now,
            keywordProposals: matched.proposals,
            unmappedDetections: matched.unmapped,
            titleProposal: titleProposal,
            captionProposal: captionProposal
        )
    }

    private func makeTextProposal(text: String?, confidence: Double?, rawLabel: String) -> TextProposal? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        let score = confidence ?? 0.5
        let prov = SignalProvenance(
            providerID: provider.id,
            providerName: provider.displayName,
            rawLabel: rawLabel,
            confidence: score
        )
        return TextProposal(
            text: trimmed,
            confidence: score,
            level: ConfidenceLevel.classify(score, highThreshold: matcher.highThreshold, mediumThreshold: matcher.mediumThreshold),
            provenance: prov
        )
    }
}
