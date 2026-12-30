import Foundation

// MARK: - Photos scripting seam -------------------------------------------------
//
// Every AppleScript that writes to Photos for album building goes through `PhotosScripting`,
// so tests can substitute a recorder and no real Photos writes happen in tests.

nonisolated protocol PhotosScripting: Sendable {
    var isLive: Bool { get }
    /// Runs an AppleScript and returns (stdout, stderr). A non-empty stderr means it failed;
    /// "TIMEOUT" means Photos didn't answer in time.
    func run(_ source: String, timeout: Double) async -> (out: String, err: String)
}

extension PhotosScripting {
    nonisolated var isLive: Bool { false }
}

/// The real implementation: `/usr/bin/osascript` via `PhotosAutomation.runOSA`.
nonisolated struct LivePhotosScripting: PhotosScripting {
    let isLive = true
    private let permitted: Bool
    init() {
        PhotosBoundaryAudit.record(.scripting, .construction)
        permitted = !AppExecutionMode.current.isolatesPhotosServices
    }
    func run(_ source: String, timeout: Double) async -> (out: String, err: String) {
        guard permitted else {
            PhotosBoundaryAudit.record(.scripting, .rejected)
            return ("", "ISOLATED")
        }
        let (out, err) = await PhotosAutomation.runOSA(source, timeout: timeout)
        return (out, err)
    }
}

// MARK: - Album building ----------------------------------------------------------

nonisolated struct AlbumBuildResult: Equatable, Sendable {
    var albumName: String
    /// Items we asked Photos to add.
    var requested: Int
    /// Items Photos accepted.
    var added: Int
    var createdID: String? = nil
    var failed: Int { requested - added }
}

