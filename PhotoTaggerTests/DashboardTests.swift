import Testing
import Foundation
@testable import Photo_Tagger

@MainActor
@Suite("DashboardSnapshot")
struct DashboardTests {
    @Test func reconcilesAllCountsAndClassifiesFailures() {
        let items = [
            ReviewItem(assetID: "A1", currentKeywords: [], proposedKeywords: [],
                       proposedTitle: "", titleDecision: .pending,
                       proposedCaption: "", captionDecision: .pending,
                       outcome: .pending),
            ReviewItem(assetID: "A2", currentKeywords: [], proposedKeywords: [],
                       proposedTitle: "", titleDecision: .pending,
                       proposedCaption: "", captionDecision: .pending,
                       outcome: .applied(added: ["BYU"])),
            ReviewItem(assetID: "A3", currentKeywords: [], proposedKeywords: [],
                       proposedTitle: "", titleDecision: .pending,
                       proposedCaption: "", captionDecision: .pending,
                       outcome: .skipped),
            ReviewItem(assetID: "A4", currentKeywords: [], proposedKeywords: [],
                       proposedTitle: "", titleDecision: .pending,
                       proposedCaption: "", captionDecision: .pending,
                       outcome: .failed("No readable image was available for analysis.")),
            ReviewItem(assetID: "A5", currentKeywords: [], proposedKeywords: [],
                       proposedTitle: "", titleDecision: .pending,
                       proposedCaption: "", captionDecision: .pending,
                       outcome: .failed("Photos got an error: busy")),
        ]

        // A6 is selected in Photos but not yet processed into the review batch.
        let snap = DashboardSnapshot.make(selectedIDs: ["A1", "A2", "A6"], reviewItems: items)

        #expect(snap.inScope == 6)
        #expect(snap.notProcessed == 1)
        #expect(snap.pendingReview == 1)
        #expect(snap.applied == 1)
        #expect(snap.skipped == 1)
        #expect(snap.failed == 2)
        #expect(snap.failures.count == 2)
        #expect(snap.failures[0].category == .unavailableMedia)
        #expect(snap.failures[1].category == .processingError)
    }

    @Test func scopeDeduplicatesAndPrioritizesVerification() {
        let item = ReviewItem(assetID: "A", currentKeywords: [], proposedKeywords: [],
                              proposedTitle: "", titleDecision: .pending,
                              proposedCaption: "", captionDecision: .pending,
                              outcome: .uncertain("Check write"))
        let snap = DashboardSnapshot.make(selectedIDs: ["A", "B", "B"], reviewItems: [item, item])
        #expect(snap.inScope == 2)
        #expect(snap.selectedCount == 2)
        #expect(snap.reviewCount == 1)
        #expect(snap.notProcessed == 1)
        #expect(snap.pendingReview == 1)
        #expect(snap.needsVerification == 1)
        #expect(snap.auditIDs == ["A", "B"])
        #expect(snap.nextAction == .review)
        #expect(DashboardSnapshot.make(selectedIDs: ["B"], reviewItems: []).nextAction == .analyze)
        #expect(DashboardSnapshot.make(selectedIDs: [], reviewItems: []).nextAction == .empty)
    }

    @Test func topKeywordsUsesObservedPositiveCountsAndStableTies() {
        let top = DashboardSnapshot.topKeywords(["Beta": 5, "Alpha": 5, "Other": 2, "Unused": 0], limit: 2)
        #expect(top.map(\.keyword) == ["Alpha", "Beta"])
        #expect(top.map(\.count) == [5, 5])
        #expect(DashboardSnapshot.topKeywords(["Alpha": 5], limit: 0).isEmpty)
    }

    @Test func retryFailedResetsOnlyFailedItemsToPending() {
        let store = ReviewBatchStore()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        store.loadProposals(
            [
                PhotoAnalysisProposal(assetID: "A1", providerID: "t", analyzedAt: now,
                                      keywordProposals: [], unmappedDetections: []),
                PhotoAnalysisProposal(assetID: "A2", providerID: "t", analyzedAt: now,
                                      keywordProposals: [], unmappedDetections: []),
            ],
            currentItems: []
        )
        store.recordOutcome(assetID: "A1", outcome: .applied(added: ["BYU"]))
        store.recordOutcome(assetID: "A2", outcome: .failed("Photos timeout"))

        let resetCount = store.retryFailed()
        #expect(resetCount == 1)
        #expect(store.appliedCount == 1)
        #expect(store.failedCount == 0)
        #expect(store.items[1].outcome == .pending)
    }
}
