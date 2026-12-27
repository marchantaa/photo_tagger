import Testing
import Foundation
@testable import Photo_Tagger

// Every test uses its own temporary folder; nothing touches the real Application Support file.

private func tempStore() throws -> (SavedFilterStore, URL) {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("SavedFilterStoreTests-\(UUID().uuidString)", isDirectory: true)
    // Deliberately not created: save() must create its folder.
    let url = folder.appendingPathComponent(SavedFilterStore.fileName)
    return (SavedFilterStore(fileURL: url), folder)
}

private func cleanUp(_ folder: URL) {
    try? FileManager.default.removeItem(at: folder)
}

private func contents(of folder: URL) -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).sorted()
}

private let sample: [SavedFilter] = [
    SavedFilter(name: "Dogs", expression: .has("dog"),
                createdAt: Date(timeIntervalSinceReferenceDate: 812_345_678.123_456)),
    SavedFilter(name: "Family, not Mom",
                expression: .and([.has("Family"), .missing("Family - Mom")]),
                createdAt: Date(timeIntervalSinceReferenceDate: 812_000_000)),
    SavedFilter(name: "Nested “quotes” & ünïcode",
                expression: .or([.not(.and([.has("a"), .has("b")])), .and([.or([.has("c")])])]),
                createdAt: Date(timeIntervalSinceReferenceDate: 0)),
]

@Suite("SavedFilterStore")
struct SavedFilterStoreTests {
    @Test func missingFileLoadsEmptyWithoutIssue() throws {
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        let result = try store.load()
        #expect(result.filters.isEmpty)
        #expect(result.recoveredBackup == nil)
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test func saveThenLoadRoundTripsExactly() throws {
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try store.save(sample)
        let result = try store.load()
        #expect(result.filters == sample)
        #expect(result.recoveredBackup == nil)
    }

    @Test func persistsAcrossStoreInstances() throws {
        // Simulates a relaunch: a fresh store pointed at the same file sees the saved list.
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try store.save(sample)
        let relaunched = SavedFilterStore(fileURL: store.fileURL)
        #expect(try relaunched.load().filters == sample)
    }

    @Test func saveReplacesPreviousContents() throws {
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try store.save(sample)
        try store.save([sample[1]])
        #expect(try store.load().filters == [sample[1]])

        try store.save([])
        #expect(try store.load().filters.isEmpty)
    }

    @Test func saveLeavesNoTemporaryFiles() throws {
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try store.save(sample)
        try store.save(sample.reversed())
        #expect(contents(of: folder) == [SavedFilterStore.fileName])
    }

    @Test func preservesOrderAndInvalidExpressions() throws {
        // The store persists what it is given; validity is the editor's concern.
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        let drafts = [
            SavedFilter(name: "Z", expression: .and([]), createdAt: Date(timeIntervalSinceReferenceDate: 1)),
            SavedFilter(name: "A", expression: .has(""), createdAt: Date(timeIntervalSinceReferenceDate: 2)),
        ]
        try store.save(drafts)
        #expect(try store.load().filters == drafts)
    }

    @Test(arguments: [
        "not json at all",
        "{\"truncated\": [",
        "{\"filters\": []}",                                     // valid JSON, wrong shape
        "[{\"id\": \"nope\", \"name\": 1}]",                      // wrong field types
        "",                                                      // empty file
    ])
    func corruptFileIsBackedUpNotLost(_ junk: String) throws {
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let original = Data(junk.utf8)
        try original.write(to: store.fileURL)

        let result = try store.load()
        #expect(result.filters.isEmpty)
        let backup = try #require(result.recoveredBackup)

        // The original bytes survive in the backup, next to where the store lives.
        #expect(backup.deletingLastPathComponent().standardizedFileURL == folder.standardizedFileURL)
        #expect(backup.lastPathComponent.hasPrefix("SavedFilters.corrupt-"))
        #expect(backup.pathExtension == "json")
        #expect(try Data(contentsOf: backup) == original)
        #expect(!FileManager.default.fileExists(atPath: store.fileURL.path))

        // Saving afterwards writes a fresh file and leaves the backup untouched.
        try store.save(sample)
        #expect(try store.load().filters == sample)
        #expect(try Data(contentsOf: backup) == original)
    }

    @Test func repeatedCorruptionKeepsEveryBackup() throws {
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("first".utf8).write(to: store.fileURL)
        let first = try #require(try store.load().recoveredBackup)
        try Data("second".utf8).write(to: store.fileURL)
        let second = try #require(try store.load().recoveredBackup)

        #expect(first != second)
        #expect(try Data(contentsOf: first) == Data("first".utf8))
        #expect(try Data(contentsOf: second) == Data("second".utf8))
    }

    @Test func unreadableFileThrowsAndIsLeftInPlace() throws {
        // A directory where the file should be: exists, but can't be read as data.
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try FileManager.default.createDirectory(at: store.fileURL, withIntermediateDirectories: true)
        #expect(throws: SavedFilterStore.StoreError.self) { try store.load() }
        #expect(contents(of: folder) == [SavedFilterStore.fileName])
    }

    @Test func toleratesUnknownExtraFields() throws {
        // Forward compatibility: a newer build may add fields (e.g. isFavorite); older ones still load.
        let (store, folder) = try tempStore()
        defer { cleanUp(folder) }

        try store.save([sample[0]])
        var json = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: store.fileURL)) as? [[String: Any]])
        json[0]["isFavorite"] = true
        try JSONSerialization.data(withJSONObject: json).write(to: store.fileURL)

        let result = try store.load()
        #expect(result.filters == [sample[0]])
        #expect(result.recoveredBackup == nil)
    }

    @Test func defaultLocationIsApplicationSupport() throws {
        let url = try SavedFilterStore.defaultFileURL()
        #expect(url.lastPathComponent == "SavedFilters.json")
        #expect(url.path.contains("/Application Support/"))
    }
}
