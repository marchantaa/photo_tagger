import Testing
import Foundation
import SQLite3
@testable import Photo_Tagger

// Runs PhotosLibraryReader against a tiny generated library. Never touches a real Photos library.

/// A throwaway `.photoslibrary`-shaped folder with just the tables the reader queries.
private struct FixtureLibrary {
    let path: String

    /// Layout (Z_PK in order, so "oldest first" follows the PK):
    ///  1 UUID-A  dog, Family
    ///  2 UUID-B  dog
    ///  3 UUID-C  (untagged)
    ///  4 UUID-D  dog                (trashed, must be ignored everywhere)
    ///  5 UUID-E  cat, Family - Mom
    ///  6 ""      dog                (empty UUID: counted, but never a sample)
    static func make() throws -> FixtureLibrary {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PhotoTaggerTests-\(UUID().uuidString)")
            .appendingPathComponent("Test.photoslibrary")
        let dbDir = root.appendingPathComponent("database")
        try FileManager.default.createDirectory(at: dbDir, withIntermediateDirectories: true)

        var db: OpaquePointer?
        guard sqlite3_open(dbDir.appendingPathComponent("Photos.sqlite").path, &db) == SQLITE_OK else {
            throw FixtureError.sqlite("open")
        }
        defer { sqlite3_close(db) }

        // The join table name and its two column suffixes mirror what `joinInfo` discovers.
        let sql = """
        CREATE TABLE ZASSET (Z_PK INTEGER PRIMARY KEY, ZUUID TEXT, ZTRASHEDSTATE INTEGER, ZDATECREATED REAL);
        CREATE TABLE ZADDITIONALASSETATTRIBUTES (Z_PK INTEGER PRIMARY KEY, ZASSET INTEGER);
        CREATE TABLE ZKEYWORD (Z_PK INTEGER PRIMARY KEY, ZTITLE TEXT);
        CREATE TABLE Z_1KEYWORDS (Z_1ASSETATTRIBUTES INTEGER, Z_52KEYWORDS INTEGER);
        INSERT INTO ZASSET VALUES (1,'UUID-A',0,100),(2,'UUID-B',0,200),(3,'UUID-C',0,300),
                                  (4,'UUID-D',1,400),(5,'UUID-E',0,500),(6,'',0,600);
        INSERT INTO ZADDITIONALASSETATTRIBUTES VALUES (1,1),(2,2),(3,3),(4,4),(5,5),(6,6);
        INSERT INTO ZKEYWORD VALUES (1,'dog'),(2,'Family'),(3,'cat'),(4,'Family - Mom');
        INSERT INTO Z_1KEYWORDS VALUES (1,1),(1,2),(2,1),(4,1),(5,3),(5,4),(6,1);
        """
        guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else { throw FixtureError.sqlite("populate") }
        return FixtureLibrary(path: root.path)
    }

    func remove() {
        // Delete the whole temp folder that holds the library.
        try? FileManager.default.removeItem(atPath: (path as NSString).deletingLastPathComponent)
    }

    enum FixtureError: Error { case sqlite(String) }
}

@Suite("previewFilter against a fixture library")
struct PreviewFilterTests {
    private func preview(_ filter: FilterExpression, limit: Int = 12) throws -> FilterPreviewResult {
        let lib = try FixtureLibrary.make()
        defer { lib.remove() }
        return PhotosLibraryReader.previewFilter(lib.path, filter, sampleLimit: limit)
    }

    private func success(_ result: FilterPreviewResult) -> FilterPreview? {
        if case .success(let p) = result { return p }
        return nil
    }

    @Test func hasCountsMatchesAndIgnoresTrashedPhotos() throws {
        let p = try #require(success(try preview(.has("dog"))))
        // A, B and the empty-UUID asset; the trashed D is excluded.
        #expect(p.matchCount == 3)
        #expect(p.totalCount == 5)
    }

    @Test func samplesAreOldestFirstAndSkipEmptyUUIDs() throws {
        let p = try #require(success(try preview(.has("dog"))))
        #expect(p.sampleIDs == ["UUID-A", "UUID-B"])
    }

    @Test func sampleLimitCapsTheList() throws {
        let p = try #require(success(try preview(.has("dog"), limit: 1)))
        #expect(p.sampleIDs == ["UUID-A"])
        #expect(p.matchCount == 3)
    }

    @Test func missingIncludesUntaggedPhotos() throws {
        let p = try #require(success(try preview(.missing("dog"))))
        // C (untagged) and E.
        #expect(p.matchCount == 2)
        #expect(p.sampleIDs == ["UUID-C", "UUID-E"])
    }

    @Test func combinedFilterUsesBooleanLogic() throws {
        let p = try #require(success(try preview(.and([.has("dog"), .missing("Family")]))))
        // B and the empty-UUID asset have dog without Family.
        #expect(p.matchCount == 2)
        #expect(p.sampleIDs == ["UUID-B"])
    }

