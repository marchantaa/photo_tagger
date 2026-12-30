import Foundation
import Combine
import SQLite3
import Testing
@testable import Photo_Tagger

#if DEBUG
private actor RejectedAlbumProbe: PhotosScripting {
    nonisolated let isLive = true
    private(set) var calls = 0
    func run(_ source: String, timeout: Double) async -> (out: String, err: String) {
        calls += 1
        return ("", "UNEXPECTED")
    }
}

@MainActor
@Suite("Native QA infrastructure")
struct NativeQATests {
    @Test
    func pendingRecoveryFixtureIsExplicitAndReadOnly() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("NativeQA-Recovery-\(UUID().uuidString).jsonl")
        defer { try? FileManager.default.removeItem(at: url) }
        let model = TaggerModel(
            executionMode: .hostedXCTest,
            nativeQAArguments: ["Photo Tagger", "-nativeTagQA", "-qaFixture", "sixMixed", "-qaPendingRecovery"],
            nativeQARecorderFileURL: url
        )
        #expect(model.hasKeywordRecovery)
        #expect(model.unresolvedKeywordWriteCount == 1)
        let result = await model.reconcilePendingKeywordWrites()
        #expect(result.assets["SYNTHETIC-ASSET-1"] == .changed)
        #expect(!model.hasKeywordRecovery)
        #expect(model.hostedMetadataAttempts == 0)
        #expect(model.nativeQAMetadataWriteAttempts == 0)
        let events = (try? Data(contentsOf: url)) ?? Data()
        #expect(events.isEmpty)
        #expect(!NativeQALaunch(arguments: ["Photo Tagger", "-qaPendingRecovery"]).seedPendingRecovery)
    }

    @Test
    func releaseRejectsLegacyUITestLaunch() {
        let args = ["Photo Tagger", "-uiTesting", "YES"]
        #expect(AppExecutionMode.detect(arguments: args, environment: [:], isDebug: true) == .uiTest)
        #expect(AppExecutionMode.detect(arguments: args, environment: [:], isDebug: false) == .blockedTestLaunch)
        #expect(AppExecutionMode.blockedTestLaunch.isolatesPhotosServices)
    }

    @Test
    func localPreviewIsIDBackedAndNeverChangesOperationScope() async {
        let a = SelectedItem(id: "A", keywords: ["One"], filename: "A.jpg")
        let b = SelectedItem(id: "B", keywords: [], filename: "B.jpg")
        let model = TaggerModel(hostedItems: [a, b])
        await model.forceRefresh()
        #expect(model.selectionThumbnails.map(\.id) == ["A", "B"])
        #expect(model.selectionThumbnails.map(\.filename) == ["A.jpg", "B.jpg"])
        var preview = LocalSelectionPreview()
        preview.select("B", in: model.items, state: model.selectionReadState)
        #expect(preview.id == "B")
        #expect(model.items == [a, b])
        #expect(model.hostedMetadataAttempts == 0)
        preview.reconcile(items: [b, a], state: .valid)
        #expect(preview.id == "B")
        preview.reconcile(items: [a], state: .refreshing)
        #expect(preview.id == "B")
        preview.reconcile(items: [a], state: .valid)
        #expect(preview.id == nil)
        preview.select("A", in: [a], state: .invalid)
        #expect(preview.id == nil)
        preview.select("A", in: [a], state: .valid)
        preview.reconcile(items: [a], state: .incomplete)
        #expect(preview.id == "A")
        preview.reconcile(items: [], state: .invalid)
        #expect(preview.id == nil)
        #expect(model.hostedMetadataAttempts == 0)
    }

    @Test
    func selectionIdentityDisplaysChangesImmediatelyAndRetainsTransientEmptyReads() {
        var stability = SelectionIdentityStabilizer()
        let a: Set<String> = ["A"]
        let b: Set<String> = ["B"]
        let start = Date(timeIntervalSince1970: 100)
        let initial = stability.accepts(a, replacing: [])
        let changed = stability.accepts(b, replacing: a)
        let empty = stability.accepts([], replacing: b, now: start)
        let shortEmpty = stability.accepts([], replacing: b, now: start.addingTimeInterval(0.1))
        let confirmedEmpty = stability.accepts([], replacing: b, now: start.addingTimeInterval(0.3))
        #expect(initial && changed && confirmedEmpty)
        #expect(!empty && !shortEmpty)
    }

    @Test
    func selectionSnapshotReadsOptionalFilenameWithoutChangingKeywordIdentity() {
        let raw = "2\u{1E}A\u{1D}IMG_001.jpg\u{1F}Exact Name\u{1E}B\u{1D}\u{1E}"
        let snapshot = PhotosAutomation.parseSelectionSnapshot(raw)
        #expect(snapshot.state == .valid)
        #expect(snapshot.items == [
            SelectedItem(id: "A", keywords: ["Exact Name"], filename: "IMG_001.jpg"),
            SelectedItem(id: "B", keywords: [])
        ])
        #expect(PhotosAutomation.parseSelectionSnapshot("1\u{1E}A\u{1F}Legacy\u{1E}").items.first?.keywords == ["Legacy"])
    }

    @Test
    func selectionScopeDistinguishesAllReadStates() {
        #expect(SelectionScopePresentation(state: .valid, count: 3).allowsTagging)
        #expect(!SelectionScopePresentation(state: .valid, count: 0).allowsTagging)
        for state in [SelectionReadState.refreshing, .invalid, .incomplete] {
            let scope = SelectionScopePresentation(state: state, count: 3)
            #expect(!scope.allowsTagging)
            #expect(scope.title != "3 selected")
        }
    }

    @Test
    func newKeywordRejectsChangedSelectionAfterWaitingForOperationLock() async {
        let a = SelectedItem(id: "A", keywords: [])
        let b = SelectedItem(id: "B", keywords: ["New"])
        let model = TaggerModel(hostedItems: [a])
        await model.forceRefresh()
        let originalKeywords = model.extraKeywords
        var pending: Task<Bool, Never>?
        let (waiting, signal) = AsyncStream<Void>.makeStream()
        model.hostedNewKeywordWaiting = { signal.yield() }
        await model.withHostedOperationLock {
            pending = Task { await model.addNewKeyword("New", expectedIDs: ["A"]) }
            for await _ in waiting {
                model.setHostedFixtureSelection([b])
                break
            }
        }
        model.hostedNewKeywordWaiting = nil
        signal.finish()
        let result = await pending?.value
        #expect(result == false)
        #expect(model.extraKeywords == originalKeywords)
        #expect(model.hostedMetadataAttempts == 0)
        #expect(model.items == [b])
    }

    @Test
    func newKeywordWriteFailurePreservesVocabularyAndReportsFailure() async {
        let item = SelectedItem(id: "A", keywords: [])
        let model = TaggerModel(hostedItems: [item], rejectHostedWrites: true)
        await model.forceRefresh()
        let originalKeywords = model.extraKeywords
        #expect(!(await model.addNewKeyword("New", expectedIDs: ["A"])))
        #expect(model.extraKeywords == originalKeywords)
        #expect(model.hostedMetadataAttempts == 1)
        #expect(model.items == [item])
        #expect(model.status == "Synthetic metadata rejected.")
    }

    @Test
    func newKeywordMatchingSelectionAddsOnceAndCreateOnlyNeverWritesMetadata() async {
        let model = TaggerModel(hostedItems: [SelectedItem(id: "A", keywords: [])])
        await model.forceRefresh()
        #expect(await model.addNewKeyword("  New  ", expectedIDs: ["A"]))
        #expect(model.hostedMetadataAttempts == 1)
        #expect(model.state(of: "New") == .all)
        #expect(await model.addNewKeyword("New", expectedIDs: ["A"]))
        #expect(model.hostedMetadataAttempts == 1)
        #expect(model.createKeywordWithoutApplying("Vocabulary only"))
        #expect(model.hostedMetadataAttempts == 1)
        #expect(model.extraKeywords.contains("Vocabulary only"))
    }

    @Test
    func hostedStartupAndConflictContainment() {
        let markers = PhotosBoundaryAudit.markerPresence
        print("HOSTED_MARKERS configuration=\(markers.configuration) bundle=\(markers.bundle)")
        for operation in PhotosBoundaryAudit.Operation.allCases {
            print("BOUNDARY_START \(operation.rawValue) construction=\(PhotosBoundaryAudit.count(operation, .construction)) execution=\(PhotosBoundaryAudit.count(operation, .execution))")
        }
        #expect(markers.configuration || markers.bundle)
        #expect(AppExecutionMode.current == .hostedXCTest)
        let detected = AppExecutionMode.detect(
            arguments: ProcessInfo.processInfo.arguments,
            environment: ProcessInfo.processInfo.environment,
            isDebug: true
        )
        #expect(detected == .hostedXCTest)
        #expect(AppExecutionMode.detect(
            arguments: ["app", "-uiTesting", "YES", "-nativeTagQA"],
            environment: ["XCTestBundlePath": ""], isDebug: true
        ) == .hostedXCTest)
        #expect(AppExecutionMode.detect(arguments: ["app", "-unrelated"], environment: [:], isDebug: true) == .production)
        #expect(PhotosBoundaryAudit.count(.scripting, .construction) == 0)
        for operation in PhotosBoundaryAudit.Operation.allCases {
            #expect(PhotosBoundaryAudit.count(operation, .execution) == 0)
        }
    }

    @Test
    func liveGuardsRejectWithoutAccess() async {
        for operation in PhotosBoundaryAudit.Operation.allCases {
            let before = PhotosBoundaryAudit.count(operation, .rejected)
            #expect(!PhotosBoundaryAudit.permit(operation))
            #expect(PhotosBoundaryAudit.count(operation, .rejected) >= before + 1)
        }
        let result = await PhotosAutomation.runOSA("synthetic rejection")
        #expect(result.1 == "ISOLATED")
    }

    @Test
    func databaseAuditCountsActualFixtureOpensAndRejectsOtherPaths() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PhotoTaggerTests-\(UUID().uuidString)", isDirectory: true)
        let library = root.appendingPathComponent("Test.photoslibrary", isDirectory: true)
        let database = library.appendingPathComponent("database", isDirectory: true)
        try FileManager.default.createDirectory(at: database, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data().write(to: database.appendingPathComponent("Photos.sqlite"))
        let before = PhotosBoundaryAudit.count(.database, .synthetic)
        let db = try #require(PhotosLibraryReader.openDB(library.path))
        sqlite3_close(db)
        #expect(PhotosBoundaryAudit.count(.database, .synthetic) >= before + 1)
        let rejected = PhotosBoundaryAudit.count(.database, .rejected)
        #expect(PhotosLibraryReader.openDB("/nonexistent/Rejected.photoslibrary") == nil)
        #expect(PhotosBoundaryAudit.count(.database, .rejected) >= rejected + 1)
    }

    @Test
    func albumServiceRejectsLiveOperationsBeforeScripting() async {
        let probe = RejectedAlbumProbe()
        let builder = AlbumBuilder(scripting: probe)
        #expect(await builder.albumExists("Synthetic") == nil)
        if case .success = await builder.build(name: "Synthetic", uuids: ["TEST"]) {
            Issue.record("Live album build was permitted")
        }
        await builder.reveal("Synthetic")
        #expect(await probe.calls == 0)
    }

    @Test
    func hostedSyntheticOperationsAndIndependentPersistence() async {
        let before = PhotosBoundaryAudit.count(.metadata, .synthetic)
        let items = [SelectedItem(id: "TEST-A", keywords: ["BYU"])]
        let model = TaggerModel(hostedItems: items)
        let other = TaggerModel(hostedItems: items, rejectHostedWrites: true)
        await model.forceRefresh()
        await model.refreshLibrary()
        #expect(model.items == items)
        #expect(await model.albumExists("Synthetic") == false)
        await model.buildQueue(for: "BYU")
        _ = await model.openFilterWorkQueue(named: "Synthetic", filter: .has("BYU"))
        await model.createAlbum(named: "Synthetic", filter: .has("BYU"), previewedCount: 1)
        await model.toggle("New")
        #expect(model.state(of: "New") == .all)
        let change = ReviewKeywordChange(assetID: "TEST-A", before: ["BYU", "New"],
                                         after: ["BYU", "New", "Review"], added: ["Review"])
        _ = await model.applyReviewKeywords([change])
        await other.forceRefresh()
        await other.toggle("Rejected")
        #expect(other.state(of: "Rejected") == .none)
        #expect(PhotosBoundaryAudit.count(.metadata, .synthetic) >= before + 3)
        await model.addNewKeyword("Private fixture keyword")
        #expect(!other.extraKeywords.contains("Private fixture keyword"))
        #expect(PhotosBoundaryAudit.count(.album, .synthetic) > 0)
        for operation in PhotosBoundaryAudit.Operation.allCases {
            print("BOUNDARY_OPERATIONS \(operation.rawValue) synthetic=\(PhotosBoundaryAudit.count(operation, .synthetic)) rejected=\(PhotosBoundaryAudit.count(operation, .rejected)) execution=\(PhotosBoundaryAudit.count(operation, .execution))")
        }
    }

    @Test
    func backgroundPollingPreservesConfirmedSelectionAndUndoAvailability() async {
        let model = TaggerModel(hostedItems: [SelectedItem(id: "POLL", keywords: [])])
        await model.forceRefresh()
        await model.toggle("Test")
        #expect(model.canUndoKeywordOperation)
        var states: [SelectionReadState] = []
        var busyValues: [Bool] = []
        let stateSubscription = model.$selectionReadState.dropFirst().sink { states.append($0) }
        let busySubscription = model.$busy.dropFirst().sink { busyValues.append($0) }
        for _ in 0..<3 { await model.pollSelectionOnce() }
        #expect(states.isEmpty)
        #expect(busyValues.isEmpty)
        #expect(model.selectionReadState == .valid)
        #expect(model.canUndoKeywordOperation)
        withExtendedLifetime((stateSubscription, busySubscription)) {}
    }

    @Test
    func keywordTogglesKeepConfirmedSelectionAndThumbnailsStable() async {
        let model = TaggerModel(hostedItems: [
            SelectedItem(id: "A", keywords: [], filename: "A.jpg"),
            SelectedItem(id: "B", keywords: [], filename: "B.jpg")
        ])
        await model.forceRefresh()
        var states: [SelectionReadState] = []
        var thumbnails: [[String]] = []
        let stateSubscription = model.$selectionReadState.dropFirst().sink { states.append($0) }
        let thumbnailSubscription = model.$selectionThumbnails.dropFirst().sink { thumbnails.append($0.map(\.id)) }
        await model.toggle("Test")
        #expect(model.state(of: "Test") == .all)
        #expect(model.recent.first == "Test")
        await model.toggle("Test")
        #expect(model.state(of: "Test") == .none)
        #expect(states.isEmpty)
        #expect(thumbnails.isEmpty)
        #expect(model.selectionThumbnails.map(\.id) == ["A", "B"])
        withExtendedLifetime((stateSubscription, thumbnailSubscription)) {}
    }

    @Test
    func hostedPollingCanBeCancelledAfterRepeatedRefreshes() async {
        let before = PhotosBoundaryAudit.count(.selection, .synthetic)
        let model = TaggerModel(hostedItems: [SelectedItem(id: "POLL", keywords: [])])
        let task = Task { await model.pollLoop() }
        for _ in 0..<3 { await model.forceRefresh() }
        task.cancel()
        await task.value
        #expect(PhotosBoundaryAudit.count(.selection, .synthetic) >= before + 3)
    }

    @Test
    func executionModeDetectsHostedXCTestAndCanBeInjectedWithoutGlobalEnvironmentChanges() {
        let hosted = AppExecutionMode.detect(
            arguments: ["Photo Tagger"],
            environment: ["XCTestConfigurationFilePath": "/tmp/host.xctestconfiguration"],
            isDebug: true
        )
        let alternateHosted = AppExecutionMode.detect(
            arguments: ["Photo Tagger"],
            environment: ["XCTestBundlePath": ""],
            isDebug: true
        )
        let production = AppExecutionMode.detect(arguments: ["Photo Tagger"], environment: [:], isDebug: true)
        let uiTest = AppExecutionMode.detect(
            arguments: ["Photo Tagger", "-uiTesting", "YES"], environment: [:], isDebug: true
        )
        let nativeQA = AppExecutionMode.detect(
            arguments: ["Photo Tagger", "-nativeTagQA"], environment: [:], isDebug: true
        )

        #expect(hosted == .hostedXCTest)
        #expect(alternateHosted == .hostedXCTest)
        #expect(production == .production)
        #expect(!production.isolatesPhotosServices)
        #expect(uiTest == .uiTest)
        #expect(nativeQA == .nativeQA)
        #expect(hosted.isolatesPhotosServices)
    }

    @Test
    func hostedExecutionModeRoutesModelToDeterministicIsolatedServices() async {
        #expect(AppExecutionMode.current == .hostedXCTest)
        let model = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            executionMode: .hostedXCTest,
            nativeQAArguments: ["Photo Tagger"]
        )

        #expect(model.executionMode == .hostedXCTest)
        #expect(model.uiTest?.isEnabled == true)
        #expect(model.isPhotosRunning)
        await model.forceRefresh()
        await model.refreshLibrary()

        #expect(model.items.isEmpty)
        #expect(model.library != nil)
        #expect(await model.albumExists("Hosted Test Album") == false)
    }

    @Test
    func hostedFailureFixtureReturnsIsolationDiagnosticWithoutOpeningLibrary() async {
        let model = TaggerModel(
            launch: UITestLaunch(arguments: [
                "Photo Tagger", "-uiTesting", "YES", "-uiScenario", "badLibraryPath"
            ]),
            executionMode: .hostedXCTest,
            nativeQAArguments: ["Photo Tagger"]
        )

        await model.refreshLibrary()

        #expect(model.library == nil)
        #expect(model.libraryReadError == "HOSTED_XCTEST_ISOLATION:LIBRARY_ACCESS_REJECTED; scenario=badLibraryPath")
    }

    @Test
    func productionExecutionModeKeepsLiveServiceRoutingAvailable() {
        #expect(AppExecutionMode.production.isolatesPhotosServices == false)
        #expect(AppExecutionMode.uiTest.isolatesPhotosServices)
        #expect(AppExecutionMode.nativeQA.isolatesPhotosServices)
    }

    @Test
    func explicitLaunchArgumentAloneActivatesNativeQA() {
        let active = NativeQALaunch(arguments: ["Photo Tagger", "-nativeTagQA", "-qaFixture", "sixPartial"])
        let inactive = NativeQALaunch(arguments: ["Photo Tagger"])
        let releaseLikeValue = NativeQALaunch(arguments: ["Photo Tagger", "-nativeTagQA", "NO"])

        #expect(active.isEnabled)
        #expect(active.fixture == .sixPartial)
        #expect(active.outcome == .accepted)
        #expect(!inactive.isEnabled)
        #expect(releaseLikeValue.isEnabled)
    }

    @Test
    func fixturesAreDeterministicAndCoverTheRequiredCollection() {
        #expect(NativeQAFixtureKind.none.selectedItems.isEmpty)
        #expect(NativeQAFixtureKind.oneApplied.selectedItems.count == 1)
        #expect(NativeQAFixtureKind.sixMixed.selectedItems.count == 6)
        #expect(NativeQAFixtureKind.sixMixed.availableThumbnailIndexes.count == 3)
        #expect(NativeQAFixtureKind.thumbnailsUnavailable.availableThumbnailIndexes.isEmpty)
        #expect(NativeQAFixtureKind.sixApplied.selectedItems.allSatisfy { $0.keywords.count == 3 })
        #expect(NativeQAFixtureKind.sixPartial.selectedItems.filter { $0.keywords.contains("Places - Example Park") }.count == 3)
        #expect(NativeQAFixtureKind.sixUnapplied.selectedItems.allSatisfy { $0.keywords.isEmpty })
        #expect(NativeQAFixtureKind.representative139.keywordNames.count == 139)
        #expect(NativeQAFixtureKind.representative139.keywordNames == NativeQAFixtureKind.representative139.keywordNames)
        #expect(NativeQAFixtureKind.sixApplied.keywordNames.contains("Very Long Synthetic Category Name - Keyword Label to Exercise Two Line Tile Containment"))
    }

    @Test
    func recorderPreservesAttemptOutcomeOrderAndReset() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-\(UUID().uuidString).jsonl")
        defer { try? FileManager.default.removeItem(at: fileURL) }

        let recorder = try NativeQAWriteRecorder(fileURL: fileURL)
        try recorder.record(operation: "add", assetIDs: ["SYNTHETIC-ASSET-1", "SYNTHETIC-ASSET-2"],
                            keyword: "Exact Synthetic Keyword", outcome: .accepted)
        try recorder.record(operation: "remove", assetIDs: ["SYNTHETIC-ASSET-1"],
                            keyword: "Exact Synthetic Keyword", outcome: .rejected)

        #expect(recorder.events.map(\.phase) == ["attempted", "accepted", "attempted", "rejected"])
        #expect(recorder.events.map(\.sequence) == [1, 2, 3, 4])
        #expect(recorder.events[0].assetIDs == ["SYNTHETIC-ASSET-1", "SYNTHETIC-ASSET-2"])
        #expect(recorder.events[0].keyword == "Exact Synthetic Keyword")
        #expect(recorder.events[1].simulatedOutcome == "accepted")
        #expect(recorder.events[3].simulatedOutcome == "rejected")

        try recorder.reset()
        #expect(recorder.events.isEmpty)
        #expect(try String(contentsOf: fileURL, encoding: .utf8).isEmpty)
    }

    @Test
    func malformedRecorderFailsInitializationInsteadOfReplacingEvidence() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-Bad-\(UUID().uuidString).jsonl")
        try Data("not-json\n".utf8).write(to: fileURL)
        defer { try? FileManager.default.removeItem(at: fileURL) }

        #expect(throws: (any Error).self) {
            try NativeQAWriteRecorder(fileURL: fileURL)
        }
        #expect(try String(contentsOf: fileURL, encoding: .utf8) == "not-json\n")
    }

    @Test
    func qaPreferencesAndRecorderUseDistinctDomainsFromUiAndProduction() {
        #expect(NativeQALaunch.defaultsSuite == "PhotoTagger.NativeQA")
        #expect(NativeQALaunch.defaultsSuite != UITestLaunch.defaultsSuite)
        #expect(NativeQALaunch.defaultsSuite != AppAppearancePreference.uiTestSuiteName)
    }

    @Test
    func existingUiTestLaunchRemainsExplicitAndSeparate() {
        let uiTest = UITestLaunch(arguments: ["Photo Tagger", "-uiTesting", "YES"])
        let normal = UITestLaunch(arguments: ["Photo Tagger"])

        #expect(uiTest.isEnabled)
        #expect(!normal.isEnabled)
        #expect(NativeQALaunch(arguments: ["Photo Tagger", "-uiTesting", "YES"]).isEnabled == false)
    }

    @Test
    func isolatedModelRefreshAndIntentionalActivationUseSyntheticServices() async throws {
        let suiteName = "NativeQATests.Model.\(UUID().uuidString)"
        let recorderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-Model-\(UUID().uuidString).jsonl")
        defer {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: recorderURL)
        }

        let model = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            nativeQAArguments: ["Photo Tagger", "-nativeTagQA", "-qaFixture", "sixUnapplied"],
            nativeQARecorderFileURL: recorderURL,
            nativeQADefaultsSuite: suiteName
        )
        #expect(model.nativeQAReady)
        #expect(model.items.count == 6)
        #expect(model.items.allSatisfy { $0.id.hasPrefix("SYNTHETIC-ASSET-") })

        await model.forceRefresh()
        await model.refreshLibrary()
        #expect(model.items.count == 6)
        #expect(model.library?.counts.count == NativeQAFixtureKind.sixUnapplied.keywordNames.count)

        await model.toggle("Unapplied Synthetic Keyword")
        #expect(model.state(of: "Unapplied Synthetic Keyword") == .all)
        #expect(try String(contentsOf: recorderURL, encoding: .utf8).contains("SYNTHETIC-ASSET-"))
        let recordedEvents = try String(contentsOf: recorderURL, encoding: .utf8)
            .split(whereSeparator: \.isNewline)
            .map { try JSONDecoder().decode(NativeQAWriteEvent.self, from: Data($0.utf8)) }
        #expect(recordedEvents.map(\.phase) == ["attempted", "accepted"])
        #expect(recordedEvents.filter { $0.phase == "attempted" }.count == 1)
        #expect(recordedEvents[0].operation == "add")
        #expect(recordedEvents[0].keyword == "Unapplied Synthetic Keyword")

        await model.buildQueue(for: "Unapplied Synthetic Keyword")
        #expect(model.status.contains("album operations are disabled"))
        #expect(await model.albumExists("Synthetic") == nil)
    }

    @Test
    func confirmedNewKeywordSubmissionRecordsExactlyOneSyntheticOperation() async throws {
        let suiteName = "NativeQATests.NewKeyword.\(UUID().uuidString)"
        let recorderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-NewKeyword-\(UUID().uuidString).jsonl")
        defer {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: recorderURL)
        }

        let model = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            nativeQAArguments: ["Photo Tagger", "-nativeTagQA", "-qaFixture", "sixUnapplied"],
            nativeQARecorderFileURL: recorderURL,
            nativeQADefaultsSuite: suiteName
        )
        await model.addNewKeyword("")
        await model.addNewKeyword("   ")
        #expect(try String(contentsOf: recorderURL, encoding: .utf8).isEmpty)

        await model.addNewKeyword("  Confirmed Synthetic Keyword  ")
        #expect(model.state(of: "Confirmed Synthetic Keyword") == .all)
        let events = try String(contentsOf: recorderURL, encoding: .utf8)
            .split(whereSeparator: \.isNewline)
            .map { try JSONDecoder().decode(NativeQAWriteEvent.self, from: Data($0.utf8)) }
        #expect(events.map(\.phase) == ["attempted", "accepted"])
        #expect(events[0].keyword == "Confirmed Synthetic Keyword")
        #expect(events[0].assetIDs.count == 6)
    }

    @Test
    func validNewKeywordWithoutSelectionKeepsExistingLibraryOnlyBehavior() async throws {
        let suiteName = "NativeQATests.NewKeywordEmpty.\(UUID().uuidString)"
        let recorderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-NewKeywordEmpty-\(UUID().uuidString).jsonl")
        defer {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: recorderURL)
        }

        let model = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            nativeQAArguments: ["Photo Tagger", "-nativeTagQA", "-qaFixture", "none"],
            nativeQARecorderFileURL: recorderURL,
            nativeQADefaultsSuite: suiteName
        )
        await model.addNewKeyword("Created Without Selection")
        #expect(model.allKeywords.contains("Created Without Selection"))
        #expect(model.items.isEmpty)
        #expect(try String(contentsOf: recorderURL, encoding: .utf8).isEmpty)
    }

    @Test
    func recorderInitializationFailureLeavesQaActiveAndInert() async throws {
        let suiteName = "NativeQATests.Failure.\(UUID().uuidString)"
        let recorderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-Failure-\(UUID().uuidString).jsonl")
        try Data("preserve malformed recorder".utf8).write(to: recorderURL)
        defer {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: recorderURL)
        }

        let model = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            nativeQAArguments: ["Photo Tagger", "-nativeTagQA"],
            nativeQARecorderFileURL: recorderURL,
            nativeQADefaultsSuite: suiteName
        )
        #expect(!model.nativeQAReady)
        #expect(model.nativeQAError != nil)
        #expect(model.items.isEmpty)
        #expect(model.allKeywords.isEmpty)

        await model.forceRefresh()
        await model.toggle("Any Keyword")
        #expect(model.items.isEmpty)
        #expect(try String(contentsOf: recorderURL, encoding: .utf8) == "preserve malformed recorder")
    }

    @Test
    func ordinaryAndUiTestModelsKeepTheirExistingIsolationChoice() async {
        let normal = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            nativeQAArguments: ["Photo Tagger"]
        )
        #expect(normal.executionMode == .hostedXCTest)
        #expect(normal.uiTest?.isEnabled == true)
        #expect(!normal.allKeywords.isEmpty)
        #expect(normal.library == nil)

        let uiTest = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger", "-uiTesting", "YES"]),
            nativeQAArguments: ["Photo Tagger"]
        )
        #expect(uiTest.uiTest?.isEnabled == true)
        await uiTest.forceRefresh()
        await uiTest.refreshLibrary()
        #expect(uiTest.items.isEmpty)
        #expect(uiTest.library != nil)
    }

    @Test
    func fixtureSwitchRefreshesThumbnailSlotsEvenWhenItemsAreIdentical() throws {
        let suiteName = "NativeQATests.Thumbs.\(UUID().uuidString)"
        let recorderURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NativeQATests-Thumbs-\(UUID().uuidString).jsonl")
        defer {
            UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
            try? FileManager.default.removeItem(at: recorderURL)
        }
        let model = TaggerModel(
            launch: UITestLaunch(arguments: ["Photo Tagger"]),
            nativeQAArguments: ["Photo Tagger", "-nativeTagQA", "-qaFixture", "sixMixed"],
            nativeQARecorderFileURL: recorderURL,
            nativeQADefaultsSuite: suiteName
        )
        #expect(model.thumbSlots.map { $0 != nil } == [false, true, false, true, false, true])

        // sixUnapplied, sixMixed and thumbnailsUnavailable select identical items.
        model.selectNativeQAFixture(.thumbnailsUnavailable)
        #expect(model.thumbSlots.count == 6)
        #expect(model.thumbSlots.allSatisfy { $0 == nil })
        model.selectNativeQAFixture(.sixUnapplied)
        #expect(model.thumbSlots.allSatisfy { $0 != nil })
        model.selectNativeQAFixture(.none)
        #expect(model.thumbSlots.isEmpty)
        model.selectNativeQAFixture(.oneApplied)
        #expect(model.thumbSlots.count == 1 && model.thumbSlots[0] != nil)

        for fixture in NativeQAFixtureKind.allCases {
            model.selectNativeQAFixture(fixture)
            let accounting = SelectionThumbnailAccounting(
                selectedCount: model.items.count,
                slotAvailability: model.thumbSlots.map { $0 != nil }
            )
            #expect(accounting.representedCount + accounting.overflowCount == model.items.count)
        }
    }

    @Test
    func widthPresetsMatchTheRequiredListAndParseStrictly() {
        #expect(NativeQAWidthPlanner.presets == [600, 699, 700, 701, 740, 741, 809, 859, 860, 861, 900,
                                                  960, 961, 962, 1041, 1042, 1139, 1140, 1141, 1280, 1440, 1920])
        #expect(NativeQAWidthPlanner.parse("960") == 960)
        #expect(NativeQAWidthPlanner.parse(" 1042 ") == 1042)
        for bad in ["", "abc", "0", "-5", "9.5", "10001", "٣٠٠", "12 34"] {
            #expect(NativeQAWidthPlanner.parse(bad) == nil)
        }
    }

    @Test
    func widthPlanReportsRequestedVersusReachableWidth() {
        let exact = NativeQAWidthPlanner.plan(requested: 960, chrome: 0, minContentWidth: 600, maxContentWidth: 1920)
        #expect(exact.targetContentWidth == 960 && exact.limit == nil && exact.reachableWorkspaceWidth == 960)

        let withChrome = NativeQAWidthPlanner.plan(requested: 900, chrome: 12, minContentWidth: 600, maxContentWidth: 1920)
        #expect(withChrome.targetContentWidth == 912 && withChrome.reachableWorkspaceWidth == 900)

        let tooNarrow = NativeQAWidthPlanner.plan(requested: 300, chrome: 0, minContentWidth: 600, maxContentWidth: 1920)
        #expect(tooNarrow.targetContentWidth == 600 && tooNarrow.limit == .windowMinimum(600))
        #expect(tooNarrow.reachableWorkspaceWidth == 600)

        let tooWide = NativeQAWidthPlanner.plan(requested: 1920, chrome: 0, minContentWidth: 600, maxContentWidth: 1440)
        #expect(tooWide.targetContentWidth == 1440 && tooWide.limit == .displayMaximum(1440))
        #expect(tooWide.limit?.reason.contains("display") == true)

        #expect(NativeQAWidthPlanner.isAchieved(requested: 960, measured: 960.3))
        #expect(!NativeQAWidthPlanner.isAchieved(requested: 960, measured: 940))
    }

    @Test
    func everyRequiredPresetIsAchievableOnAWideDisplayAndClampedBelowMinimum() {
        for preset in NativeQAWidthPlanner.presets {
            let plan = NativeQAWidthPlanner.plan(requested: preset, chrome: 0, minContentWidth: 600, maxContentWidth: 2560)
            #expect(plan.limit == nil)
            #expect(plan.reachableWorkspaceWidth == CGFloat(preset))
        }
    }
}
#endif
