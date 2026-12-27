import SwiftUI
import AppKit
import Combine

// MARK: - Model ---------------------------------------------------------------

struct SelectedItem: Equatable {
    let id: String
    var keywords: [String]
}

enum KeywordState { case none, some, all }

struct TagCount: Identifiable {
    let name: String
    let count: Int
    var id: String { name }
}

struct UndoStep {
    let label: String
    let previous: [(String, [String])]   // item id → keyword list before the change
}

struct LibrarySnapshot: Sendable {
    var counts: [String: Int]        // keyword → number of photos
    var onlyCounts: [String: Int]    // keyword → photos whose ONLY keyword is this
}

@MainActor
final class TaggerModel: ObservableObject {
    @Published private(set) var items: [SelectedItem] = []
    @Published private(set) var selCounts: [String: Int] = [:]
    @Published private(set) var thumbs: [NSImage] = []
    @Published private(set) var library: LibrarySnapshot?
    @Published private(set) var recent: [String] = UserDefaults.standard.stringArray(forKey: "recent") ?? []
    @Published private(set) var extraKeywords: [String] = UserDefaults.standard.stringArray(forKey: "extraKeywords") ?? []
    @Published private(set) var undoStack: [UndoStep] = []
    @Published var status: String = ""
    @Published var libraryPath: String = UserDefaults.standard.string(forKey: "libraryPath") ?? defaultLibraryPath {
        didSet { UserDefaults.standard.set(libraryPath, forKey: "libraryPath") }
    }

    /// True while "Create Album in Photos…" runs, so the action can't be started twice.
    @Published private(set) var isCreatingAlbum = false

    private var busy = false
    private let thumbnailLoader = ThumbnailLoader()
    private let albums: AlbumBuilder

    /// `scripting` is the album-writing seam; tests pass a recorder so nothing reaches Photos.
    init(scripting: any PhotosScripting = LivePhotosScripting()) {
        albums = AlbumBuilder(scripting: scripting)
    }

    var allKeywords: [String] {
        let base = library.map { Array($0.counts.keys) } ?? fallbackKeywords
        return Array(Set(base + extraKeywords))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func state(of kw: String) -> KeywordState {
        let n = selCounts[kw] ?? 0
        if n == 0 || items.isEmpty { return .none }
        return n == items.count ? .all : .some
    }

    /// Tags on the current selection: ones on every photo first, then by how many have them.
    var currentTags: [TagCount] {
        selCounts.map { TagCount(name: $0.key, count: $0.value) }
            .sorted { a, b in
                if a.count != b.count { return a.count > b.count }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
    }

    func libraryCount(_ kw: String) -> Int? { library?.counts[kw] }
    func onlyCount(_ kw: String) -> Int { library?.onlyCounts[kw] ?? 0 }

    // MARK: Loops

    func pollLoop() async {
        await refreshLibrary()
        var tick = 0
        while !Task.isCancelled {
            if !busy {
                busy = true
                await fetchSelection()
                busy = false
            }
            tick += 1
            if tick % 30 == 0 { await refreshLibrary() }   // re-read counts about every 30 s
            try? await Task.sleep(for: .seconds(pollSeconds))
        }
    }

    // MARK: Selection

    private var photosRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Photos").isEmpty
    }

    private func setItems(_ new: [SelectedItem]) {
        guard new != items else { return }
        items = new
        var c: [String: Int] = [:]
        for it in new { for k in Set(it.keywords) { c[k, default: 0] += 1 } }
        selCounts = c
        thumbs = new.prefix(8).compactMap { thumbnail(for: $0.id) }
    }

    private func fetchSelection() async {
        guard photosRunning else {
            setItems([])
            status = "Open Photos and select some photos."
            return
        }
        let (out, err) = await PhotosAutomation.runOSA(PhotosAutomation.readSelectionScript, timeout: 10)
        if !err.isEmpty {
            // Don't keep showing (and tagging) a selection we can't confirm.
            setItems([])
            status = PhotosAutomation.friendlyError(err)
            return
        }
        if status.hasPrefix("Open Photos") || status.hasPrefix("Not allowed")
            || status.hasPrefix("Photos error") || status.hasPrefix("Photos isn't responding") {
            status = ""
        }
        setItems(PhotosAutomation.parseSelection(out))
    }

    /// Manual "Refresh" button: re-read the selection right now.
    func forceRefresh() async {
        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }
        await fetchSelection()
    }