/// Creates (or replaces) a top-level Photos album and fills it with library items.
/// Shared by the Tag-mode work queues and the Filters "Create Album in Photos…" action.
nonisolated struct AlbumBuilder: Sendable {
    let scripting: any PhotosScripting
    var chunkSize = 100

    private func permitOperation() -> Bool {
        if scripting.isLive { return PhotosBoundaryAudit.permit(.album) }
        PhotosBoundaryAudit.record(.album, .synthetic)
        return true
    }

    /// Photos media item id for a library asset UUID.
    static func mediaItemID(_ uuid: String) -> String { uuid + "/L0/001" }

    /// Whether a top-level album with this name exists. `nil` when Photos couldn't be asked.
    func albumExists(_ name: String) async -> Bool? {
        guard permitOperation() else { return nil }
        let q = PhotosAutomation.asQuote(name)
        let (out, err) = await scripting.run(
            "tell application \"Photos\" to return (exists album \(q)) as text", timeout: 10)
        guard err.isEmpty else { return nil }
        switch out.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "true": return true
        case "false": return false
        default: return nil
        }
    }

    /// Deletes any album with this name, makes a new empty one, then adds the items in chunks.
    /// If a chunk fails, its items are retried one by one so one bad item can't sink the rest.
    /// Returns `.failure(rawError)` only when the album itself couldn't be made; partial add
    /// failures are reported through `AlbumBuildResult.failed`.
    func build(
        name: String,
        uuids: [String],
        progress: @escaping @Sendable (_ added: Int, _ total: Int) async -> Void = { _, _ in }
    ) async -> Result<AlbumBuildResult, AlbumBuildFailure> {
        guard permitOperation() else { return .failure(AlbumBuildFailure(rawError: "ISOLATED")) }
        let q = PhotosAutomation.asQuote(name)
        let reset = """
        tell application "Photos"
            try
                if exists album \(q) then delete album \(q)
            end try
            if not (exists album \(q)) then make new album named \(q)
        end tell
        return "ok"
        """
        let (_, resetErr) = await scripting.run(reset, timeout: 60)
        if !resetErr.isEmpty { return .failure(AlbumBuildFailure(rawError: resetErr)) }

        let ids = uuids.map(Self.mediaItemID)
        let size = max(1, chunkSize)
        var added = 0
        for start in stride(from: 0, to: ids.count, by: size) {
            let chunk = Array(ids[start..<min(start + size, ids.count)])
            if await add(chunk, to: q, timeout: 60) {
                added += chunk.count
            } else {
                for id in chunk {
                    if await add([id], to: q, timeout: 15) { added += 1 }
                }
            }
            await progress(added, ids.count)
        }
        return .success(AlbumBuildResult(albumName: name, requested: ids.count, added: added))
    }

    /// Create a new album for a filter without deleting or modifying an existing album.
    /// Use the returned ID for additions so a duplicate name cannot redirect them.
    func createNew(name: String, uuids: [String],
                   progress: @escaping @Sendable (Int, Int) async -> Void = { _, _ in })
        async -> Result<AlbumBuildResult, AlbumBuildFailure> {
        guard permitOperation() else { return .failure(AlbumBuildFailure(rawError: "ISOLATED")) }
        guard await albumExists(name) == false else {
            return .failure(AlbumBuildFailure(rawError: "Album name is already in use or could not be checked. Choose another name."))
        }
        let q = PhotosAutomation.asQuote(name)
        let script = """
        tell application "Photos"
            if exists album \(q) then return "NAME_COLLISION"
            set createdAlbum to make new album named \(q)
            return id of createdAlbum
        end tell
        """
        let (out, err) = await scripting.run(script, timeout: 60)
        let id = out.trimmingCharacters(in: .whitespacesAndNewlines)
        guard err.isEmpty, !id.isEmpty, id != "NAME_COLLISION" else {
            return .failure(AlbumBuildFailure(rawError: err.isEmpty ? "Album creation could not be confirmed. Check Photos before retrying." : err))
        }
        let target = "id " + PhotosAutomation.asQuote(id)
        let ids = uuids.map(Self.mediaItemID)
        let size = max(1, chunkSize)
        var added = 0
        for start in stride(from: 0, to: ids.count, by: size) {
            let chunk = Array(ids[start..<min(start + size, ids.count)])
            if await add(chunk, to: target, timeout: 60) {
                added += chunk.count
            } else {
                for item in chunk {
                    if await add([item], to: target, timeout: 15) { added += 1 }
                }
            }
            await progress(added, ids.count)
        }
        return .success(AlbumBuildResult(albumName: name, requested: ids.count, added: added, createdID: id))
    }

    /// Brings Photos forward and shows the album. Failures are ignored; the album still exists.
    func reveal(_ name: String) async {
        guard permitOperation() else { return }
        let q = PhotosAutomation.asQuote(name)
        _ = await scripting.run("tell application \"Photos\"\nactivate\nspotlight album \(q)\nend tell\nreturn \"ok\"",
                                timeout: 6)
    }

    func revealCreated(_ result: AlbumBuildResult) async {
        guard let id = result.createdID, permitOperation() else { return }
        let q = PhotosAutomation.asQuote(id)
        _ = await scripting.run("tell application \"Photos\"\nactivate\nspotlight album id \(q)\nend tell\nreturn \"ok\"", timeout: 6)
    }

    private func add(_ ids: [String], to quotedAlbum: String, timeout: Double) async -> Bool {
        let list = ids.map { "media item id \(PhotosAutomation.asQuote($0))" }.joined(separator: ", ")
        let (_, err) = await scripting.run(
            "tell application \"Photos\" to add {\(list)} to album \(quotedAlbum)\nreturn \"ok\"", timeout: timeout)
        return err.isEmpty
    }
}

nonisolated struct AlbumBuildFailure: Error, Equatable, Sendable {
    let rawError: String
    var message: String { PhotosAutomation.friendlyError(rawError) }
}

// MARK: - Status text ----------------------------------------------------------------

nonisolated enum AlbumStatus {
    /// Final status line after creating an album from a filter. Reports every difference
    /// between what the preview promised and what ended up in the album.
    static func filterAlbumMessage(
        _ result: AlbumBuildResult,
        previewedCount: Int,
        matchedNow: Int,
        skippedWithoutID: Int
    ) -> String {
        var parts = ["Album “\(result.albumName)” has \(result.added.formatted()) photo(s)."]
        if result.failed > 0 {
            parts.append("\(result.failed.formatted()) couldn't be added.")
        }
        if skippedWithoutID > 0 {
            parts.append("\(skippedWithoutID.formatted()) had no Photos ID and were skipped.")
        }
        if matchedNow != previewedCount {
            parts.append("The library changed since the preview: \(previewedCount.formatted()) matched then, \(matchedNow.formatted()) now.")
        }
        return parts.joined(separator: " ")
    }

    static func progressMessage(name: String, added: Int, total: Int) -> String {
        "Creating “\(name)”… \(added.formatted()) of \(total.formatted())"
    }
}
