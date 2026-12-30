import Testing
import Foundation
@testable import Photo_Tagger

private nonisolated struct FakeRecognitionProvider: RecognitionProvider {
    let id = "fake.provider"
    let displayName = "Fake Provider"
    let runsOnDevice = true
    let result: RawRecognitionResult

    func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult {
        result
    }
}

@Suite("IntelligenceEngine")
struct IntelligenceEngineTests {
    @Test func matcherPreservesExactVocabularySpellingAndMatchesUniqueLeaf() {
        let matcher = VocabularyMatcher(minDetectionConfidence: 0.25, highThreshold: 0.75, mediumThreshold: 0.45)
        let vocabulary = ["Sports - Football", "BYU", "Sunset"]
        let detections = [
            RawDetection(label: "football", confidence: 0.88),
            RawDetection(label: "sunset", confidence: 0.62),
            RawDetection(label: "coffee_mug", confidence: 0.91),
            RawDetection(label: "byu", confidence: 0.10), // below minDetectionConfidence
        ]

        let output = matcher.match(
            detections: detections,
            vocabulary: vocabulary,
            providerID: "test",
            providerName: "Test Provider"
        )

        #expect(output.proposals.map(\.keyword) == ["Sports - Football", "Sunset"])
        #expect(output.proposals[0].level == .high)
        #expect(!output.proposals[0].needsReview)
        #expect(output.proposals[0].provenance[0].note?.contains("Sports - Football") == true)

        #expect(output.proposals[1].level == .medium)
        #expect(output.proposals[1].needsReview)

        #expect(output.unmapped.map(\.label) == ["coffee_mug"])
    }

    @Test func matcherKeepsAmbiguousLeafUnmapped() {
        let matcher = VocabularyMatcher()
        let vocabulary = ["People - Alex", "Pets - Alex"]
        let output = matcher.match(
            detections: [RawDetection(label: "Alex", confidence: 0.9)],
            vocabulary: vocabulary,
            providerID: "test",
            providerName: "Test"
        )
        #expect(output.proposals.isEmpty)
        #expect(output.unmapped.map(\.label) == ["Alex"])
    }

    @Test func matcherDeduplicatesAndKeepsHighestConfidence() {
        let matcher = VocabularyMatcher()
        let output = matcher.match(
            detections: [
                RawDetection(label: "football", confidence: 0.50),
                RawDetection(label: "Sports - Football", confidence: 0.82),
            ],
            vocabulary: ["Sports - Football"],
            providerID: "test",
            providerName: "Test"
        )
        #expect(output.proposals.count == 1)
        #expect(output.proposals[0].confidence == 0.82)
        #expect(output.proposals[0].level == .high)
        #expect(output.proposals[0].provenance.count == 2)
    }

    @Test func engineBuildsProposalsWithProvenanceAndOptionalText() async throws {
        let fake = FakeRecognitionProvider(result: RawRecognitionResult(
            detections: [
                RawDetection(label: "byu", confidence: 0.9),
                RawDetection(label: "stadium", confidence: 0.4),
                RawDetection(label: "unlisted_object", confidence: 0.8),
            ],
            proposedTitle: "  Night Game at LaVell Edwards  ",
            proposedCaption: "   ",
            titleConfidence: 0.65
        ))
        let engine = IntelligenceEngine(provider: fake)
        let now = Date(timeIntervalSince1970: 1_700_000_000)

        let proposal = try await engine.analyze(
            AnalysisInput(assetID: "ASSET-1"),
            vocabulary: ["BYU", "Stadium"],
            now: now
        )

        #expect(proposal.assetID == "ASSET-1")
        #expect(proposal.providerID == "fake.provider")
        #expect(proposal.analyzedAt == now)
        #expect(proposal.keywordProposals.map(\.keyword) == ["BYU", "Stadium"])
        #expect(proposal.keywordProposals[0].level == .high)
        #expect(proposal.keywordProposals[1].level == .low)
        #expect(proposal.keywordProposals[1].needsReview)
        #expect(proposal.unmappedDetections.map(\.label) == ["unlisted_object"])
        #expect(proposal.titleProposal?.text == "Night Game at LaVell Edwards")
        #expect(proposal.titleProposal?.level == .medium)
        #expect(proposal.captionProposal == nil)
    }

    @Test func visionOCRDetectionsTokenizeAndDeduplicate() {
        let detections = VisionOCRProvider.detections(from: [
            (text: "BYU COUGARS", confidence: 0.92),
            (text: "BYU", confidence: 0.70), // lower confidence than token from line 1
            (text: "A", confidence: 0.99),   // single-letter token skipped
        ])
        let byu = detections.first { VocabularyMatcher.normalize($0.label) == "byu" }
        #expect(byu?.confidence == 0.92)
        #expect(detections.contains { $0.label == "COUGARS" })
        #expect(detections.contains { $0.label == "BYU COUGARS" })
        #expect(!detections.contains { $0.label == "A" })
    }

