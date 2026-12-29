import Foundation
import Testing
@testable import Photo_Tagger

#if DEBUG
@MainActor
@Suite("Native QA infrastructure")
struct NativeQATests {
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

        await model.buildQueue(for: "Unapplied Synthetic Keyword")
        #expect(model.status.contains("album operations are disabled"))
        #expect(await model.albumExists("Synthetic") == nil)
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
        #expect(normal.uiTest == nil)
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
