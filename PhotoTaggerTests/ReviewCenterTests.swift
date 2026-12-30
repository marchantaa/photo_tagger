import Testing
import Foundation
@testable import Photo_Tagger

@MainActor
@Suite("ReviewBatchStore")
struct ReviewCenterTests {
    private func sampleProposals() -> [PhotoAnalysisProposal] {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        return [
            PhotoAnalysisProposal(
                assetID: "ASSET-1",
                providerID: "test",
                analyzedAt: now,
                keywordProposals: [
                    KeywordProposal(keyword: "BYU", confidence: 0.90, level: .high, provenance: []),
                    KeywordProposal(keyword: "Sports - Football", confidence: 0.60, level: .medium, provenance: []),
                ],
                unmappedDetections: [],
                titleProposal: TextProposal(
                    text: "Kickoff",
                    confidence: 0.7,
                    level: .medium,
                    provenance: SignalProvenance(providerID: "test", providerName: "Test", rawLabel: "title", confidence: 0.7)
                ),
                captionProposal: nil
            ),
            PhotoAnalysisProposal(
                assetID: "ASSET-2",
                providerID: "test",
                analyzedAt: now,
                keywordProposals: [
                    KeywordProposal(keyword: "Sunset", confidence: 0.85, level: .high, provenance: []),
                ],
                unmappedDetections: [],
                titleProposal: nil,
                captionProposal: nil
            ),
        ]
    }

    @Test func loadsProposalsWithHighConfidenceAcceptedAndLowPending() {
        let store = ReviewBatchStore()
        store.loadProposals(
            sampleProposals(),
            currentItems: [
                SelectedItem(id: "ASSET-1", keywords: ["Existing"]),
                SelectedItem(id: "ASSET-2", keywords: ["Sunset"]), // already has Sunset
            ]
        )

        #expect(store.totalCount == 2)
        #expect(store.readyToApplyCount == 1) // ASSET-2 already has Sunset

        let item1 = store.items[0]
        #expect(item1.proposedKeywords[0].decision == .accepted)
        #expect(item1.proposedKeywords[1].decision == .pending)
        #expect(item1.keywordsToAdd == ["BYU"])
        #expect(item1.resultingKeywords == ["Existing", "BYU"])
    }

    @Test func batchActionsSkipAndOutcomesWorkCleanly() {
        let store = ReviewBatchStore()
        store.loadProposals(
            sampleProposals(),
            currentItems: [SelectedItem(id: "ASSET-1", keywords: ["Existing"])]
        )

        store.acceptAll(assetID: "ASSET-1")
        #expect(store.items[0].keywordsToAdd == ["BYU", "Sports - Football"])

        store.skip(assetID: "ASSET-2")
        #expect(store.skippedCount == 1)
        #expect(store.buildPendingApplyChanges().count == 1)

        store.recordOutcome(assetID: "ASSET-1", outcome: .applied(added: ["BYU", "Sports - Football"]))
        #expect(store.appliedCount == 1)
        #expect(store.readyToApplyCount == 0)
        #expect(store.items[0].currentKeywords == ["Existing", "BYU", "Sports - Football"])
    }

    @Test func uncertainCardsRequireMatchingRecoveryBeforeAnotherApply() {
        let store = ReviewBatchStore()
        store.loadProposals(sampleProposals(), currentItems: [SelectedItem(id: "ASSET-1", keywords: ["Existing"])])
        store.recordOutcome(assetID: "ASSET-1", outcome: .uncertain("Timeout"))
        #expect(store.buildPendingApplyChanges().allSatisfy { $0.assetID != "ASSET-1" })
        let wrong = KeywordWriteRequest(id: "ASSET-1", before: [], after: ["BYU"])
        store.recordRecovery(KeywordWriteResult(assets: ["ASSET-1": .changed], requests: ["ASSET-1": wrong]))
        #expect(store.items[0].needsVerification)
        let right = KeywordWriteRequest(id: "ASSET-1", before: ["Existing"], after: ["Existing", "BYU"])
        store.recordRecovery(KeywordWriteResult(assets: ["ASSET-1": .changed], requests: ["ASSET-1": right]))
        #expect(store.items[0].outcome == .applied(added: ["BYU"]))
        #expect(store.items[0].currentKeywords == ["Existing", "BYU"])
    }


    @Test func confirmationMustMatchCurrentDecisions() {
        let store = ReviewBatchStore()
        store.loadProposals(sampleProposals(), currentItems: [SelectedItem(id: "ASSET-1", keywords: ["Existing"])])
        let confirmed = store.buildPendingApplyChanges()
        #expect(store.matchesPendingChanges(confirmed))
        store.setKeywordDecision(assetID: "ASSET-1", keyword: "Sports - Football", decision: .accepted)
        #expect(!store.matchesPendingChanges(confirmed))
        #expect(!store.matchesPendingChanges([]))
    }

    @Test func uncertainCardsRejectBulkAndIndividualDecisionChanges() {
        let store = ReviewBatchStore()
        store.loadProposals(sampleProposals(), currentItems: [])
        store.recordOutcome(assetID: "ASSET-1", outcome: .uncertain("Timeout"))
        let before = store.items[0].proposedKeywords
        store.acceptAll(assetID: "ASSET-1")
        store.rejectAll(assetID: "ASSET-1")
        store.skip(assetID: "ASSET-1")
        store.acceptAllHighConfidence()
        store.setKeywordDecision(assetID: "ASSET-1", keyword: "BYU", decision: .rejected)
        #expect(store.items[0].outcome == .uncertain("Timeout"))
        #expect(store.items[0].proposedKeywords == before)
        #expect(!store.items[0].hasPendingChange)
    }

}
