import Foundation
import Testing
@testable import Photo_Tagger

private actor MetadataFixture: KeywordMetadataTestTransport {
    enum Behavior: Sendable {
        case normal, partial(Set<String>), interrupted(Set<String>), unreadable, divergent
    }
    var values: [String: [String]]
    var behavior: Behavior = .normal
    var hide = false
    private(set) var writes: [[KeywordWriteRequest]] = []

    init(_ values: [String: [String]]) { self.values = values }
    func configure(_ behavior: Behavior) { self.behavior = behavior; hide = false }
    func external(_ id: String, _ keywords: [String]) { values[id] = keywords }
    func read(_ ids: [String]) async -> [String: [String]] {
        guard !hide else { return [:] }
        return values.filter { ids.contains($0.key) }
    }
    func write(_ requests: [KeywordWriteRequest]) async -> String? {
        writes.append(requests)
        for request in requests {
            switch behavior {
            case .partial(let ids), .interrupted(let ids):
                if ids.contains(request.id) { values[request.id] = request.after }
            case .divergent: values[request.id] = ["External"]
            default: values[request.id] = request.after
            }
        }
        if case .unreadable = behavior { hide = true }
        if case .interrupted = behavior { return "TIMEOUT" }
        return nil
    }
}

@MainActor
@Suite("Verified keyword writes")
struct KeywordWriteReconciliationTests {
    private func change(_ id: String, _ before: [String] = []) -> ReviewKeywordChange {
        ReviewKeywordChange(assetID: id, before: before, after: before + ["New"], added: ["New"])
    }
    private func model(_ transport: MetadataFixture) -> TaggerModel {
        TaggerModel(hostedItems: [], keywordTestTransport: transport)
    }

    @Test func fullSuccessAndUndoUseExactIDsAndOriginalKeywords() async {
        let fixture = MetadataFixture(["A": ["Old"], "B": []])
        let model = model(fixture)
        let outcomes = await model.applyReviewKeywords([change("A", ["Old"]), change("B")])
        #expect(outcomes["A"] == .applied(added: ["New"]))
        #expect(model.undoStack.count == 1)
        model.setHostedFixtureSelection([SelectedItem(id: "OTHER", keywords: [])])
        await model.undo()
        #expect(await fixture.read(["A", "B"]) == ["A": ["Old"], "B": []])
        #expect(model.undoStack.isEmpty)
        #expect(await fixture.writes.count == 2)
        #expect(model.items.map(\.id) == ["OTHER"])
    }

    @Test func partialWriteOnlyRecordsVerifiedChanges() async {
        let fixture = MetadataFixture(["A": [], "B": []])
        await fixture.configure(.partial(["A"]))
        let model = model(fixture)
        let outcomes = await model.applyReviewKeywords([change("A"), change("B")])
        #expect(outcomes["A"] == .applied(added: ["New"]))
        if case .failed = outcomes["B"] {} else { Issue.record("B must not be reported applied") }
        #expect(model.undoStack.last?.previous.map(\.0) == ["A"])
        #expect(model.unresolvedKeywordWriteCount == 0)
    }

    @Test func timeoutBlocksResubmissionUntilExplicitReadOnlyReconciliation() async {
        let fixture = MetadataFixture(["A": [], "B": []])
        await fixture.configure(.interrupted(["A"]))
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A"), change("B")])
        #expect(model.undoStack.isEmpty)
        #expect(model.unresolvedKeywordWriteCount == 2)
        _ = await model.applyReviewKeywords([change("A"), change("B")])
        #expect(await fixture.writes.count == 1)
        let result = await model.reconcilePendingKeywordWrites()
        #expect(result.assets["A"] == .changed)
        #expect(result.assets["B"] == .unchanged)
        #expect(await fixture.writes.count == 1)
        #expect(model.unresolvedKeywordWriteCount == 0)
        #expect(model.undoStack.last?.previous.map(\.0) == ["A"])
    }

    @Test func unreadableAndConflictingResultsStayBlocked() async {
        let fixture = MetadataFixture(["A": []])
        await fixture.configure(.unreadable)
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A")])
        #expect(model.unresolvedKeywordWriteCount == 1)
        await fixture.configure(.normal)
        await fixture.external("A", ["External"])
        let result = await model.reconcilePendingKeywordWrites()
        #expect(result.assets["A"] == .uncertain)
        #expect(model.unresolvedKeywordWriteCount == 1)
        _ = await model.applyReviewKeywords([change("A", ["External"])])
        #expect(await fixture.writes.count == 1)
    }

