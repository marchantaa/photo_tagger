import Foundation
import SQLite3

// Read-only queries against the Photos library database.
nonisolated enum PhotosLibraryReader {
    /// Existing unit tests create SQLite fixtures in uniquely named temporary folders.
    /// Resolve symlinks before accepting those paths as synthetic.
    private static func permitLibrary(_ lib: String) -> Bool {
        if !AppExecutionMode.current.isolatesPhotosServices { return true }
        #if DEBUG
        let root = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().standardizedFileURL
        let url = URL(fileURLWithPath: lib).resolvingSymlinksInPath().standardizedFileURL
        let relative = url.path.hasPrefix(root.path + "/")
            ? String(url.path.dropFirst(root.path.count + 1)) : ""
        let parts = relative.split(separator: "/").map(String.init)
        let validRoot = parts.first.map {
            $0.hasPrefix("PhotoTaggerTests-") && UUID(uuidString: String($0.dropFirst("PhotoTaggerTests-".count))) != nil
        } ?? false
        let validShape = parts.count == 1 || (parts.count == 2 && parts[1] == "Test.photoslibrary")
        let db = url.appendingPathComponent("database/Photos.sqlite")
        if validRoot && validShape && db.resolvingSymlinksInPath().standardizedFileURL == db.standardizedFileURL {
            return true
        }
        #endif
        PhotosBoundaryAudit.record(.database, .rejected)
        return false
    }

    // MARK: SQLite helpers (run off the main thread)

    static func openDB(_ lib: String) -> OpaquePointer? {
        guard permitLibrary(lib) else { return nil }
        let path = lib + "/database/Photos.sqlite"
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        // Count the actual SQLite open call, including calls that return an error.
        PhotosBoundaryAudit.record(.database, AppExecutionMode.current.isolatesPhotosServices ? .synthetic : .execution)
        var db: OpaquePointer?
        if sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) != SQLITE_OK {
            if db != nil { sqlite3_close(db) }
            return nil
        }
        sqlite3_busy_timeout(db, 5000)
        return db
    }

    private static func rows(_ db: OpaquePointer, _ sql: String, _ binds: [String] = []) -> [[String]] {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (i, b) in binds.enumerated() { sqlite3_bind_text(stmt, Int32(i + 1), b, -1, transient) }
        var out: [[String]] = []
        let n = sqlite3_column_count(stmt)
        while sqlite3_step(stmt) == SQLITE_ROW {
            var r: [String] = []
            for c in 0..<n {
                if let t = sqlite3_column_text(stmt, c) { r.append(String(cString: t)) } else { r.append("") }
            }
            out.append(r)
        }
        return out
    }

    /// Like `rows`, but returns nil when the statement can't be prepared or stepping fails,
    /// so callers can tell a failed query from one that legitimately returned no rows.
    private static func checkedRows(_ db: OpaquePointer, _ sql: String) -> [[String]]? {
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
        defer { sqlite3_finalize(stmt) }
        var out: [[String]] = []
        let n = sqlite3_column_count(stmt)
        var rc = sqlite3_step(stmt)
        while rc == SQLITE_ROW {
            var r: [String] = []
            for c in 0..<n {
                if let t = sqlite3_column_text(stmt, c) { r.append(String(cString: t)) } else { r.append("") }
            }
            out.append(r)
            rc = sqlite3_step(stmt)
        }
        return rc == SQLITE_DONE ? out : nil
    }

    /// Finds the asset↔keyword join table (its name differs between macOS versions).
    private static func joinInfo(_ db: OpaquePointer) -> (table: String, assetCol: String, kwCol: String)? {
        let tables = rows(db, "SELECT name FROM sqlite_master WHERE type='table' AND name LIKE 'Z!_%KEYWORDS' ESCAPE '!'")
        for t in tables.compactMap({ $0.first }) {
            let cols = rows(db, "PRAGMA table_info(\(t))").compactMap { $0.count > 1 ? $0[1] : nil }
            if let a = cols.first(where: { $0.hasSuffix("ASSETATTRIBUTES") }),
               let k = cols.first(where: { $0.hasSuffix("KEYWORDS") }) {
                return (t, a, k)
            }
        }
        return nil
    }

    static func readLibrary(_ lib: String) -> (LibrarySnapshot?, String) {
        guard let db = openDB(lib) else { return (nil, "can't open database") }
        defer { sqlite3_close(db) }
        guard let j = joinInfo(db) else { return (nil, "unrecognized database layout") }

        var counts: [String: Int] = [:]
        let countSQL = """
        SELECT k.ZTITLE, COUNT(DISTINCT a.Z_PK) FROM ZKEYWORD k
        LEFT JOIN \(j.table) j ON j.\(j.kwCol) = k.Z_PK
        LEFT JOIN ZADDITIONALASSETATTRIBUTES aa ON aa.Z_PK = j.\(j.assetCol)
        LEFT JOIN ZASSET a ON a.Z_PK = aa.ZASSET AND a.ZTRASHEDSTATE = 0
        GROUP BY k.Z_PK
        """
        for r in rows(db, countSQL) where r.count == 2 && !r[0].isEmpty {
            counts[r[0]] = Int(r[1]) ?? 0
        }
        if counts.isEmpty { return (nil, "no keywords found") }

        var onlyCounts: [String: Int] = [:]
        let onlySQL = """
        SELECT t, COUNT(*) FROM (
            SELECT MAX(k.ZTITLE) AS t FROM ZASSET a
            JOIN ZADDITIONALASSETATTRIBUTES aa ON aa.ZASSET = a.Z_PK
            JOIN \(j.table) j ON j.\(j.assetCol) = aa.Z_PK
            JOIN ZKEYWORD k ON k.Z_PK = j.\(j.kwCol)
            WHERE a.ZTRASHEDSTATE = 0
            GROUP BY a.Z_PK HAVING COUNT(*) = 1
        ) GROUP BY t
        """
        for r in rows(db, onlySQL) where r.count == 2 { onlyCounts[r[0]] = Int(r[1]) ?? 0 }

        return (LibrarySnapshot(counts: counts, onlyCounts: onlyCounts), "")
    }

    /// Evaluates a smart filter over every non-trashed photo (including untagged ones).
    /// Read-only. Returns `.invalidFilter` or `.failure` instead of a preview when it can't run,
    /// so a real zero-match result (`.success` with `matchCount == 0`) is unambiguous.
    static func previewFilter(_ lib: String, _ filter: FilterExpression, sampleLimit: Int = 12) -> FilterPreviewResult {
        switch evaluate(lib, filter, keepAtMost: sampleLimit) {
        case .success(let m):
            return .success(FilterPreview(matchCount: m.matchCount, totalCount: m.totalCount, sampleIDs: m.uuids))
        case .invalidFilter(let issues): return .invalidFilter(issues)
        case .failure(let f): return .failure(f)
        }
    }

    /// Every matching photo's UUID, oldest first, for acting on a filter (album creation).
    /// Read fresh at confirm time so the album reflects the library now, not the old preview.
    static func matchingUUIDs(_ lib: String, _ filter: FilterExpression) -> FilterMatchResult {
        evaluate(lib, filter, keepAtMost: .max)
    }

    /// Shared evaluation for `previewFilter` and `matchingUUIDs`. Keeps up to `keepAtMost`
    /// non-empty UUIDs; `matchCount` counts every match, including assets without a UUID.
    private static func evaluate(_ lib: String, _ filter: FilterExpression, keepAtMost: Int) -> FilterMatchResult {
        let issues = filter.validate()
        guard issues.isEmpty else { return .invalidFilter(issues) }
        guard permitLibrary(lib) else { return .failure(.libraryNotFound) }
        // A missing library folder is a different problem from one we can't open (permissions, lock).
        guard FileManager.default.fileExists(atPath: lib) else { return .failure(.libraryNotFound) }
        guard let db = openDB(lib) else { return .failure(.databaseUnreadable) }
        defer { sqlite3_close(db) }
        guard let j = joinInfo(db) else { return .failure(.unrecognizedLayout) }

        // Every live asset, oldest first (Z_PK breaks ties), so untagged photos are part of the universe.
        guard let assets = checkedRows(db, "SELECT Z_PK, ZUUID FROM ZASSET WHERE ZTRASHEDSTATE = 0 ORDER BY ZDATECREATED, Z_PK") else {
            return .failure(.queryFailed("photos"))
        }
        var keywordsByAsset: [String: Set<String>] = [:]
        let kwSQL = """
        SELECT a.Z_PK, k.ZTITLE FROM ZASSET a
        JOIN ZADDITIONALASSETATTRIBUTES aa ON aa.ZASSET = a.Z_PK
        JOIN \(j.table) j ON j.\(j.assetCol) = aa.Z_PK
        JOIN ZKEYWORD k ON k.Z_PK = j.\(j.kwCol)
        WHERE a.ZTRASHEDSTATE = 0
        """
        guard let kwRows = checkedRows(db, kwSQL) else { return .failure(.queryFailed("keywords")) }
        for r in kwRows where r.count == 2 && !r[1].isEmpty {
            keywordsByAsset[r[0], default: []].insert(r[1])
        }

        var matched = 0
        var kept: [String] = []
        for a in assets where a.count == 2 {
            if filter.matches(keywordsByAsset[a[0]] ?? []) {
                matched += 1
                if kept.count < keepAtMost, !a[1].isEmpty { kept.append(a[1]) }
            }
        }
        return .success(FilterMatches(matchCount: matched, totalCount: assets.count, uuids: kept))
    }

    static func onlyKeywordUUIDs(_ lib: String, _ kw: String) -> [String] {
        guard let db = openDB(lib) else { return [] }
        defer { sqlite3_close(db) }
        guard let j = joinInfo(db) else { return [] }
        let sql = """
        SELECT a.ZUUID FROM ZASSET a
        JOIN ZADDITIONALASSETATTRIBUTES aa ON aa.ZASSET = a.Z_PK
        JOIN \(j.table) j ON j.\(j.assetCol) = aa.Z_PK
        JOIN ZKEYWORD k ON k.Z_PK = j.\(j.kwCol)
        WHERE a.ZTRASHEDSTATE = 0
        GROUP BY a.Z_PK
        HAVING COUNT(*) = 1 AND MAX(k.ZTITLE) = ?
        ORDER BY a.ZDATECREATED
        """
        return rows(db, sql, [kw]).compactMap { $0.first }.filter { !$0.isEmpty }
    }
}
