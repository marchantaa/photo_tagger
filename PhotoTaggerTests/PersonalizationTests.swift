import Testing
import Foundation
@testable import Photo_Tagger

private func tempPersonalizationURL() -> (URL, URL) {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("PersonalizationTests-\(UUID().uuidString)", isDirectory: true)
    return (folder.appendingPathComponent(PersonalizationStore.fileName), folder)
}

@MainActor
@Suite("PersonalizationStore")
struct PersonalizationTests {
    @Test func recordsDecisionsClampsDeltasAndPersists() throws {
        let (url, folder) = tempPersonalizationURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let store = PersonalizationStore(fileURL: url)
        store.recordDecision(rawLabel: "football", keyword: "Sports - Football", accepted: true)
        store.recordDecision(rawLabel: "Football", keyword: "Sports - Football", accepted: true)
        store.recordDecision(rawLabel: "football", keyword: "Sports - Football", accepted: true)
        store.recordDecision(rawLabel: "football", keyword: "Sports - Football", accepted: true)

        let boosted = store.adjustedConfidence(0.60, rawLabel: "football", keyword: "Sports - Football")
        #expect(abs(boosted.score - 0.80) < 0.0001) // clamped at +0.20
        #expect(boosted.note?.contains("+20% boost") == true)

        // Relaunch reads persisted state.
        let relaunched = PersonalizationStore(fileURL: url)
        relaunched.loadIfNeeded()
        #expect(relaunched.signals.count == 1)
        #expect(relaunched.signals[0].acceptedCount == 4)

        // Disabling pauses adjustments without clearing signals.
        relaunched.setEnabled(false)
        let paused = relaunched.adjustedConfidence(0.60, rawLabel: "football", keyword: "Sports - Football")
        #expect(paused.score == 0.60)
        #expect(paused.note == nil)
        #expect(relaunched.signals.count == 1)

        // Reset clears all signals.
        relaunched.reset()
        #expect(relaunched.signals.isEmpty)
    }

    @Test func resetPreservesEnabledSettingAndClearsOnlyPersonalization() throws {
        let (url, folder) = tempPersonalizationURL()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = PersonalizationStore(fileURL: url)
        for _ in 0..<5 {
            store.recordDecision(rawLabel: "label", keyword: "Keyword", accepted: false)
        }
        #expect(store.signals[0].confidenceDelta == -0.25)
        store.setAlias(rawLabel: "label", keyword: "Keyword")
        store.setEnabled(false)
        store.reset()
        let reloaded = PersonalizationStore(fileURL: url)
        reloaded.loadIfNeeded()
        #expect(!reloaded.isEnabled)
        #expect(reloaded.signals.isEmpty)
        #expect(reloaded.aliases.isEmpty)
    }

    @Test func learnsOnlyFromAppliedReviewOutcomes() {
        let store = PersonalizationStore(fileURL: nil)
        let prov = [SignalProvenance(providerID: "v", providerName: "Vision", rawLabel: "byu", confidence: 0.7)]
        let appliedItem = ReviewItem(
            assetID: "A1",
            currentKeywords: [],
            proposedKeywords: [
                KeywordDecision(keyword: "BYU", confidence: 0.7, level: .medium, decision: .accepted, provenance: prov)
            ],
            proposedTitle: "",
            titleDecision: .pending,
            proposedCaption: "",
            captionDecision: .pending,
            outcome: .pending
        )
        let skippedItem = ReviewItem(
            assetID: "A2",
            currentKeywords: [],
            proposedKeywords: [
                KeywordDecision(keyword: "BYU", confidence: 0.7, level: .medium, decision: .rejected, provenance: prov)
            ],
            proposedTitle: "",
            titleDecision: .pending,
            proposedCaption: "",
            captionDecision: .pending,
            outcome: .pending
        )

        store.recordReviewOutcomes(
            for: [appliedItem, skippedItem],
            outcomes: ["A1": .applied(added: ["BYU"]), "A2": .skipped]
        )

        #expect(store.signals.count == 1)
        #expect(store.signals[0].acceptedCount == 1)
        #expect(store.signals[0].rejectedCount == 0)
    }

    @Test func customAliasesPersistRespectEnabledFlagAndDecodeLegacyJSON() throws {
        let (url, folder) = tempPersonalizationURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let store = PersonalizationStore(fileURL: url)
        store.setAlias(rawLabel: "American_Football", keyword: "Sports - Football")
        #expect(store.aliasMap["american football"] == "Sports - Football")

        // Relaunch loads persisted aliases.
        let relaunched = PersonalizationStore(fileURL: url)
        relaunched.loadIfNeeded()
        #expect(relaunched.aliasMap["american football"] == "Sports - Football")

        // Pausing personalization hides active alias map without deleting it.
        relaunched.setEnabled(false)
        #expect(relaunched.aliasMap.isEmpty)
        #expect(relaunched.aliases.count == 1)

        // Removing clears just that alias.
        relaunched.setEnabled(true)
        relaunched.removeAlias(rawLabel: "american football")
        #expect(relaunched.aliases.isEmpty)

        // Legacy JSON without `aliases` decodes cleanly.
        let legacyJSON = #"{"isEnabled": true, "signals": []}"#
        let decoded = try JSONDecoder().decode(PersonalizationData.self, from: Data(legacyJSON.utf8))
        #expect(decoded.isEnabled)
        #expect(decoded.aliases.isEmpty)
    }
}
