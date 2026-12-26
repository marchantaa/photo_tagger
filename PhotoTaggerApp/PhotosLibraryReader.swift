import Foundation
import SQLite3

// Read-only queries against the Photos library database.
nonisolated enum PhotosLibraryReader {
    // MARK: SQLite helpers (run off the main thread)

    static func openDB(_ lib: String) -> OpaquePointer? {
        let path = lib + "/database/Photos.sqlite"
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        var db: OpaquePointer?
        if sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) != SQLITE_OK {
            if db != nil { sqlite3_close(db) }
            return nil
        }
        sqlite3_busy_timeout(db, 5000)
        return db
    }

    static func rows(_ db: OpaquePointer, _ sql: String, _ binds: [String] = []) -> [[String]] {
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

    /// Finds the asset↔keyword join table (its name differs between macOS versions).
    static func joinInfo(_ db: OpaquePointer) -> (table: String, assetCol: String, kwCol: String)? {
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
        SELECT k.ZTITLE, COUNT(a.Z_PK) FROM ZKEYWORD k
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