    @Test func keywordsAreNotDuplicatedPerAsset() throws {
        // Photo A carries two keywords; it must still count once.
        let p = try #require(success(try preview(.or([.has("dog"), .has("Family")]))))
        #expect(p.matchCount == 3)
    }

    @Test func caseDiffersFromTheStoredSpelling() throws {
        let p = try #require(success(try preview(.has("Dog"))))
        #expect(p.matchCount == 0)
    }

    @Test func zeroMatchesIsASuccessNotAnError() throws {
        let result = try preview(.has("nothing-has-this"))
        let p = try #require(success(result))
        #expect(p.matchCount == 0)
        #expect(p.totalCount == 5)
        #expect(p.sampleIDs.isEmpty)
    }

    @Test func invalidFilterReturnsIssuesWithoutOpeningTheDatabase() {
        // The path doesn't exist, so reaching the database would give `.failure` instead.
        let result = PhotosLibraryReader.previewFilter("/nonexistent/lib.photoslibrary", .and([]))
        #expect(result == .invalidFilter([.emptyGroup("AND")]))
    }

    @Test func missingLibraryIsAFailureNotZeroMatches() {
        let result = PhotosLibraryReader.previewFilter("/nonexistent/lib.photoslibrary", .has("dog"))
        #expect(result == .failure(.libraryNotFound))
    }

    @Test func libraryFolderWithoutDatabaseIsUnreadable() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PhotoTaggerTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let result = PhotosLibraryReader.previewFilter(dir.path, .has("dog"))
        #expect(result == .failure(.databaseUnreadable))
    }

    @Test func unfamiliarDatabaseLayoutIsReported() throws {
        let lib = try FixtureLibrary.make()
        defer { lib.remove() }
        // Replace the database with one that has none of the expected tables.
        let dbPath = lib.path + "/database/Photos.sqlite"
        try FileManager.default.removeItem(atPath: dbPath)
        var db: OpaquePointer?
        #expect(sqlite3_open(dbPath, &db) == SQLITE_OK)
        sqlite3_exec(db, "CREATE TABLE Other (x INTEGER);", nil, nil, nil)
        sqlite3_close(db)
        let result = PhotosLibraryReader.previewFilter(lib.path, .has("dog"))
        #expect(result == .failure(.unrecognizedLayout))
    }

    @Test func everyFailureHasAUserFacingMessage() {
        let all: [FilterFailure] = [.libraryNotFound, .databaseUnreadable, .unrecognizedLayout, .queryFailed("photos")]
        #expect(all.allSatisfy { !$0.message.isEmpty })
    }

    @Test func hasCountEqualsTheLibraryKeywordCount() throws {
        let lib = try FixtureLibrary.make()
        defer { lib.remove() }
        let (snapshot, error) = PhotosLibraryReader.readLibrary(lib.path)
        let counts = try #require(snapshot?.counts, "readLibrary failed: \(error)")
        for (keyword, count) in counts {
            let p = success(PhotosLibraryReader.previewFilter(lib.path, .has(keyword)))
            #expect(p?.matchCount == count, "keyword \(keyword)")
        }
    }

    // MARK: matchingUUIDs (the fresh read used when creating an album)

    @Test func matchingUUIDsReturnsEveryMatchOldestFirstAndCountsMissingIDs() throws {
        let lib = try FixtureLibrary.make()
        defer { lib.remove() }
        guard case .success(let m) = PhotosLibraryReader.matchingUUIDs(lib.path, .has("dog")) else {
            Issue.record("expected success"); return
        }
        #expect(m.uuids == ["UUID-A", "UUID-B"])
        #expect(m.matchCount == 3)
        #expect(m.withoutID == 1)
        #expect(m.totalCount == 5)
    }

    @Test func matchingUUIDsIsNotCappedLikeThePreview() throws {
        let lib = try FixtureLibrary.make()
        defer { lib.remove() }
        guard case .success(let m) = PhotosLibraryReader.matchingUUIDs(lib.path, .missing("cat")) else {
            Issue.record("expected success"); return
        }
        #expect(m.uuids == ["UUID-A", "UUID-B", "UUID-C"])
        let preview = success(PhotosLibraryReader.previewFilter(lib.path, .missing("cat"), sampleLimit: 1))
        #expect(preview?.matchCount == m.matchCount)
    }

    @Test func matchingUUIDsReportsInvalidAndFailureLikeThePreview() {
        #expect(PhotosLibraryReader.matchingUUIDs("/nonexistent", .has(" ")) == .invalidFilter([.blankKeyword]))
        #expect(PhotosLibraryReader.matchingUUIDs("/nonexistent/Nope.photoslibrary", .has("dog"))
                == .failure(.libraryNotFound))
    }
}