    @Test func staleReviewAndExternalUndoConflictNeverOverwrite() async {
        let fixture = MetadataFixture(["A": ["External"], "B": []])
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A"), change("B")])
        #expect(await fixture.read(["A"]) == ["A": ["External"]])
        #expect(model.undoStack.last?.previous.map(\.0) == ["B"])
        await fixture.external("B", ["New", "External"])
        await model.undo()
        #expect(await fixture.writes.count == 1)
        #expect(model.undoStack.last?.previous.map(\.0) == ["B"])
        #expect(await fixture.read(["B"]) == ["B": ["New", "External"]])
    }

    @Test func partialUndoRetainsOnlyUnrestoredAssets() async {
        let fixture = MetadataFixture(["A": [], "B": []])
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A"), change("B")])
        await fixture.configure(.partial(["A"]))
        await model.undo()
        #expect(model.undoStack.last?.previous.map(\.0) == ["B"])
        #expect(await fixture.read(["A", "B"]) == ["A": [], "B": ["New"]])
        await fixture.configure(.normal)
        await model.undo()
        #expect(model.undoStack.isEmpty)
    }

    @Test func interruptedUndoRetainsHistoryUntilReadOnlyReconciliation() async {
        let fixture = MetadataFixture(["A": []])
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A")])
        await fixture.configure(.interrupted(["A"]))
        await model.undo()
        #expect(model.undoStack.count == 1)
        #expect(model.unresolvedKeywordWriteCount == 1)
        let result = await model.reconcilePendingKeywordWrites()
        #expect(result.assets["A"] == .changed)
        #expect(model.undoStack.isEmpty)
        #expect(await fixture.writes.count == 2)
    }

    @Test func divergentWriteNeverCreatesUndo() async {
        let fixture = MetadataFixture(["A": []])
        await fixture.configure(.divergent)
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A")])
        #expect(model.undoStack.isEmpty)
        #expect(model.unresolvedKeywordWriteCount == 1)
    }

    @Test func readParserRejectsTruncationAndDuplicateIDs() {
        let rs = "\u{1E}", us = "\u{1F}"
        let raw = "READ_FINISHED\(rs)A\(us)One\(rs)A\(us)Two\(rs)B\(rs)"
        #expect(PhotosKeywordMetadata.parseRead(raw, requested: ["A", "B"]) == ["B": []])
        #expect(PhotosKeywordMetadata.parseRead("READ_FINISHED\(rs)A", requested: ["A"]).isEmpty)
    }

    @Test func keywordOrderIsNotAConflict() {
        let request = KeywordWriteRequest(id: "A", before: ["One", "Two"], after: ["Three"])
        #expect(KeywordReconciliation.preflight(request, observed: ["Two", "One"]) == nil)
        #expect(KeywordReconciliation.verify(request, observed: ["Three"], interrupted: false) == .changed)
    }

