import Testing
import Foundation
@testable import Photo_Tagger

// Every test uses its own temporary folder; nothing touches the real Application Support file.

private func tempURL() -> (URL, URL) {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("SavedFilterLibraryTests-\(UUID().uuidString)", isDirectory: true)
    return (folder.appendingPathComponent(SavedFilterStore.fileName), folder)
}

@MainActor
private func loadedLibrary(_ url: URL) -> SavedFilterLibrary {
    let library = SavedFilterLibrary(store: SavedFilterStore(fileURL: url))
    library.loadIfNeeded()
    return library
}

@MainActor
@Suite("SavedFilterLibrary")
struct SavedFilterLibraryTests {
    @Test func saveNewPersistsAcrossRelaunchAndBecomesCurrent() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let library = loadedLibrary(url)
        let id = try #require(library.saveNew(name: "  Dogs  ", expression: .has("dog")))
        #expect(library.currentID == id)
        #expect(library.filters.map(\.name) == ["Dogs"])

        let relaunched = loadedLibrary(url)
        #expect(relaunched.filters == library.filters)
        #expect(relaunched.currentID == nil)
    }

    @Test func blankNameIsRejected() {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let library = loadedLibrary(url)
        #expect(library.saveNew(name: "   ", expression: .has("dog")) == nil)
        #expect(library.filters.isEmpty)
        #expect(library.lastError != nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func namesAreMadeUnique() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let library = loadedLibrary(url)
        library.saveNew(name: "New filter", expression: .has("a"))
        library.saveNew(name: "new filter", expression: .has("b"))
        let third = try #require(library.saveNew(name: "New filter", expression: .has("c")))
        #expect(library.filters.map(\.name) == ["New filter", "new filter 2", "New filter 3"])

        // Renaming to its own name is a no-op; renaming onto a taken name gets the next free suffix,
        // ignoring the filter's own current name.
        #expect(library.rename(third, to: "New filter 3"))
        #expect(library.filter(id: third)?.name == "New filter 3")
        #expect(library.rename(third, to: "New filter"))
        #expect(library.filter(id: third)?.name == "New filter 3")
        #expect(library.rename(third, to: "Other"))
        #expect(library.filter(id: third)?.name == "Other")
    }

    @Test func updateRenameDuplicateDeleteRoundTrip() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let library = loadedLibrary(url)
        let a = try #require(library.saveNew(name: "A", expression: .has("a")))
        let b = try #require(library.saveNew(name: "B", expression: .has("b")))

        #expect(library.update(a, expression: .and([.has("a"), .missing("x")])))
        #expect(library.rename(a, to: "Alpha"))
        let copy = try #require(library.duplicate(a))
        #expect(library.filters.map(\.name) == ["Alpha", "Alpha copy", "B"])
        #expect(library.filter(id: copy)?.expression == library.filter(id: a)?.expression)
        #expect(copy != a)
        #expect(library.currentID == b, "Duplicate doesn't change the loaded filter")

        #expect(library.delete(b))
        #expect(library.currentID == nil, "Deleting the loaded filter clears it")
        #expect(library.filters.map(\.name) == ["Alpha", "Alpha copy"])

        let relaunched = loadedLibrary(url)
        #expect(relaunched.filters == library.filters)
    }

    @Test func unknownIDsDoNothing() {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let library = loadedLibrary(url)
        let ghost = UUID()
        #expect(!library.update(ghost, expression: .has("a")))
        #expect(!library.rename(ghost, to: "X"))
        #expect(library.duplicate(ghost) == nil)
        #expect(!library.delete(ghost))
        library.markCurrent(ghost)
        #expect(library.currentID == nil)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func corruptFileIsKeptAndReported() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)

        let library = loadedLibrary(url)
        #expect(library.filters.isEmpty)
        let backup = try #require(library.recoveredBackup)
        #expect(try Data(contentsOf: backup) == Data("not json".utf8))
        #expect(library.canWrite, "After moving the bad file aside, saving a new list is safe")
        #expect(library.saveNew(name: "Fresh", expression: .has("a")) != nil)
        #expect(try Data(contentsOf: backup) == Data("not json".utf8))
    }

    @Test func unreadableFileDisablesWritingAndIsLeftAlone() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }
        // A directory at the file's path exists but can't be read as data.
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)

        let library = loadedLibrary(url)
        #expect(library.loadError != nil)
        #expect(!library.canWrite)
        #expect(library.saveNew(name: "X", expression: .has("a")) == nil)
        #expect(library.filters.isEmpty)
        var isDir: ObjCBool = false
        #expect(FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue)
    }

    @Test func writeFailureLeavesListUnchanged() throws {
        let (url, folder) = tempURL()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            try? FileManager.default.removeItem(at: folder)
        }
        let library = loadedLibrary(url)
        let a = try #require(library.saveNew(name: "A", expression: .has("a")))

        // Make the folder read-only so the atomic write can't create its temporary file.
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
        #expect(!library.rename(a, to: "B"))
        #expect(library.filters.map(\.name) == ["A"])
        #expect(library.lastError != nil)
    }

    @Test func loadsOnlyOnce() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }
        let library = loadedLibrary(url)
        library.saveNew(name: "A", expression: .has("a"))
        try SavedFilterStore(fileURL: url).save([])
        library.loadIfNeeded()
        #expect(library.filters.map(\.name) == ["A"])
    }

    @Test func missingStoreReportsError() {
        let library = SavedFilterLibrary(store: nil)
        library.loadIfNeeded()
        #expect(!library.canWrite)
        #expect(library.saveNew(name: "A", expression: .has("a")) == nil)
        #expect(library.lastError != nil)
    }

    @Test func recordPreviewPersistsWithoutChangingUpdatedAtAndClearsOnExpressionEdit() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let t1 = t0.addingTimeInterval(60)
        let t2 = t0.addingTimeInterval(120)
        let t3 = t0.addingTimeInterval(180)

        let library = loadedLibrary(url)
        let id = try #require(library.saveNew(name: "Dogs", expression: .has("dog"), now: t0))
        #expect(library.filter(id: id)?.updatedAt == t0)

        // Mismatched expression is ignored.
        #expect(!library.recordPreview(id, matchCount: 99, expression: .has("cat"), now: t1))
        #expect(library.filter(id: id)?.lastMatchCount == nil)

        // Normalized draft form (`.and([.has("dog")])`) matches saved `.has("dog")`.
        #expect(library.recordPreview(id, matchCount: 42, expression: .and([.has("dog")]), now: t1))
        let afterPreview = try #require(library.filter(id: id))
        #expect(afterPreview.lastMatchCount == 42)
        #expect(afterPreview.lastPreviewedAt == t1)
        #expect(afterPreview.updatedAt == t0)

        // Persists across relaunch.
        let relaunched = loadedLibrary(url)
        #expect(relaunched.filter(id: id)?.lastMatchCount == 42)
        #expect(relaunched.filter(id: id)?.lastPreviewedAt == t1)

        // Rename bumps updatedAt but keeps the cached count.
        #expect(library.rename(id, to: "All Dogs", now: t2))
        #expect(library.filter(id: id)?.updatedAt == t2)
        #expect(library.filter(id: id)?.lastMatchCount == 42)

        // Expression edit bumps updatedAt and clears the now-stale cached count.
        #expect(library.update(id, expression: .and([.has("dog"), .missing("blurry")]), now: t3))
        let afterEdit = try #require(library.filter(id: id))
        #expect(afterEdit.updatedAt == t3)
        #expect(afterEdit.lastMatchCount == nil)
        #expect(afterEdit.lastPreviewedAt == nil)
    }

    @Test func legacyJSONWithoutMetadataFieldsDecodesCleanly() throws {
        let id = UUID()
        let json = """
        [
          {
            "id": "\(id.uuidString)",
            "name": "Legacy",
            "expression": { "has": { "_0": "dog" } },
            "createdAt": 725846400
          }
        ]
        """
        let decoded = try JSONDecoder().decode([SavedFilter].self, from: Data(json.utf8))
        #expect(decoded.count == 1)
        #expect(decoded[0].updatedAt == nil)
        #expect(decoded[0].lastMatchCount == nil)
        #expect(decoded[0].lastPreviewedAt == nil)
        #expect(decoded[0].isFavorite == nil)
        #expect(decoded[0].folder == nil)
    }

    @Test func favoritesAndFoldersPersistAcrossRelaunch() throws {
        let (url, folder) = tempURL()
        defer { try? FileManager.default.removeItem(at: folder) }

        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let t1 = t0.addingTimeInterval(30)
        let t2 = t0.addingTimeInterval(60)
        let t3 = t0.addingTimeInterval(90)

        let library = loadedLibrary(url)
        let id = try #require(library.saveNew(name: "Game Day", expression: .has("football"), now: t0))
        #expect(library.recordPreview(id, matchCount: 12, expression: .has("football"), now: t0))

        #expect(library.toggleFavorite(id, now: t1))
        #expect(library.filter(id: id)?.isFavorite == true)
        #expect(library.filter(id: id)?.updatedAt == t1)
        #expect(library.filter(id: id)?.lastMatchCount == 12)

        #expect(library.setFolder(id, to: "  Sports  ", now: t2))
        #expect(library.filter(id: id)?.folder == "Sports")
        #expect(library.filter(id: id)?.updatedAt == t2)
        #expect(library.filter(id: id)?.lastMatchCount == 12)

        // Duplicate keeps folder but starts unfavorited.
        let copy = try #require(library.duplicate(id, now: t2))
        #expect(library.filter(id: copy)?.folder == "Sports")
        #expect(library.filter(id: copy)?.isFavorite == nil)

        let relaunched = loadedLibrary(url)
        #expect(relaunched.filter(id: id)?.isFavorite == true)
        #expect(relaunched.filter(id: id)?.folder == "Sports")

        // Clearing favorite and folder via blank string.
        #expect(library.toggleFavorite(id, now: t3))
        #expect(library.setFolder(id, to: "   ", now: t3))
        #expect(library.filter(id: id)?.isFavorite == nil)
        #expect(library.filter(id: id)?.folder == nil)
    }
}

@Suite("FilterExpression keywords")
struct FilterExpressionKeywordTests {
    @Test func collectsEveryKeywordOnce() {
        let e: FilterExpression = .or([.not(.and([.has("a"), .has("b")])), .and([.or([.has("a"), .has(" ")])])])
        #expect(e.keywords == ["a", "b"])
    }

    @Test func missingKeywordsAreCaseSensitiveAndSorted() {
        let e: FilterExpression = .and([.has("Zebra"), .missing("dog"), .has("apple")])
        #expect(e.missingKeywords(in: ["dog", "Apple"]) == ["apple", "Zebra"])
        #expect(e.missingKeywords(in: ["dog", "apple", "Zebra"]).isEmpty)
    }
}
