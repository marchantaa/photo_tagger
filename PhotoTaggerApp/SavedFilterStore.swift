import Foundation

// MARK: - Saved filter store -----------------------------------------------------
//
// Persists `[SavedFilter]` as app-owned JSON (by default
// `~/Library/Application Support/<bundle id>/SavedFilters.json`). Non-UI; never touches Photos.
//
// Contract:
// - A missing file loads as an empty list with no issue (first launch).
// - A file that exists but can't be decoded is never overwritten or deleted: it is moved
//   aside to a timestamped `SavedFilters.corrupt-….json` backup, the list loads empty, and
//   `LoadResult.recoveredBackup` names the backup so the UI can report it.
// - A file that exists but can't be read (permissions, I/O) throws; nothing is moved, so a
//   later save can't clobber data we failed to read.
// - Saves are atomic (write to a temporary file, then replace), so a crash mid-write leaves
//   the previous file intact. The containing folder is created when needed.

nonisolated struct SavedFilterStore: Sendable {
    static let fileName = "SavedFilters.json"

    let fileURL: URL

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// The app's default location in Application Support.
    static func defaultFileURL() throws -> URL {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        let folder = Bundle.main.bundleIdentifier ?? "Photo Tagger"
        return support.appendingPathComponent(folder, isDirectory: true)
            .appendingPathComponent(fileName, isDirectory: false)
    }

    nonisolated struct LoadResult: Equatable, Sendable {
        var filters: [SavedFilter]
        /// Set when the existing file was unreadable as JSON and was moved here instead.
        var recoveredBackup: URL?
    }

    nonisolated enum StoreError: Error, Equatable {
        case unreadable(String)
        case backupFailed(String)
    }

    // MARK: Load

    func load() throws -> LoadResult {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else {
            return LoadResult(filters: [], recoveredBackup: nil)
        }

        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw StoreError.unreadable(error.localizedDescription)
        }

        do {
            let filters = try Self.decoder().decode([SavedFilter].self, from: data)
            return LoadResult(filters: filters, recoveredBackup: nil)
        } catch {
            let backup = try moveAsideCorruptFile()
            return LoadResult(filters: [], recoveredBackup: backup)
        }
    }

    // MARK: Save

    func save(_ filters: [SavedFilter]) throws {
        let folder = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let data = try Self.encoder().encode(filters)
        try data.write(to: fileURL, options: .atomic)
    }

    // MARK: Helpers

    private func moveAsideCorruptFile() throws -> URL {
        let fm = FileManager.default
        let folder = fileURL.deletingLastPathComponent()
        let base = fileURL.deletingPathExtension().lastPathComponent
        let ext = fileURL.pathExtension.isEmpty ? "json" : fileURL.pathExtension

        let stamp = Self.timestamp(Date())
        var candidate = folder.appendingPathComponent("\(base).corrupt-\(stamp).\(ext)")
        var n = 2
        while fm.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent("\(base).corrupt-\(stamp)-\(n).\(ext)")
            n += 1
        }
        do {
            try fm.moveItem(at: fileURL, to: candidate)
        } catch {
            throw StoreError.backupFailed(error.localizedDescription)
        }
        return candidate
    }

    private static func timestamp(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f.string(from: date)
    }

    // Dates use the default (seconds since reference date) so they round-trip exactly.
    private static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    private static func decoder() -> JSONDecoder { JSONDecoder() }
}
