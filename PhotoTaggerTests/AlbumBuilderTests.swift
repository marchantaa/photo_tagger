import Testing
import Foundation
@testable import Photo_Tagger

// AlbumBuilder runs against a recording fake. No AppleScript is executed and Photos is never touched.

/// Records every script and fails the ones `failWhen` matches.
private nonisolated final class FakeScripting: PhotosScripting, @unchecked Sendable {
    private let lock = NSLock()
    private var _scripts: [String] = []
    let failWhen: @Sendable (String) -> Bool
    let output: @Sendable (String) -> String

    init(failWhen: @escaping @Sendable (String) -> Bool = { _ in false },
         output: @escaping @Sendable (String) -> String = { _ in "ok" }) {
        self.failWhen = failWhen
        self.output = output
    }

    var scripts: [String] { lock.withLock { _scripts } }

    func run(_ source: String, timeout: Double) async -> (out: String, err: String) {
        lock.withLock { _scripts.append(source) }
        return failWhen(source) ? ("", "Photos got an error: test failure") : (output(source), "")
    }
}

private actor ProgressLog {
    var events: [(Int, Int)] = []
    func add(_ a: Int, _ t: Int) { events.append((a, t)) }
}

private nonisolated func isAdd(_ s: String) -> Bool { s.contains(" to add {") }

@Suite("AlbumBuilder")
struct AlbumBuilderTests {
    @Test func resetsTheAlbumThenAddsInChunks() async throws {
        let fake = FakeScripting()
        let builder = AlbumBuilder(scripting: fake, chunkSize: 2)
        let log = ProgressLog()
        let result = await builder.build(name: "Dogs", uuids: ["A", "B", "C"]) { await log.add($0, $1) }

        let r = try result.get()
        #expect(r == AlbumBuildResult(albumName: "Dogs", requested: 3, added: 3))
        #expect(r.failed == 0)

        let scripts = fake.scripts
        #expect(scripts.count == 3)
        #expect(scripts[0].contains("delete album \"Dogs\""))
        #expect(scripts[0].contains("make new album named \"Dogs\""))
        #expect(scripts[1].contains("media item id \"A/L0/001\", media item id \"B/L0/001\""))
        #expect(scripts[2].contains("media item id \"C/L0/001\""))
        let events = await log.events
        #expect(events.map { [$0.0, $0.1] } == [[2, 3], [3, 3]])
    }

    @Test func failedChunkIsRetriedOneByOneAndFailuresAreCounted() async throws {
        // Any add script naming B fails: the A+B chunk fails, A alone succeeds, B alone fails.
        let fake = FakeScripting(failWhen: { isAdd($0) && $0.contains("\"B/L0/001\"") })
        let builder = AlbumBuilder(scripting: fake, chunkSize: 2)
        let r = try await builder.build(name: "Dogs", uuids: ["A", "B", "C"]).get()

        #expect(r.requested == 3)
        #expect(r.added == 2)
        #expect(r.failed == 1)
        // reset, chunk [A,B] (fails), A, B, chunk [C]
        #expect(fake.scripts.count == 5)
    }

    @Test func albumThatCantBeMadeStopsBeforeAnyAdd() async {
        let fake = FakeScripting(failWhen: { $0.contains("make new album") })
        let builder = AlbumBuilder(scripting: fake)
        let result = await builder.build(name: "Dogs", uuids: ["A"])

        guard case .failure(let failure) = result else {
            Issue.record("expected failure"); return
        }
        #expect(failure.rawError.contains("test failure"))
        #expect(failure.message.hasPrefix("Photos error"))
        #expect(!fake.scripts.contains(where: isAdd))
    }

    @Test func albumNamesAreQuotedForAppleScript() async throws {
        let fake = FakeScripting()
        let name = #"Mom's "best" \ shots"#
        _ = try await AlbumBuilder(scripting: fake).build(name: name, uuids: ["A"]).get()
        #expect(fake.scripts[0].contains(#"album "Mom's \"best\" \\ shots""#))
    }

    @Test func emptyListMakesAnEmptyAlbumAndNoAdds() async throws {
        let fake = FakeScripting()
        let r = try await AlbumBuilder(scripting: fake).build(name: "Empty", uuids: []).get()
        #expect(r.requested == 0 && r.added == 0)
        #expect(fake.scripts.count == 1)
    }

    @Test(arguments: [("true", Optional(true)), ("false\n", Optional(false)), ("weird", nil)])
    func albumExistsParsesPhotosAnswer(raw: String, expected: Bool?) async {
        let fake = FakeScripting(output: { _ in raw })
        #expect(await AlbumBuilder(scripting: fake).albumExists("Dogs") == expected)
        // Read-only: the existence check never deletes, makes or adds.
        let script = fake.scripts[0]
        #expect(script.contains("exists album \"Dogs\""))
        #expect(!script.contains("delete") && !script.contains("make new") && !isAdd(script))
    }