    // MARK: Tagging

    /// Click a button: add to all, or remove from all if every selected photo already has it.
    /// forceRemove: always remove (used by the ✕ on the "On selection" tags).
    func toggle(_ kw: String, forceRemove: Bool = false) async {
        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }

        await fetchSelection()
        guard !items.isEmpty else { return }

        let allHave = forceRemove || items.allSatisfy { $0.keywords.contains(kw) }
        let umbrella = umbrellaOf(kw)
        var updates: [(String, [String])] = []
        var previous: [(String, [String])] = []

        for it in items {
            var k = it.keywords
            if allHave {
                k.removeAll { $0 == kw }
            } else {
                if !k.contains(kw) { k.append(kw) }
                if let u = umbrella { k.removeAll { $0 == u } }
            }
            if k != it.keywords {
                updates.append((it.id, k))
                previous.append((it.id, it.keywords))
            }
        }
        guard !updates.isEmpty else { return }

        if await apply(updates) {
            let verb = allHave ? "Removed" : "Added"
            pushUndo(UndoStep(label: "\(verb) “\(kw)” on \(updates.count)", previous: previous))
            if !allHave { noteRecent(kw) }
            status = "\(verb) “\(kw)” on \(updates.count) item(s)"
                + ((!allHave && umbrella != nil) ? " · removed “\(umbrella!)”" : "")
        }
        await fetchSelection()
        scheduleLibraryRefresh()
    }

    func undo() async {
        guard let step = undoStack.popLast() else { return }
        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }
        if await apply(step.previous) {
            status = "Undid: \(step.label)"
        }
        await fetchSelection()
        scheduleLibraryRefresh()
    }

    func addNewKeyword(_ raw: String) async {
        let kw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty else { return }
        if !allKeywords.contains(kw) {
            extraKeywords.append(kw)
            UserDefaults.standard.set(extraKeywords, forKey: "extraKeywords")
        }
        if state(of: kw) != .all { await toggle(kw) }
    }

    private func apply(_ updates: [(String, [String])]) async -> Bool {
        var src = "tell application \"Photos\"\n"
        for (id, kws) in updates {
            let list = kws.map(PhotosAutomation.asQuote).joined(separator: ", ")
            src += "set keywords of media item id \(PhotosAutomation.asQuote(id)) to {\(list)}\n"
        }
        src += "end tell\nreturn \"ok\"\n"
        let (_, err) = await PhotosAutomation.runOSA(src, timeout: 60)
        if !err.isEmpty {
            status = err == "TIMEOUT"
                ? "Photos took too long to save the tags. Check the photos, then try again."
                : PhotosAutomation.friendlyError(err)
            return false
        }
        return true
    }

    private func pushUndo(_ step: UndoStep) {
        undoStack.append(step)
        if undoStack.count > 20 { undoStack.removeFirst() }
    }

    private func noteRecent(_ kw: String) {
        recent.removeAll { $0 == kw }
        recent.insert(kw, at: 0)
        if recent.count > recentLimit { recent = Array(recent.prefix(recentLimit)) }
        UserDefaults.standard.set(recent, forKey: "recent")
    }

    func clearRecent() {
        recent = []
        UserDefaults.standard.set(recent, forKey: "recent")
    }

    private func umbrellaOf(_ kw: String) -> String? {
        guard stripUmbrellas, let p = groupPrefix(kw), !keepUmbrellas.contains(p),
              allKeywords.contains(p) else { return nil }
        return p
    }

    // MARK: Library database (read-only)

    func refreshLibrary() async {
        let path = libraryPath
        let (snap, err) = await Task.detached { PhotosLibraryReader.readLibrary(path) }.value
        if let snap {
            library = snap
            // Drop "extra" keywords that now exist in the library
            let known = Set(snap.counts.keys)
            let pruned = extraKeywords.filter { !known.contains($0) }
            if pruned != extraKeywords {
                extraKeywords = pruned
                UserDefaults.standard.set(pruned, forKey: "extraKeywords")
            }
            if status.hasPrefix("Couldn't read library") { status = "" }
        } else {
            status = "Couldn't read library (\(err)). Using the built-in keyword list. Gear menu › Choose Library…"
        }
    }

    private func scheduleLibraryRefresh() {
        Task {
            try? await Task.sleep(for: .seconds(2))   // give Photos a moment to save
            await refreshLibrary()
        }
    }

    func chooseLibrary() {
        let panel = NSOpenPanel()
        panel.title = "Choose your Photos library"
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.treatsFilePackagesAsDirectories = false
        panel.allowsMultipleSelection = false
        NSApp.activate()
        if panel.runModal() == .OK, let url = panel.url {
            libraryPath = url.path
            Task { await refreshLibrary() }
        }
    }

    // MARK: Work queues

    func buildQueue(for kw: String) async {
        let path = libraryPath
        status = "Building work queue for “\(kw)”…"
        let uuids = await Task.detached { PhotosLibraryReader.onlyKeywordUUIDs(path, kw) }.value
        guard !uuids.isEmpty else {
            status = "No photos have only “\(kw)”. Nothing to queue."
            return
        }
        let name = "To Tag – \(kw) only"
        let result = await albums.build(name: name, uuids: uuids) { added, total in
            await MainActor.run { self.status = "Building “\(name)”… \(added) of \(total)" }
        }
        switch result {
        case .failure(let failure):
            status = failure.message
        case .success(let r):
            await albums.reveal(name)
            status = "Album “\(name)” has \(r.added) item(s). Tag them, then right-click the tag again to rebuild it."
        }
    }

    // MARK: Albums from filters

    /// Whether an album with this name already exists, for the confirmation sheet's replace
    /// warning. Read-only. `nil` means Photos couldn't be asked.
    func albumExists(_ name: String) async -> Bool? {
        await albums.albumExists(name.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Creates (or replaces) a Photos album holding every photo that matches `filter`.
    /// Call only after the user confirms. Matches are re-read from the library now, and any
    /// difference from `previewedCount` or any item Photos refused is reported in `status`.
    func createAlbum(named rawName: String, filter: FilterExpression, previewedCount: Int) async {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !isCreatingAlbum else { return }
        isCreatingAlbum = true
        defer { isCreatingAlbum = false }

        // Hold `busy` for the whole build, like the tagging actions do. Otherwise the selection
        // poll keeps running: while Photos waits on its own "Add N photos?" prompts the poll's
        // read times out and overwrites the progress or final message with "Photos isn't responding".
        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }

        status = "Checking the library for “\(name)”…"
        let path = libraryPath
        let fresh = await Task.detached { PhotosLibraryReader.matchingUUIDs(path, filter) }.value
        let matches: FilterMatches
        switch fresh {
        case .success(let m): matches = m
        case .invalidFilter(let issues):
            status = issues.first?.message ?? "This filter can't run."
            return
        case .failure(let failure):
            status = failure.message
            return
        }
        guard !matches.uuids.isEmpty else {
            status = matches.matchCount == 0
                ? "No photos match this filter now, so no album was created."
                : "None of the \(matches.matchCount.formatted()) matching photos has a Photos ID, so no album was created."
            return
        }

        status = AlbumStatus.progressMessage(name: name, added: 0, total: matches.uuids.count)
        let result = await albums.build(name: name, uuids: matches.uuids) { added, total in
            await MainActor.run { self.status = AlbumStatus.progressMessage(name: name, added: added, total: total) }
        }
        switch result {
        case .failure(let failure):
            status = failure.message
        case .success(let r):
            await albums.reveal(name)
            status = AlbumStatus.filterAlbumMessage(r, previewedCount: previewedCount,
                                                    matchedNow: matches.matchCount,
                                                    skippedWithoutID: matches.withoutID)
        }
    }

    // MARK: Thumbnails

    /// Thumbnail for a selection item id or a bare asset UUID, from the current library.
    func thumbnail(for id: String) -> NSImage? {
        thumbnailLoader.thumbnail(for: id, libraryPath: libraryPath)
    }

}