    @Test func journalSurvivesModelRecreationAndDoesNotResubmit() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("journal.json")
        let fixture = MetadataFixture(["A": []])
        await fixture.configure(.interrupted(["A"]))
        let first = TaggerModel(hostedItems: [], keywordTestTransport: fixture, keywordTestJournalURL: url)
        _ = await first.applyReviewKeywords([change("A")])
        #expect(FileManager.default.fileExists(atPath: url.path))
        let second = TaggerModel(hostedItems: [], keywordTestTransport: fixture, keywordTestJournalURL: url)
        _ = await second.applyReviewKeywords([change("A")])
        #expect(await fixture.writes.count == 1)
        let result = await second.reconcilePendingKeywordWrites()
        #expect(result.assets["A"] == .changed)
        #expect(second.undoStack.count == 1)
        #expect(await fixture.writes.count == 1)
    }

    @Test func corruptJournalFailsClosed() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("journal.json")
        try Data("corrupt".utf8).write(to: url)
        let fixture = MetadataFixture(["A": []])
        let model = TaggerModel(hostedItems: [], keywordTestTransport: fixture, keywordTestJournalURL: url)
        _ = await model.applyReviewKeywords([change("A")])
        #expect(await fixture.writes.isEmpty)
        #expect(try String(contentsOf: url, encoding: .utf8) == "corrupt")
    }

    @Test func targetedReadScriptContainsQuotedExactIDs() {
        let script = PhotosKeywordMetadata.readScript(["A", "B\"C"])
        #expect(script.contains("{\"A\", \"B\\\"C\"}"))
        #expect(script.contains("keywords of media item id theID"))
        #expect(!script.contains("set keywords of"))
        #expect(!script.contains("selection"))
    }


    @Test func partialTagFeedbackUsesVerifiedUndoCount() async {
        let fixture = MetadataFixture(["A": [], "B": []])
        await fixture.configure(.partial(["A"]))
        let model = TaggerModel(hostedItems: [SelectedItem(id: "A", keywords: []),
                                              SelectedItem(id: "B", keywords: [])],
                                keywordTestTransport: fixture)
        await model.forceRefresh()
        #expect(!model.canUndoKeywordOperation)
        await model.toggle("New")
        #expect(model.undoStack.last?.label == "Added “New” on 1")
        #expect(model.canUndoKeywordOperation)
        #expect(model.keywordFeedback?.count(.changed) == 1)
        #expect(model.keywordFeedback?.count(.unchanged) == 1)
        #expect(model.keywordFeedback?.needsAttention == true)
        model.dismissKeywordFeedback()
        #expect(model.keywordFeedback == nil)
        #expect(model.canUndoKeywordOperation)
        await fixture.configure(.normal)
        await model.undo()
        #expect(!model.canUndoKeywordOperation)
        #expect(model.keywordFeedback?.operation == .undo)
    }

    @Test func recoveryFeedbackDoesNotWriteAgain() async {
        let fixture = MetadataFixture(["A": []])
        await fixture.configure(.interrupted(["A"]))
        let model = model(fixture)
        _ = await model.applyReviewKeywords([change("A")])
        #expect(model.hasKeywordRecovery)
        let result = await model.reconcilePendingKeywordWrites()
        #expect(result.assets["A"] == .changed)
        #expect(!model.hasKeywordRecovery)
        #expect(model.lastRecoveryFeedback?.result.requests["A"]?.after == ["New"])
        #expect(model.keywordFeedback?.operation == .recovery)
        #expect(await fixture.writes.count == 1)
    }

    @Test func readBatchDiagnosticsPreserveFailureAndMissingCounts() {
        let failure = PhotosKeywordMetadata.parseBatch(out: "", error: "TIMEOUT", ids: ["A"], index: 2)
        #expect(failure.values.isEmpty)
        #expect(failure.diagnostics == ["Photos read batch 2: TIMEOUT"])
        let missing = PhotosKeywordMetadata.parseBatch(out: "READ_FINISHED\u{1E}A\u{1E}",
                                                        error: "", ids: ["A", "B"], index: 1)
        #expect(missing.values["A"] == [])
        #expect(missing.values["B"] == nil)
        #expect(!missing.diagnostics.isEmpty)
    }

    @Test func librarySnapshotAppliesVerifiedWriteDeltasAndUndo() {
        let initial = LibrarySnapshot(
            counts: ["BYU": 10, "Sports - Football": 5, "PhotoTaggerOSATest": 0],
            onlyCounts: ["BYU": 4, "Sports - Football": 1]
        )
        var applyResult = KeywordWriteResult()
        applyResult.assets = ["A": .changed, "B": .alreadyDesired, "C": .uncertain]
        applyResult.requests = [
            "A": KeywordWriteRequest(id: "A", before: ["BYU"], after: ["BYU", "PhotoTaggerOSATest"]),
            "B": KeywordWriteRequest(id: "B", before: [], after: ["Sports - Football"]),
            "C": KeywordWriteRequest(id: "C", before: [], after: ["Sports - Football"]),
        ]
        let afterApply = initial.applyingVerifiedWrites(applyResult)
        #expect(afterApply.counts["PhotoTaggerOSATest"] == 1)
        #expect(afterApply.counts["BYU"] == 10)
        #expect(afterApply.counts["Sports - Football"] == 5)
        #expect(afterApply.onlyCounts["BYU"] == 3)

        var undoResult = KeywordWriteResult()
        undoResult.assets = ["A": .changed]
        undoResult.requests = [
            "A": KeywordWriteRequest(id: "A", before: ["BYU", "PhotoTaggerOSATest"], after: ["BYU"]),
        ]
        let afterUndo = afterApply.applyingVerifiedWrites(undoResult)
        #expect(afterUndo == initial)
    }

}