    @Test func compositeProviderMergesResultsAndToleratesPartialFailure() async throws {
        struct FailingProvider: RecognitionProvider {
            let id = "fake.fail"
            let displayName = "Failing"
            let runsOnDevice = true
            func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult {
                throw RecognitionError.providerFailed("boom")
            }
        }

        let good = FakeRecognitionProvider(result: RawRecognitionResult(
            detections: [RawDetection(label: "BYU", confidence: 0.85)],
            proposedTitle: "Stadium Banner"
        ))
        let composite = CompositeRecognitionProvider(providers: [FailingProvider(), good])
        let result = try await composite.analyze(AnalysisInput(assetID: "ASSET-2"), vocabulary: ["BYU"])

        #expect(composite.runsOnDevice)
        #expect(result.detections.map(\.label) == ["BYU"])
        #expect(result.proposedTitle == "Stadium Banner")
        #expect(result.detections.first?.providerID == good.id)
        #expect(result.detections.first?.providerName == good.displayName)
        let matched = VocabularyMatcher().match(
            detections: result.detections, vocabulary: ["BYU"],
            providerID: composite.id, providerName: composite.displayName
        )
        #expect(matched.proposals.first?.provenance.first?.providerID == good.id)
        #expect(matched.proposals.first?.provenance.first?.confidence == 0.85)
    }

    @Test func matcherUsesCustomAliasesOnlyWhenTargetExistsInVocabulary() {
        let matcher = VocabularyMatcher()
        let vocabulary = ["Sports - Football", "BYU"]
        let aliases = [
            "american football": "Sports - Football",
            "old alias": "Deleted Keyword",
        ]
        let output = matcher.match(
            detections: [
                RawDetection(label: "american_football", confidence: 0.84),
                RawDetection(label: "old alias", confidence: 0.90),
            ],
            vocabulary: vocabulary,
            providerID: "test",
            providerName: "Test",
            aliases: aliases
        )

        #expect(output.proposals.map(\.keyword) == ["Sports - Football"])
        #expect(output.proposals[0].provenance[0].note?.contains("custom alias") == true)
        #expect(output.unmapped.map(\.label) == ["old alias"])
    }

    @Test func matcherNormalizesApostrophesAndDisambiguatesHierarchicalSegments() {
        let matcher = VocabularyMatcher()
        let vocabulary = [
            "Sports - Basketball - Women's",
            "Sports - Basketball - Men's",
            "Sports - Volleyball - Women's",
        ]
        let output = matcher.match(
            detections: [
                RawDetection(label: "basketball", confidence: 0.90),
                RawDetection(label: "womens", confidence: 0.72),
            ],
            vocabulary: vocabulary,
            providerID: "test",
            providerName: "Test"
        )

        #expect(output.proposals.map(\.keyword) == ["Sports - Basketball - Women's"])
        #expect(output.proposals[0].confidence == 0.90)
        #expect(output.proposals[0].provenance.count == 2)
        #expect(output.proposals[0].provenance[0].note?.contains("2 segments") == true)
        #expect(output.unmapped.isEmpty)
    }

    @Test func matcherMatchesUniqueIntermediateSegment() {
        let matcher = VocabularyMatcher()
        let vocabulary = ["Sports - Basketball - Varsity", "BYU"]
        let output = matcher.match(
            detections: [RawDetection(label: "basketball", confidence: 0.88)],
            vocabulary: vocabulary,
            providerID: "test",
            providerName: "Test"
        )

        #expect(output.proposals.map(\.keyword) == ["Sports - Basketball - Varsity"])
        #expect(output.proposals[0].provenance[0].note?.contains("Matched segment") == true)
        #expect(output.unmapped.isEmpty)
    }

    @Test func visionOCRDetectionsIncludeBigramsAndTrigrams() {
        let detections = VisionOCRProvider.detections(from: [
            (text: "BYU Women's Basketball Game", confidence: 0.91),
        ])
        #expect(detections.contains { $0.label == "BYU Women's" })
        #expect(detections.contains { $0.label == "Women's Basketball" })
        #expect(detections.contains { $0.label == "BYU Women's Basketball" })
    }

    @Test func visionOCRDetectionsFilterDigitAndStopwordNoise() {
        let detections = VisionOCRProvider.detections(from: [
            (text: "12/22/2026 19:11:25", confidence: 0.99),
            (text: "And His name shall be called", confidence: 0.99),
        ])
        let labels = Set(detections.map(\.label))

        // Full lines preserved verbatim
        #expect(labels.contains("12/22/2026 19:11:25"))
        #expect(labels.contains("And His name shall be called"))

        // Meaningful single tokens kept
        #expect(labels.contains("name"))
        #expect(labels.contains("called"))

        // Digit-only and stopword-only tokens/n-grams dropped
        #expect(!labels.contains("12"))
        #expect(!labels.contains("2026"))
        #expect(!labels.contains("12 22 2026"))
        #expect(!labels.contains("19 11"))
        #expect(!labels.contains("And"))
        #expect(!labels.contains("His"))
        #expect(!labels.contains("shall"))
        #expect(!labels.contains("be"))
        #expect(!labels.contains("And His"))
        #expect(!labels.contains("shall be"))
    }
}
