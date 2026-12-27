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

    init(label: String, confidence: Double, note: String? = nil) {
        self.label = label
        self.confidence = confidence
        self.note = note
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
    /// Matches either the full keyword (case-insensitive) or the leaf after `" - "`
    /// (for grouped tags like `"Sports - Football"`). Never invents new keywords.
    func match(
        detections: [RawDetection],
        vocabulary: [String],
        providerID: String,
        providerName: String
    ) -> MatchOutput {
        // Build normalized lookup tables preserving exact Photos spelling.
        var exactLookup: [String: String] = [:]
        var leafLookup: [String: [String]] = [:]

        for kw in vocabulary {
            let trimmed = kw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            exactLookup[Self.normalize(trimmed)] = kw
            if let range = trimmed.range(of: " - ", options: .backwards) {
                let leaf = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !leaf.isEmpty {
                    leafLookup[Self.normalize(leaf), default: []].append(kw)
                }
            }
        }

        var merged: [String: (confidence: Double, provenance: [SignalProvenance])] = [:]
        var unmapped: [RawDetection] = []

        for detection in detections {
            guard detection.confidence >= minDetectionConfidence else { continue }
            let norm = Self.normalize(detection.label)
            guard !norm.isEmpty else { continue }

            let targetKeyword: String?
            var matchNote = detection.note

            if let exact = exactLookup[norm] {
                targetKeyword = exact
            } else if let leaves = leafLookup[norm], leaves.count == 1 {
                targetKeyword = leaves[0]
                matchNote = matchNote ?? "Matched leaf of “\(leaves[0])”"
            } else {
                // Ambiguous leaf (multiple groups share the leaf) or not in vocabulary.
                targetKeyword = nil
            }

            guard let keyword = targetKeyword else {
                unmapped.append(detection)
                continue
            }

            let prov = SignalProvenance(
                providerID: providerID,
                providerName: providerName,
                rawLabel: detection.label,
                confidence: detection.confidence,
                note: matchNote
            )
            if var existing = merged[keyword] {
                existing.confidence = max(existing.confidence, detection.confidence)
                existing.provenance.append(prov)
                merged[keyword] = existing
            } else {
                merged[keyword] = (detection.confidence, [prov])
            }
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
        now: Date = Date()
    ) async throws -> PhotoAnalysisProposal {
        let raw = try await provider.analyze(input, vocabulary: vocabulary)
        let matched = matcher.match(
            detections: raw.detections,
            vocabulary: vocabulary,
            providerID: provider.id,
            providerName: provider.displayName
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
