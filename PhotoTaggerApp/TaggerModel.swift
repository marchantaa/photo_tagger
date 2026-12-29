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
    /// One slot per selected item (in selection order, first 8). A nil slot is an unavailable
    /// thumbnail; keeping it preserves the selection accounting instead of silently dropping it.
    @Published private(set) var thumbSlots: [NSImage?] = []
    @Published private(set) var library: LibrarySnapshot?
    @Published private(set) var recent: [String]
    @Published private(set) var extraKeywords: [String]
    @Published private(set) var undoStack: [UndoStep] = []
    @Published var status: String = ""
    @Published var libraryPath: String {
        didSet { defaults.set(libraryPath, forKey: "libraryPath") }
    }

    /// True while "Create Album in Photos…" runs, so the action can't be started twice.
    @Published private(set) var isCreatingAlbum = false

    /// True once the first library read has finished, successfully or not (Filters loading state).
    @Published private(set) var hasAttemptedLibraryRead = false
    /// The reader's error from the most recent failed library read; nil after a good read.
    @Published private(set) var libraryReadError: String?
    /// Whether Photos was running at the last selection poll.
    @Published private(set) var isPhotosRunning: Bool

    private var busy = false
    private let thumbnailLoader = ThumbnailLoader()
    private let albums: AlbumBuilder
    /// Where settings (recent tags, extra keywords, library path) are kept. A throwaway suite
    /// under `-uiTesting`, so UI tests never read or change the user's real settings.
    private let defaults: UserDefaults
    /// Set when launched with `-uiTesting`: Photos and the library database are replaced by
    /// in-memory fakes, so nothing launches Photos, runs AppleScript or reads the real library.
    let uiTest: UITestLaunch?

    /// Explicit native QA is an extension of the existing fake-service path. Its own defaults
    /// suite and recorder are required; any setup error leaves the model isolated and inert.
    #if DEBUG
    private let nativeQALaunch: NativeQALaunch?
    private var nativeQARecorder: NativeQAWriteRecorder?
    @Published private(set) var nativeQAFixture: NativeQAFixtureKind = .sixMixed
    @Published private(set) var nativeQAError: String?
    var nativeQAReady: Bool { nativeQALaunch?.isEnabled == true && nativeQAError == nil && nativeQARecorder != nil }
    var nativeQARecorderPath: String { nativeQARecorder?.fileURL.path ?? "unavailable" }
    #endif

    private var isIsolated: Bool {
        if uiTest != nil { return true }
        #if DEBUG
        return nativeQALaunch?.isEnabled == true
        #else
        return false
        #endif
    }

    init(
        scripting: (any PhotosScripting)? = nil,
        launch: UITestLaunch = .current,
        nativeQAArguments: [String]? = nil,
        nativeQARecorderFileURL: URL? = nil,
        nativeQADefaultsSuite: String? = nil
    ) {
        let testing = launch.isEnabled ? launch : nil
        #if DEBUG
        let requestedNativeQA = NativeQALaunch(arguments: nativeQAArguments ?? ProcessInfo.processInfo.arguments)
        let qa = requestedNativeQA.isEnabled ? requestedNativeQA : nil
        nativeQALaunch = qa
        #endif

        var initializationError: String?
        #if DEBUG
        var recorder: NativeQAWriteRecorder?
        #endif
        var store: UserDefaults = .standard
        if testing != nil {
            if let suite = UserDefaults(suiteName: UITestLaunch.defaultsSuite) {
                suite.removePersistentDomain(forName: UITestLaunch.defaultsSuite)
                store = suite
            } else {
                store = UserDefaults()
                initializationError = "The UI test preferences suite could not be opened."
            }
        }
        #if DEBUG
        if qa != nil {
            if let suite = UserDefaults(suiteName: nativeQADefaultsSuite ?? NativeQALaunch.defaultsSuite) {
                store = suite
            } else {
                store = UserDefaults()
                initializationError = "The dedicated QA preferences suite could not be opened."
            }
            do {
                recorder = try nativeQARecorderFileURL.map(NativeQAWriteRecorder.init(fileURL:))
                    ?? NativeQAWriteRecorder()
            } catch {
                initializationError = "The isolated write recorder could not be initialized: \(error.localizedDescription)"
            }
        }
        #endif

        uiTest = testing
        defaults = store
        recent = store.stringArray(forKey: "recent") ?? []
        extraKeywords = store.stringArray(forKey: "extraKeywords") ?? []
        var selectedLibraryPath = testing?.libraryPath ?? store.string(forKey: "libraryPath") ?? defaultLibraryPath
        var photosRunning = testing?.photosRunning ?? false
        #if DEBUG
        nativeQARecorder = recorder
        nativeQAError = initializationError
        if qa != nil {
            selectedLibraryPath = "/synthetic/PhotoTagger-NativeQA.photoslibrary"
            photosRunning = true
        } else if testing == nil {
            photosRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Photos").isEmpty
        }
        #else
        if testing == nil {
            photosRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Photos").isEmpty
        }
        #endif
        libraryPath = selectedLibraryPath
        isPhotosRunning = photosRunning
        let fallback: any PhotosScripting
        #if DEBUG
        if testing != nil || qa != nil { fallback = UITestPhotosScripting() } else { fallback = LivePhotosScripting() }
        #else
        if testing != nil { fallback = UITestPhotosScripting() } else { fallback = LivePhotosScripting() }
        #endif
        albums = AlbumBuilder(scripting: scripting ?? fallback)

        #if DEBUG
        if let qa {
            guard initializationError == nil else {
                status = "QA initialization error: \(initializationError!)"
                return
            }
            nativeQAFixture = qa.fixture
            recent = ["People - Synthetic Portrait"]
            setItems(qa.fixture.selectedItems)
            library = qa.fixture.librarySnapshot
            hasAttemptedLibraryRead = true
        }
        #endif
    }

    var allKeywords: [String] {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true && !nativeQAReady { return [] }
        #endif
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

    /// Empty/loading state for Filters mode.
    var filtersLibraryState: FiltersLibraryState {
        .make(keywordCount: library?.counts.count, hasAttemptedRead: hasAttemptedLibraryRead,
              lastError: libraryReadError)
    }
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

    /// UI tests: set once a (fake) album build has run, because a real build launches Photos.
    private var uiTestLaunchedPhotos = false

    private var photosRunning: Bool {
        if let uiTest { return uiTest.photosRunning || uiTestLaunchedPhotos }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true { return nativeQAReady }
        #endif
        return !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Photos").isEmpty
    }

    private func setItems(_ new: [SelectedItem]) {
        guard new != items else { return }
        items = new
        var c: [String: Int] = [:]
        for it in new { for k in Set(it.keywords) { c[k, default: 0] += 1 } }
        selCounts = c
        refreshThumbnailSlots(for: new)
    }

    private func refreshThumbnailSlots(for selection: [SelectedItem]) {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            thumbSlots = selection.prefix(8).enumerated().map { index, _ in
                nativeQAFixture.availableThumbnailIndexes.contains(index) ? Self.syntheticThumbnail(index: index) : nil
            }
            return
        }
        #endif
        thumbSlots = selection.prefix(8).map { thumbnail(for: $0.id) }
    }

    #if DEBUG
    private static func syntheticThumbnail(index: Int) -> NSImage {
        let image = NSImage(size: NSSize(width: 96, height: 72))
        image.lockFocus()
        let colors: [NSColor] = [.systemBlue, .systemOrange, .systemGreen, .systemPurple, .systemTeal, .systemPink]
        colors[index % colors.count].setFill()
        NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 96, height: 72), xRadius: 8, yRadius: 8).fill()
        NSColor.white.withAlphaComponent(0.75).setFill()
        NSBezierPath(ovalIn: NSRect(x: 31, y: 20, width: 34, height: 34)).fill()
        image.unlockFocus()
        return image
    }

    func selectNativeQAFixture(_ fixture: NativeQAFixtureKind) {
        guard nativeQAReady else { return }
        nativeQAFixture = fixture
        setItems(fixture.selectedItems)
        // Fixtures can share identical items but differ in thumbnail availability.
        refreshThumbnailSlots(for: fixture.selectedItems)
        library = fixture.librarySnapshot
        hasAttemptedLibraryRead = true
        status = "Synthetic fixture: \(fixture.title)"
    }

    func resetNativeQARecorder() {
        guard nativeQAReady else { return }
        do { try nativeQARecorder?.reset() }
        catch { nativeQAError = "The isolated write recorder could not be reset: \(error.localizedDescription)" }
    }
    #endif

    private func fetchSelection() async {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else {
                setItems([])
                status = "QA initialization error: \(nativeQAError ?? "unknown isolated QA failure")"
                return
            }
            return
        }
        #endif
        let running = photosRunning
        if running != isPhotosRunning { isPhotosRunning = running }
        guard running else {
            setItems([])
            status = "Open Photos and select some photos."
            return
        }
        // UI tests: Photos is "running" with nothing selected; never run AppleScript.
        if uiTest != nil {
            setItems([])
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

        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else {
                status = "QA initialization error: \(nativeQAError ?? "unknown isolated QA failure")"
                return
            }
            do {
                try nativeQARecorder?.record(
                    operation: allHave ? "remove" : "add",
                    assetIDs: updates.map(\.0),
                    keyword: kw,
                    outcome: nativeQALaunch?.outcome ?? .rejected
                )
            } catch {
                nativeQAError = "The attempted keyword operation could not be recorded: \(error.localizedDescription)"
                status = "QA initialization error: \(nativeQAError!)"
                return
            }
            if nativeQALaunch?.outcome == .rejected {
                status = "Synthetic keyword operation rejected."
                return
            }
        }
        #endif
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
            defaults.set(extraKeywords, forKey: "extraKeywords")
        }
        if state(of: kw) != .all { await toggle(kw) }
    }

    /// Applies approved keyword additions from Review Center per photo so partial failures are
    /// reported accurately. Saves all succeeded items' prior keywords as a single UndoStep and
    /// re-reads Photos afterwards to reconcile.
    func applyReviewKeywords(_ changes: [ReviewKeywordChange]) async -> [String: ReviewOutcome] {
        guard !changes.isEmpty else { return [:] }
        if uiTest != nil {
            status = "UI testing: Photos isn't changed."
            return Dictionary(uniqueKeysWithValues: changes.map { ($0.assetID, .failed("UI testing: Photos isn't changed.")) })
        }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            status = "Isolated QA: Review Center writes are disabled."
            return Dictionary(uniqueKeysWithValues: changes.map { ($0.assetID, .failed(status)) })
        }
        #endif

        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }

        var outcomes: [String: ReviewOutcome] = [:]
        var previous: [(String, [String])] = []
        var totalAdded = 0

        for change in changes {
            if await apply([(change.assetID, change.after)]) {
                outcomes[change.assetID] = .applied(added: change.added)
                previous.append((change.assetID, change.before))
                totalAdded += change.added.count
            } else {
                let err = status.isEmpty ? "Photos refused the update." : status
                outcomes[change.assetID] = .failed(err)
            }
        }

        if !previous.isEmpty {
            pushUndo(UndoStep(label: "Review: +\(totalAdded) tag(s) on \(previous.count)", previous: previous))
            status = "Review applied +\(totalAdded) keyword(s) on \(previous.count) photo(s)."
        }

        await fetchSelection()
        scheduleLibraryRefresh()
        return outcomes
    }

    private func apply(_ updates: [(String, [String])]) async -> Bool {
        if uiTest != nil {
            status = "UI testing: Photos isn't changed."
            return false
        }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else { return false }
            let updated = updates.map { SelectedItem(id: $0.0, keywords: $0.1) }
            setItems(updated)
            return true
        }
        #endif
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
        defaults.set(recent, forKey: "recent")
    }

    func clearRecent() {
        recent = []
        defaults.set(recent, forKey: "recent")
    }

    private func umbrellaOf(_ kw: String) -> String? {
        guard stripUmbrellas, let p = groupPrefix(kw), !keepUmbrellas.contains(p),
              allKeywords.contains(p) else { return nil }
        return p
    }

    // MARK: Library database (read-only)

    func refreshLibrary() async {
        let path = libraryPath
        let read: (LibrarySnapshot?, String)
        if let uiTest {
            read = uiTest.librarySnapshot()
        } else {
            #if DEBUG
            if nativeQALaunch?.isEnabled == true {
                guard nativeQAReady else {
                    libraryReadError = nativeQAError ?? "QA initialization failed"
                    hasAttemptedLibraryRead = true
                    return
                }
                read = (nativeQAFixture.librarySnapshot, "")
            } else {
                read = await Task.detached { PhotosLibraryReader.readLibrary(path) }.value
            }
            #else
            read = await Task.detached { PhotosLibraryReader.readLibrary(path) }.value
            #endif
        }
        let (snap, err) = read
        if let snap {
            library = snap
            // Drop "extra" keywords that now exist in the library
            let known = Set(snap.counts.keys)
            let pruned = extraKeywords.filter { !known.contains($0) }
            if pruned != extraKeywords {
                extraKeywords = pruned
                defaults.set(pruned, forKey: "extraKeywords")
            }
            libraryReadError = nil
            if status.hasPrefix("Couldn't read library") { status = "" }
        } else {
            libraryReadError = err
            status = "Couldn't read library (\(err)). Using the built-in keyword list. Gear menu › Choose Library…"
        }
        hasAttemptedLibraryRead = true
    }

    private func scheduleLibraryRefresh() {
        Task {
            try? await Task.sleep(for: .seconds(2))   // give Photos a moment to save
            await refreshLibrary()
        }
    }

    func chooseLibrary() {
        // UI tests must not open a modal panel or point the app at a real library.
        guard !isIsolated else {
            status = "Isolated QA: choosing a library is disabled."
            return
        }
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
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            status = "Isolated QA: Photos album operations are disabled."
            return
        }
        #endif
        let path = libraryPath
        status = "Building work queue for “\(kw)”…"
        let uuids: [String]
        if uiTest != nil {
            uuids = []
        } else {
            uuids = await Task.detached { PhotosLibraryReader.onlyKeywordUUIDs(path, kw) }.value
        }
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

    /// Creates (or replaces) a `"To Tag – <name>"` Photos album with every photo matching `filter`,
    /// reveals it in Photos, and reports the result in `status`. Returns `true` when the queue
    /// album was built and opened so callers can switch straight to Tag mode.
    @discardableResult
    func openFilterWorkQueue(named rawName: String, filter: FilterExpression) async -> Bool {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            status = "Isolated QA: Photos album operations are disabled."
            return false
        }
        #endif
        let baseName = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !baseName.isEmpty, !isCreatingAlbum else { return false }
        let name = Self.workQueueAlbumName(for: baseName)
        isCreatingAlbum = true
        defer { isCreatingAlbum = false }

        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }

        status = "Building work queue “\(name)”…"
        let path = libraryPath
        let fresh: FilterMatchResult
        if let uiTest {
            fresh = uiTest.matches(filter, keepAtMost: .max)
        } else {
            fresh = await Task.detached { PhotosLibraryReader.matchingUUIDs(path, filter) }.value
        }
        let matches: FilterMatches
        switch fresh {
        case .success(let m): matches = m
        case .invalidFilter(let issues):
            status = issues.first?.message ?? "This filter can't run."
            return false
        case .failure(let failure):
            status = failure.message
            return false
        }
        guard !matches.uuids.isEmpty else {
            status = matches.matchCount == 0
                ? "No photos match “\(baseName)”. Nothing to queue."
                : "None of the \(matches.matchCount.formatted()) matching photos has a Photos ID. Nothing to queue."
            return false
        }

        status = AlbumStatus.progressMessage(name: name, added: 0, total: matches.uuids.count)
        if uiTest != nil { uiTestLaunchedPhotos = true }
        let result = await albums.build(name: name, uuids: matches.uuids) { added, total in
            await MainActor.run { self.status = AlbumStatus.progressMessage(name: name, added: added, total: total) }
        }
        switch result {
        case .failure(let failure):
            status = failure.message
            return false
        case .success(let r):
            await albums.reveal(name)
            let skipped = matches.withoutID > 0 ? " (\(matches.withoutID) without a Photos ID skipped)" : ""
            status = "Queue “\(name)” has \(r.added) item(s)\(skipped). Select them in Photos to tag."
            return true
        }
    }

    nonisolated static func workQueueAlbumName(for filterName: String) -> String {
        let clean = filterName.trimmingCharacters(in: .whitespacesAndNewlines)
        return "To Tag – \(clean)"
    }

    // MARK: Albums from filters

    /// Whether an album with this name already exists, for the confirmation sheet's replace
    /// warning. Read-only. `nil` means Photos couldn't be asked.
    func albumExists(_ name: String) async -> Bool? {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true { return nil }
        #endif
        return await albums.albumExists(name.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// Creates (or replaces) a Photos album holding every photo that matches `filter`.
    /// Call only after the user confirms. Matches are re-read from the library now, and any
    /// difference from `previewedCount` or any item Photos refused is reported in `status`.
    func createAlbum(named rawName: String, filter: FilterExpression, previewedCount: Int) async {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            status = "Isolated QA: Photos album operations are disabled."
            return
        }
        #endif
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
        let fresh: FilterMatchResult
        if let uiTest {
            fresh = uiTest.matches(filter, keepAtMost: .max)
        } else {
            fresh = await Task.detached { PhotosLibraryReader.matchingUUIDs(path, filter) }.value
        }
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
        if uiTest != nil { uiTestLaunchedPhotos = true }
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

    // MARK: Filter preview

    /// Read-only preview of `filter` against the current library (an in-memory one under `-uiTesting`).
    func previewFilter(_ filter: FilterExpression) async -> FilterPreviewResult {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            let matchCount = nativeQAFixture.selectedItems.filter { filter.matches(Set($0.keywords)) }.count
            let preview = FilterPreview(matchCount: matchCount, totalCount: nativeQAFixture.selectedItems.count,
                                        sampleIDs: nativeQAFixture.selectedItems.filter { filter.matches(Set($0.keywords)) }.map(\.id))
            return .success(preview)
        }
        #endif
        if let uiTest { return uiTest.preview(filter) }
        let path = libraryPath
        return await Task.detached(priority: .userInitiated) {
            PhotosLibraryReader.previewFilter(path, filter)
        }.value
    }

    // MARK: Thumbnails

    /// Thumbnail for a selection item id or a bare asset UUID, from the current library.
    func thumbnail(for id: String) -> NSImage? {
        guard !isIsolated else { return nil }
        return thumbnailLoader.thumbnail(for: id, libraryPath: libraryPath)
    }

    /// `CGImage` backing the cached preview image, used for read-only on-device Vision analysis.
    func cgImage(for id: String) -> CGImage? {
        guard let img = thumbnail(for: id) else { return nil }
        var rect = CGRect(origin: .zero, size: img.size)
        return img.cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

}

// MARK: - UI testing ------------------------------------------------------------------
//
// Launch with `-uiTesting YES` (optionally `-uiScenario <name>` and `-uiAppearance light`) to run
// against fakes: no Photos launch, no AppleScript, no real library read, settings in a throwaway
// defaults suite, and saved filters in a fresh temporary folder. Used by the XCUITest target.

nonisolated enum UIScenario: String, Sendable, CaseIterable {
    /// The library path doesn't exist, so the library read fails.
    case badLibraryPath
    /// The library reads fine but has no keywords.
    case noKeywords
    /// Photos isn't running.
    case photosNotRunning
    /// A saved filter uses a keyword that isn't in the library.
    case missingKeywordWarning
}

nonisolated struct UITestLaunch: Sendable, Equatable {
    static let flag = "-uiTesting"
    static let scenarioFlag = "-uiScenario"
    static let appearanceFlag = "-uiAppearance"
    static let defaultsSuite = "PhotoTagger.UITests"
    /// A path that never exists, so nothing real is ever read.
    static let missingLibraryPath = "/nonexistent/PhotoTagger-UITest.photoslibrary"
    static let current = UITestLaunch(arguments: ProcessInfo.processInfo.arguments)

    var isEnabled: Bool
    var scenario: UIScenario?
    var forcesLightAppearance: Bool

    init(arguments: [String]) {
        func value(after flag: String) -> String? {
            guard let i = arguments.firstIndex(of: flag), i + 1 < arguments.count else { return nil }
            return arguments[i + 1]
        }
        let enabledValue = value(after: Self.flag)?.lowercased()
        isEnabled = arguments.contains(Self.flag)
            && enabledValue != "no" && enabledValue != "0" && enabledValue != "false"
        scenario = isEnabled ? value(after: Self.scenarioFlag).flatMap(UIScenario.init(rawValue:)) : nil
        forcesLightAppearance = isEnabled && value(after: Self.appearanceFlag)?.lowercased() == "light"
    }

    var photosRunning: Bool { scenario != .photosNotRunning }
    var libraryPath: String { Self.missingLibraryPath }

    /// The in-memory library: asset UUID and its keywords, oldest first.
    var assets: [(uuid: String, keywords: Set<String>)] {
        switch scenario {
        case .badLibraryPath:
            return []
        case .noKeywords:
            return (1...3).map { (uuid: "UITEST-ASSET-\($0)", keywords: Set<String>()) }
        default:
            return [
                (uuid: "UITEST-ASSET-1", keywords: ["Sports - Football", "BYU"]),
                (uuid: "UITEST-ASSET-2", keywords: ["Sports - Football"]),
                (uuid: "UITEST-ASSET-3", keywords: ["BYU"]),
                (uuid: "UITEST-ASSET-4", keywords: ["Funny"]),
                (uuid: "UITEST-ASSET-5", keywords: []),
            ]
        }
    }

    /// Same shape as `PhotosLibraryReader.readLibrary`. `badLibraryPath` really asks the reader
    /// to open the missing path, so the failure text is the reader's own.
    func librarySnapshot() -> (LibrarySnapshot?, String) {
        if scenario == .badLibraryPath { return PhotosLibraryReader.readLibrary(libraryPath) }
        var counts: [String: Int] = [:]
        var only: [String: Int] = [:]
        for a in assets {
            for k in a.keywords { counts[k, default: 0] += 1 }
            if a.keywords.count == 1, let k = a.keywords.first { only[k, default: 0] += 1 }
        }
        return (LibrarySnapshot(counts: counts, onlyCounts: only), "")
    }

    func matches(_ filter: FilterExpression, keepAtMost: Int) -> FilterMatchResult {
        let issues = filter.validate()
        guard issues.isEmpty else { return .invalidFilter(issues) }
        if scenario == .badLibraryPath { return .failure(.libraryNotFound) }
        let hits = assets.filter { filter.matches($0.keywords) }
        return .success(FilterMatches(matchCount: hits.count, totalCount: assets.count,
                                      uuids: hits.prefix(keepAtMost).map { $0.uuid }))
    }

    func preview(_ filter: FilterExpression) -> FilterPreviewResult {
        switch matches(filter, keepAtMost: 12) {
        case .success(let m):
            return .success(FilterPreview(matchCount: m.matchCount, totalCount: m.totalCount, sampleIDs: m.uuids))
        case .invalidFilter(let issues): return .invalidFilter(issues)
        case .failure(let f): return .failure(f)
        }
    }

    /// Saved filters the UI tests start with.
    var seededFilters: [SavedFilter] {
        let base = Date(timeIntervalSinceReferenceDate: 0)
        var filters = [SavedFilter(name: "Football", expression: .has("Sports - Football"), createdAt: base)]
        if scenario == .missingKeywordWarning {
            filters.append(SavedFilter(name: "Retired keyword",
                                       expression: .and([.has("BYU"), .has("Retired Keyword")]),
                                       createdAt: base.addingTimeInterval(1)))
        }
        return filters
    }

    /// A saved filter library in a fresh temporary folder, seeded with `seededFilters`.
    /// The user's real saved filters file is never opened.
    @MainActor
    func makeSavedFilterLibrary() -> SavedFilterLibrary {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("PhotoTaggerUITests-\(UUID().uuidString)", isDirectory: true)
        let store = SavedFilterStore(fileURL: folder.appendingPathComponent(SavedFilterStore.fileName))
        try? store.save(seededFilters)
        return SavedFilterLibrary(store: store)
    }
}

/// Album scripting for UI tests: answers like Photos would ("no such album", then "ok") without
/// running osascript, so album creation can be exercised end to end with nothing written.
nonisolated struct UITestPhotosScripting: PhotosScripting {
    func run(_ source: String, timeout: Double) async -> (out: String, err: String) {
        source.contains("exists album") && source.contains(") as text") ? ("false", "") : ("ok", "")
    }
}