    @Test func filterAlbumCreationPreservesExistingAlbums() async throws {
        let fake = FakeScripting(output: { script in
            script.contains("return (exists album") ? "false" : (script.contains("return id of createdAlbum") ? "NEW-ID" : "ok")
        })
        let result = try await AlbumBuilder(scripting: fake).createNew(name: "Dogs", uuids: ["A"]).get()
        #expect(result.added == 1)
        #expect(!fake.scripts.contains { $0.contains("delete album") })
        #expect(fake.scripts.last?.contains("to album id \"NEW-ID\"") == true)
    }

    @Test(arguments: ["true", "unknown"])
    func filterAlbumCreationStopsOnCollisionOrUnknown(answer: String) async {
        let fake = FakeScripting(output: { _ in answer })
        let result = await AlbumBuilder(scripting: fake).createNew(name: "Dogs", uuids: ["A"])
        if case .success = result { Issue.record("Expected a blocked album creation") }
        #expect(fake.scripts.count == 1)
        #expect(!fake.scripts[0].contains("make new"))
    }

    @Test func filterAlbumCreationStopsIfNameAppearsAfterPreflight() async {
        let fake = FakeScripting(output: { script in
            script.contains("return (exists album") ? "false" : "NAME_COLLISION"
        })
        let result = await AlbumBuilder(scripting: fake).createNew(name: "Dogs", uuids: ["A"])
        if case .success = result { Issue.record("A racing collision must stop creation") }
        #expect(fake.scripts.count == 2)
        #expect(!fake.scripts.contains(where: isAdd))
        #expect(!fake.scripts.contains { $0.contains("delete album") })
    }

    @Test func filterAlbumReportsPartialAddsToTheNewID() async throws {
        let fake = FakeScripting(
            failWhen: { isAdd($0) && $0.contains("B/L0/001") },
            output: { script in
                script.contains("return (exists album") ? "false" : (script.contains("return id of createdAlbum") ? "NEW-ID" : "ok")
            }
        )
        let result = try await AlbumBuilder(scripting: fake).createNew(name: "Dogs", uuids: ["A", "B"]).get()
        #expect(result.added == 1)
        #expect(result.failed == 1)
        #expect(result.createdID == "NEW-ID")
        #expect(fake.scripts.filter(isAdd).allSatisfy { $0.contains("to album id \"NEW-ID\"") })
    }

    @Test func albumExistsIsNilWhenPhotosCantBeAsked() async {
        let fake = FakeScripting(failWhen: { _ in true })
        #expect(await AlbumBuilder(scripting: fake).albumExists("Dogs") == nil)
    }
}

@Suite("Album status text")
struct AlbumStatusTests {
    @Test func cleanRunReportsOnlyTheCount() {
        let r = AlbumBuildResult(albumName: "Dogs", requested: 3, added: 3)
        #expect(AlbumStatus.filterAlbumMessage(r, previewedCount: 3, matchedNow: 3, skippedWithoutID: 0)
                == "Album “Dogs” has 3 photo(s).")
    }

    @Test func everyDifferenceIsReportedWithCounts() {
        let r = AlbumBuildResult(albumName: "Dogs", requested: 5, added: 4)
        let msg = AlbumStatus.filterAlbumMessage(r, previewedCount: 7, matchedNow: 6, skippedWithoutID: 1)
        #expect(msg.contains("has 4 photo(s)"))
        #expect(msg.contains("1 couldn't be added"))
        #expect(msg.contains("1 had no Photos ID"))
        #expect(msg.contains("7 matched then, 6 now"))
    }

    @Test func progressNamesTheAlbumAndCounts() {
        #expect(AlbumStatus.progressMessage(name: "Dogs", added: 2, total: 5) == "Creating “Dogs”… 2 of 5")
    }

    @Test func workQueueAlbumNameTrimsAndPrefixes() {
        #expect(TaggerModel.workQueueAlbumName(for: "  Football  ") == "To Tag – Football")
    }

    @MainActor
    @Test func openFilterWorkQueueBuildsAndRevealsQueueAlbum() async {
        let fake = FakeScripting(output: { $0.contains("return (exists album") ? "false" : "ok" })
        let launch = UITestLaunch(arguments: ["-uiTesting", "YES"])
        let model = TaggerModel(scripting: fake, launch: launch)

        let opened = await model.openFilterWorkQueue(named: "Football", filter: .has("Sports - Football"))
        #expect(opened)
        #expect(model.status.contains("Queue “To Tag – Football” has 2 item(s)"))
        #expect(fake.scripts.contains { $0.contains("make new album named \"To Tag – Football\"") })
        #expect(fake.scripts.contains { $0.contains("reveal") || $0.contains("To Tag – Football") })

        // Zero matches does not create an album.
        let beforeCount = fake.scripts.count
        let emptyOpened = await model.openFilterWorkQueue(named: "None", filter: .has("NoSuchKeyword"))
        #expect(!emptyOpened)
        #expect(model.status.contains("Nothing to queue"))
        #expect(fake.scripts.count == beforeCount)
    }
}
