import SwiftUI
import AppKit
import Combine

// MARK: - Model ---------------------------------------------------------------

struct SelectedItem: Equatable {
    let id: String
    var keywords: [String]
    var filename: String? = nil
}

/// A cached image is associated with its Photos ID, including when unavailable.
struct SelectionThumbnail: Identifiable {
    let id: String
    let filename: String?
    let image: NSImage?
}

struct LocalSelectionPreview: Equatable {
    private(set) var id: String?

    mutating func select(_ id: String, in items: [SelectedItem], state: SelectionReadState) {
        guard state == .valid, items.contains(where: { $0.id == id }) else { return }
        self.id = id
    }

    mutating func reconcile(items: [SelectedItem], state: SelectionReadState) {
        guard state != .refreshing else { return }
        if state != .valid || !items.contains(where: { $0.id == id }) { id = nil }
    }
}

enum KeywordState: Equatable { case none, some, all }

struct TagCount: Identifiable {
    let name: String
    let count: Int
    var id: String { name }
}

struct UndoStep {
    let id = UUID()
    let label: String
    var previous: [(String, [String])]   // item id → keyword list before the change
}

struct LibrarySnapshot: Sendable {
    var counts: [String: Int]        // keyword → number of photos
    var onlyCounts: [String: Int]    // keyword → photos whose ONLY keyword is this
}

@MainActor
final class TaggerModel: ObservableObject {
    @Published private(set) var items: [SelectedItem] = []
    @Published private(set) var selectionReadState: SelectionReadState = .refreshing
    @Published private(set) var selCounts: [String: Int] = [:]
    /// One slot per selected item (in selection order, first 8). A nil slot is an unavailable
    /// thumbnail; keeping it preserves the selection accounting instead of silently dropping it.
    @Published private(set) var thumbSlots: [NSImage?] = []
    @Published private(set) var selectionThumbnails: [SelectionThumbnail] = []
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

    @Published private(set) var busy = false
    // Background reads share the operation lock without changing visible busy controls.
    private var selectionPollInFlight = false
    private let keywordTestTransport: (any KeywordMetadataTestTransport)?
    private let keywordTestJournalURL: URL?
    @Published private var pendingWrites: [String: PendingKeywordWrite] = [:]
    @Published private(set) var lastKeywordWriteResult: KeywordWriteResult?
    private var journalLoaded = false
    @Published private var journalError: String?
    @Published private(set) var keywordFeedback: KeywordOperationFeedback?
    @Published private(set) var lastRecoveryFeedback: KeywordOperationFeedback?
    @Published private(set) var keywordRecoveryHistory: [KeywordOperationFeedback] = []
    @Published private(set) var keywordFeedbackStatus: String = ""
    private var keywordReadDiagnostics: [String] = []
    var keywordJournalError: String? { journalError }
    var hasKeywordRecovery: Bool { !pendingWrites.isEmpty || journalError != nil }
    var canUndoKeywordOperation: Bool { !busy && !undoStack.isEmpty }
    func dismissKeywordFeedback() { keywordFeedback = nil }
    private func publishKeywordFeedback(_ operation: KeywordOperation, _ result: KeywordWriteResult) {
        let feedback = KeywordOperationFeedback(operation: operation, result: result)
        keywordFeedbackStatus = status
        keywordFeedback = feedback
        if operation == .recovery {
            lastRecoveryFeedback = feedback
            keywordRecoveryHistory.append(feedback)
        }
    }

    var unresolvedKeywordWriteCount: Int { pendingWrites.count }
    private let thumbnailLoader = ThumbnailLoader()
    private let albums: AlbumBuilder
    /// Where settings (recent tags, extra keywords, library path) are kept. A throwaway suite
    /// under `-uiTesting`, so UI tests never read or change the user's real settings.
    private let defaults: UserDefaults
    private let hostedDefaults: HostedDefaults?
    private var hostedItems: [SelectedItem]?
    #if DEBUG
    var hostedNewKeywordWaiting: (() -> Void)?
    #endif
    private let rejectHostedWrites: Bool
    private(set) var hostedMetadataAttempts = 0
    /// Set when launched with `-uiTesting`: Photos and the library database are replaced by
    /// in-memory fakes, so nothing launches Photos, runs AppleScript or reads the real library.
    let uiTest: UITestLaunch?
    let executionMode: AppExecutionMode

    /// Explicit native QA is an extension of the existing fake-service path. Its own defaults
    /// suite and recorder are required; any setup error leaves the model isolated and inert.
    #if DEBUG
    private let nativeQALaunch: NativeQALaunch?
    private var nativeQARecorder: NativeQAWriteRecorder?
    @Published private(set) var nativeQAFixture: NativeQAFixtureKind = .sixMixed
    @Published private(set) var nativeQAError: String?
    private(set) var nativeQAMetadataWriteAttempts = 0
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
        executionMode: AppExecutionMode = .current,
        nativeQAArguments: [String]? = nil,
        nativeQARecorderFileURL: URL? = nil,
        nativeQADefaultsSuite: String? = nil,
        hostedItems: [SelectedItem]? = nil,
        rejectHostedWrites: Bool = false,
        keywordTestTransport: (any KeywordMetadataTestTransport)? = nil,
        keywordTestJournalURL: URL? = nil
    ) {
        let executionMode = AppExecutionMode.current == .hostedXCTest ? .hostedXCTest : executionMode
        self.executionMode = executionMode
        self.hostedItems = executionMode == .hostedXCTest ? hostedItems : nil
        self.rejectHostedWrites = rejectHostedWrites
        self.keywordTestTransport = executionMode == .hostedXCTest ? keywordTestTransport : nil
        self.keywordTestJournalURL = executionMode == .hostedXCTest ? keywordTestJournalURL : nil
        let hosted = executionMode == .hostedXCTest ? HostedDefaults() : nil
        hostedDefaults = hosted
        #if DEBUG
        let requestedNativeQA = NativeQALaunch(arguments: nativeQAArguments ?? ProcessInfo.processInfo.arguments)
        let explicitHostedFixture = executionMode == .hostedXCTest && nativeQAArguments != nil
        let qa = (executionMode == .nativeQA || explicitHostedFixture) && requestedNativeQA.isEnabled
            ? requestedNativeQA : nil
        nativeQALaunch = qa
        #endif
        #if DEBUG
        let canUseExplicitNativeQAFixture = qa != nil
        #else
        let canUseExplicitNativeQAFixture = false
        #endif
        let testing: UITestLaunch?
        if executionMode == .hostedXCTest && !launch.isEnabled && !canUseExplicitNativeQAFixture {
            testing = UITestLaunch(arguments: ["Photo Tagger", "-uiTesting", "YES"])
        } else {
            #if DEBUG
            testing = executionMode == .blockedTestLaunch ? nil : (launch.isEnabled ? launch : nil)
            #else
            testing = nil
            #endif
        }

        var initializationError: String?
        #if DEBUG
        var recorder: NativeQAWriteRecorder?
        #endif
        var store: UserDefaults = .standard
        if let hosted {
            store = hosted.defaults
        } else if testing != nil {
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
            if let hosted {
                store = hosted.defaults
            } else if let suite = UserDefaults(suiteName: nativeQADefaultsSuite ?? NativeQALaunch.defaultsSuite) {
                store = suite
            } else {
                store = UserDefaults()
                initializationError = "The dedicated QA preferences suite could not be opened."
            }
            do {
                if executionMode == .hostedXCTest {
                    let url = nativeQARecorderFileURL ?? FileManager.default.temporaryDirectory
                        .appendingPathComponent("PhotoTagger-Hosted-\(UUID().uuidString).jsonl")
                    recorder = try NativeQAWriteRecorder(fileURL: url)
                } else {
                    recorder = try nativeQARecorderFileURL.map(NativeQAWriteRecorder.init(fileURL:))
                        ?? NativeQAWriteRecorder()
                }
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
            photosRunning = Self.livePhotosRunning()
        }
        #else
        if testing == nil {
            photosRunning = Self.livePhotosRunning()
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
            selectionReadState = .valid
            library = qa.fixture.librarySnapshot
            hasAttemptedLibraryRead = true
        }
        #endif
        _ = loadJournal()
        #if DEBUG
        // Synthetic, in-memory only. Never read or write the production recovery journal.
        if let qa, qa.seedPendingRecovery, nativeQAReady, let first = items.first {
            let keyword = "People - Synthetic Portrait"
            var updated = items
            if !updated[0].keywords.contains(keyword) { updated[0].keywords.append(keyword) }
            setItems(updated)
            let before = first.keywords.filter { $0 != keyword }
            let request = KeywordWriteRequest(id: first.id, before: before, after: updated[0].keywords)
            pendingWrites[first.id] = PendingKeywordWrite(request: request, label: "Synthetic recovery", undoID: nil)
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
            await pollSelectionOnce()
            tick += 1
            if tick % 30 == 0 { await refreshLibrary() }   // re-read counts about every 30 s
            try? await Task.sleep(for: .seconds(pollSeconds))
        }
    }

    /// Keep the last confirmed selection visible during a background read.
    /// Explicit operations wait for this read and then validate their own scope.
    func pollSelectionOnce() async {
        guard !busy, !selectionPollInFlight, !Task.isCancelled else { return }
        selectionPollInFlight = true
        defer { selectionPollInFlight = false }
        await fetchSelection(background: true)
    }

    // MARK: Selection

    /// UI tests: set once a (fake) album build has run, because a real build launches Photos.
    private var uiTestLaunchedPhotos = false

    private var photosRunning: Bool {
        if let uiTest { return uiTest.photosRunning || uiTestLaunchedPhotos }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true { return nativeQAReady }
        #endif
        return Self.livePhotosRunning()
    }

    private static func livePhotosRunning() -> Bool {
        guard PhotosBoundaryAudit.permit(.discovery) else { return false }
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
            let images: [NSImage?] = selection.prefix(8).enumerated().map { index, _ in
                nativeQAFixture.availableThumbnailIndexes.contains(index) ? Self.syntheticThumbnail(index: index) : nil
            }
            publishThumbnails(for: selection, images: images)
            return
        }
        #endif
        publishThumbnails(for: selection, images: selection.prefix(8).map { thumbnail(for: $0.id) })
    }

    private func publishThumbnails(for selection: [SelectedItem], images: [NSImage?]) {
        thumbSlots = images
        selectionThumbnails = zip(selection.prefix(8), images).map { item, image in
            SelectionThumbnail(id: item.id, filename: item.filename, image: image)
        }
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

    private func setSelectionReadState(_ state: SelectionReadState) {
        if selectionReadState != state { selectionReadState = state }
    }

    private func fetchSelection(background: Bool = false) async {
        if !background || selectionReadState != .valid {
            setSelectionReadState(.refreshing)
        }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else {
                setSelectionReadState(.invalid)
                setItems([])
                status = "QA initialization error: \(nativeQAError ?? "unknown isolated QA failure")"
                return
            }
            setSelectionReadState(.valid)
            return
        }
        #endif
        if executionMode == .hostedXCTest, let hostedItems {
            PhotosBoundaryAudit.record(.selection, .synthetic)
            setItems(hostedItems)
            setSelectionReadState(.valid)
            return
        }
        let running = photosRunning
        if running != isPhotosRunning { isPhotosRunning = running }
        guard running else {
            setSelectionReadState(.invalid)
            setItems([])
            status = "Open Photos and select some photos."
            return
        }
        // UI tests: Photos is "running" with nothing selected; never run AppleScript.
        if uiTest != nil {
            PhotosBoundaryAudit.record(.selection, .synthetic)
            setItems([])
            setSelectionReadState(.valid)
            return
        }
        guard PhotosBoundaryAudit.permit(.selection) else {
            setSelectionReadState(.invalid)
            setItems([])
            return
        }
        let (out, err) = await PhotosAutomation.runOSA(PhotosAutomation.readSelectionScript, timeout: 10)
        if !err.isEmpty {
            setSelectionReadState(.invalid)
            // Don't keep showing (and tagging) a selection we can't confirm.
            setItems([])
            status = PhotosAutomation.friendlyError(err)
            return
        }
        if status.hasPrefix("Open Photos") || status.hasPrefix("Not allowed")
            || status.hasPrefix("Photos error") || status.hasPrefix("Photos isn't responding") {
            status = ""
        }
        let snapshot = PhotosAutomation.parseSelectionSnapshot(out)
        setItems(snapshot.items)
        setSelectionReadState(snapshot.state)
    }

    /// Manual "Refresh" button: re-read the selection right now.
    func forceRefresh() async {
        while busy || selectionPollInFlight { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }
        await fetchSelection()
    }

    // MARK: Tagging

    /// Click a button: add to all, or remove from all if every selected photo already has it.
    /// forceRemove: always remove (used by the ✕ on the "On selection" tags).
    func toggle(_ kw: String, forceRemove: Bool = false) async {
        while busy || selectionPollInFlight { try? await Task.sleep(for: .milliseconds(50)) }
        busy = true
        defer { busy = false }

        await fetchSelection()
        guard selectionReadState == .valid else { return }
        _ = await applyKeywordToCurrentSelection(kw, forceRemove: forceRemove)
    }

    private func applyKeywordToCurrentSelection(_ kw: String, forceRemove: Bool = false, forceAdd: Bool = false) async -> Bool {
        guard !items.isEmpty else { return false }

        let allHave = forceRemove || (!forceAdd && items.allSatisfy { $0.keywords.contains(kw) })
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
        guard !updates.isEmpty else { return true }

        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else {
                status = "QA initialization error: \(nativeQAError ?? "unknown isolated QA failure")"
                return false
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
                return false
            }
            if nativeQALaunch?.outcome == .rejected {
                status = "Synthetic keyword operation rejected."
                return false
            }
        }
        #endif
        let verb = allHave ? "Removed" : "Added"
        let old = Dictionary(uniqueKeysWithValues: previous)
        let requests = updates.map { KeywordWriteRequest(id: $0.0, before: old[$0.0] ?? [], after: $0.1) }
        let label = "\(verb) “\(kw)”"
        let result = await performKeywordWrites(requests, label: label)
        let changed = requests.filter { result.assets[$0.id] == .changed }
        if !changed.isEmpty {
            pushUndo(UndoStep(label: "\(label) on \(changed.count)", previous: changed.map { ($0.id, $0.before) }),
                     expected: Dictionary(uniqueKeysWithValues: changed.map { ($0.id, $0.after) }))
            if !allHave { noteRecent(kw) }
            status = "\(verb) “\(kw)” on \(changed.count) item(s)"
        }
        if !result.allSatisfied && !(executionMode == .hostedXCTest && rejectHostedWrites) {
            status = "Some keyword changes could not be verified. Check the affected photos before trying again."
        }
        publishKeywordFeedback(.tag, result)
        await fetchSelection()
        scheduleLibraryRefresh()
        return result.allSatisfied
    }

    func undo() async {
        while busy || selectionPollInFlight {
            if Task.isCancelled { return }
            try? await Task.sleep(for: .milliseconds(50))
        }
        guard !Task.isCancelled else { return }
        busy = true
        defer { busy = false }
        guard let step = undoStack.last else { return }
        // Verify against the recorded post-write state before restoring anything.
        let requests = step.previous.map {
            KeywordWriteRequest(id: $0.0, before: [], after: $0.1)
        }
        // Undo must use the value actually written as its expected baseline.
        let expected = undoExpected[step.id] ?? [:]
        let guarded = requests.compactMap { request -> KeywordWriteRequest? in
            guard let before = expected[request.id] else { return nil }
            return KeywordWriteRequest(id: request.id, before: before, after: request.after)
        }
        let result = await performKeywordWrites(guarded, label: step.label, undoID: step.id)
        let resolved = Set(result.assets.compactMap { $0.value.satisfied ? $0.key : nil })
        removeUndoAssets(resolved, stepID: step.id)
        status = resolved.count == step.previous.count
            ? "Undid: \(step.label)"
            : "Undo was incomplete. Unresolved photos remain in history."
        publishKeywordFeedback(.undo, result)
        await fetchSelection()
        scheduleLibraryRefresh()
    }

    private func storeKeyword(_ kw: String) {
        if !allKeywords.contains(kw) {
            if executionMode.isolatesPhotosServices { PhotosBoundaryAudit.record(.persistence, .synthetic) }
            extraKeywords.append(kw)
            defaults.set(extraKeywords, forKey: "extraKeywords")
        }
    }

    /// Validate after acquiring the same serialization used by tagging. The
    /// validated selection is used directly for the write.
    func addNewKeyword(_ raw: String, expectedIDs: Set<String>) async -> Bool {
        let kw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty, !expectedIDs.isEmpty else { return false }
        while busy || selectionPollInFlight {
            if Task.isCancelled { return false }
            #if DEBUG
            if executionMode == .hostedXCTest { hostedNewKeywordWaiting?() }
            #endif
            try? await Task.sleep(for: .milliseconds(50))
        }
        guard !Task.isCancelled else { return false }
        busy = true
        defer { busy = false }
        await fetchSelection()
        guard NewKeywordIntent.validIDs(items, state: selectionReadState) == expectedIDs else { return false }
        if state(of: kw) != .all {
            guard await applyKeywordToCurrentSelection(kw, forceAdd: true) else { return false }
        }
        storeKeyword(kw)
        return true
    }

    /// Vocabulary only. This operation never reads or changes photo metadata.
    func createKeywordWithoutApplying(_ raw: String) -> Bool {
        let kw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !kw.isEmpty else { return false }
        storeKeyword(kw)
        return true
    }

    // Preserve the existing programmatic entry point with an immutable target.
    func addNewKeyword(_ raw: String) async {
        guard let ids = NewKeywordIntent.validIDs(items, state: selectionReadState) else {
            if selectionReadState == .valid && items.isEmpty { _ = createKeywordWithoutApplying(raw) }
            return
        }
        _ = await addNewKeyword(raw, expectedIDs: ids)
    }

    /// Review and Tag share the same verified write path and Undo history.
    func applyReviewKeywords(_ changes: [ReviewKeywordChange]) async -> [String: ReviewOutcome] {
        guard !changes.isEmpty else { return [:] }
        if uiTest != nil && hostedItems == nil {
            return Dictionary(changes.map { ($0.assetID, .failed("UI testing: Photos isn't changed.")) }, uniquingKeysWith: { first, _ in first })
        }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            return Dictionary(changes.map { ($0.assetID, .failed("Isolated QA: Review Center writes are disabled.")) }, uniquingKeysWith: { first, _ in first })
        }
        #endif
        while busy || selectionPollInFlight {
            if Task.isCancelled { return [:] }
            try? await Task.sleep(for: .milliseconds(50))
        }
        guard !Task.isCancelled else { return [:] }
        busy = true
        defer { busy = false }
        let requests = changes.map { KeywordWriteRequest(id: $0.assetID, before: $0.before, after: $0.after) }
        let result = await performKeywordWrites(requests, label: "Review keyword changes")
        publishKeywordFeedback(.review, result)
        let changed = requests.filter { result.assets[$0.id] == .changed }
        if !changed.isEmpty {
            pushUndo(UndoStep(label: "Review: \(changed.count) photo(s)", previous: changed.map { ($0.id, $0.before) }),
                     expected: Dictionary(uniqueKeysWithValues: changed.map { ($0.id, $0.after) }))
        }
        var outcomes: [String: ReviewOutcome] = [:]
        for change in changes {
            if result.assets[change.assetID] == .changed {
                outcomes[change.assetID] = .applied(added: change.added)
            } else if result.assets[change.assetID] == .alreadyDesired {
                outcomes[change.assetID] = .skipped
            } else if result.assets[change.assetID] == .uncertain {
                outcomes[change.assetID] = .uncertain("Verify pending changes before applying again.")
            } else {
                outcomes[change.assetID] = .failed("Keyword change was not verified. Check the photo before retrying.")
            }
        }
        await fetchSelection()
        scheduleLibraryRefresh()
        return outcomes
    }

    private func readKeywordMetadata(_ ids: [String]) async -> [String: [String]] {
        if let keywordTestTransport { return await keywordTestTransport.read(ids) }
        if executionMode == .hostedXCTest, let hostedItems {
            return Dictionary(hostedItems.filter { ids.contains($0.id) }.map { ($0.id, $0.keywords) }, uniquingKeysWith: { first, _ in first })
        }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else { return [:] }
            return Dictionary(items.filter { ids.contains($0.id) }.map { ($0.id, $0.keywords) }, uniquingKeysWith: { first, _ in first })
        }
        #endif
        guard !executionMode.isolatesPhotosServices, uiTest == nil else { return [:] }
        let read = await PhotosKeywordMetadata.read(ids)
        keywordReadDiagnostics.append(contentsOf: read.diagnostics)
        return read.values
    }

    private func writeKeywordMetadata(_ requests: [KeywordWriteRequest]) async -> String? {
        if let keywordTestTransport { return await keywordTestTransport.write(requests) }
        if executionMode == .hostedXCTest, hostedItems != nil {
            hostedMetadataAttempts += 1
            PhotosBoundaryAudit.record(.metadata, .synthetic)
            guard !rejectHostedWrites else {
                status = "Synthetic metadata rejected."
                return nil
            }
            let replacements = Dictionary(requests.map { ($0.id, $0.after) }, uniquingKeysWith: { first, _ in first })
            hostedItems = hostedItems?.map { item in
                var updated = item
                updated.keywords = replacements[item.id] ?? item.keywords
                return updated
            }
            setItems(hostedItems ?? [])
            return nil
        }
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            guard nativeQAReady else { return "Isolated QA is unavailable." }
            nativeQAMetadataWriteAttempts += 1
            let replacements = Dictionary(requests.map { ($0.id, $0.after) }, uniquingKeysWith: { first, _ in first })
            setItems(items.map { item in
                var updated = item
                updated.keywords = replacements[item.id] ?? item.keywords
                return updated
            })
            return nil
        }
        #endif
        guard !executionMode.isolatesPhotosServices, uiTest == nil, PhotosBoundaryAudit.permit(.metadata) else {
            return "Metadata writes are unavailable in this execution mode."
        }
        return await PhotosKeywordMetadata.write(requests)
    }

    private var undoExpected: [UUID: [String: [String]]] = [:]

    private func journalURL() throws -> URL {
        if let keywordTestJournalURL { return keywordTestJournalURL }
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        let folder = support.appendingPathComponent("Photo Tagger", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("keyword-reconciliation.json")
    }

    private func loadJournal() -> Bool {
        if journalLoaded { return journalError == nil }
        journalLoaded = true
        guard keywordTestJournalURL != nil || (!executionMode.isolatesPhotosServices && !isIsolated) else { return true }
        do {
            let url = try journalURL()
            if FileManager.default.fileExists(atPath: url.path) {
                let entries = try JSONDecoder().decode([String: PendingKeywordWrite].self, from: Data(contentsOf: url))
                guard entries.allSatisfy({ $0.key == $0.value.request.id }) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                pendingWrites = entries
            }
            return true
        } catch {
            journalError = "The keyword recovery journal could not be read. Writes are blocked."
            return false
        }
    }

    private func saveJournal(_ entries: [String: PendingKeywordWrite]) -> Bool {
        guard keywordTestJournalURL != nil || (!executionMode.isolatesPhotosServices && !isIsolated) else { return true }
        do {
            let data = try JSONEncoder().encode(entries)
            try data.write(to: journalURL(), options: .atomic)
            return true
        } catch {
            journalError = "The keyword recovery journal could not be saved. Writes are blocked."
            return false
        }
    }

    /// Must run under the operation lock. Journal intent before sending any write.
    private func performKeywordWrites(_ requests: [KeywordWriteRequest], label: String,
                                      undoID: UUID? = nil) async -> KeywordWriteResult {
        keywordReadDiagnostics = []
        var result = await executeKeywordWrites(requests, label: label, undoID: undoID)
        result.requests = Dictionary(requests.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        result.diagnostics = keywordReadDiagnostics
        lastKeywordWriteResult = result
        return result
    }

    private func executeKeywordWrites(_ requests: [KeywordWriteRequest], label: String,
                                       undoID: UUID?) async -> KeywordWriteResult {
        var result = KeywordWriteResult()
        let ids = requests.map(\.id)
        let separators = CharacterSet(charactersIn: "\u{1E}\u{1F}")
        let safe = requests.allSatisfy { request in
            ([request.id] + request.before + request.after).allSatisfy {
                $0.rangeOfCharacter(from: separators) == nil
            }
        }
        guard safe, Set(ids).count == ids.count, ids.allSatisfy({ !$0.isEmpty }),
              loadJournal() else {
            for id in ids { result.assets[id] = .blocked }
            result.error = journalError ?? "Invalid or duplicate photo IDs."
            return result
        }
        let observed = await readKeywordMetadata(ids)
        var eligible: [KeywordWriteRequest] = []
        for request in requests {
            if pendingWrites[request.id] != nil {
                result.assets[request.id] = .blocked
            } else if let outcome = KeywordReconciliation.preflight(request, observed: observed[request.id]) {
                result.assets[request.id] = outcome
            } else {
                eligible.append(request)
            }
        }
        guard !eligible.isEmpty else { return result }
        var journal = pendingWrites
        for request in eligible {
            journal[request.id] = PendingKeywordWrite(request: request, label: label, undoID: undoID)
        }
        guard saveJournal(journal) else {
            for request in eligible { result.assets[request.id] = .blocked }
            result.error = journalError
            return result
        }
        pendingWrites = journal
        let error = await writeKeywordMetadata(eligible)
        let after = await readKeywordMetadata(eligible.map(\.id))
        result.error = error
        var remaining = pendingWrites
        for request in eligible {
            let outcome = KeywordReconciliation.verify(request, observed: after[request.id], interrupted: error != nil)
            result.assets[request.id] = outcome
            if outcome != .uncertain { remaining.removeValue(forKey: request.id) }
        }
        if saveJournal(remaining) {
            pendingWrites = remaining
        } else {
            for request in eligible { result.assets[request.id] = .uncertain }
            result.error = journalError
        }
        return result
    }

    /// Explicit read-only reconciliation. Call only after the interrupted Photos operation
    /// has settled. It never resubmits a write.
    func reconcilePendingKeywordWrites() async -> KeywordWriteResult {
        var result = await executeKeywordReconciliation()
        result.diagnostics = keywordReadDiagnostics
        lastKeywordWriteResult = result
        publishKeywordFeedback(.recovery, result)
        return result
    }

    private func executeKeywordReconciliation() async -> KeywordWriteResult {
        while busy || selectionPollInFlight {
            if Task.isCancelled { return KeywordWriteResult(error: "Cancelled.") }
            try? await Task.sleep(for: .milliseconds(50))
        }
        guard !Task.isCancelled else { return KeywordWriteResult(error: "Cancelled.") }
        busy = true
        defer { busy = false }
        keywordReadDiagnostics = []
        guard loadJournal() else { return KeywordWriteResult(error: journalError) }
        let entries = pendingWrites
        let observed = await readKeywordMetadata(Array(entries.keys))
        var result = KeywordWriteResult()
        result.requests = entries.mapValues(\.request)
        var remaining = entries
        var restored: [UUID: Set<String>] = [:]
        var forward: [String: [KeywordWriteRequest]] = [:]
        for (id, entry) in entries {
            let outcome = KeywordReconciliation.verify(entry.request, observed: observed[id], interrupted: false)
            result.assets[id] = outcome
            guard outcome != .uncertain else { continue }
            remaining.removeValue(forKey: id)
            if outcome == .changed {
                if let undoID = entry.undoID { restored[undoID, default: []].insert(id) }
                else { forward[entry.label, default: []].append(entry.request) }
            }
        }
        guard saveJournal(remaining) else {
            return KeywordWriteResult(assets: entries.mapValues { _ in .uncertain }, error: journalError)
        }
        pendingWrites = remaining
        for (id, assets) in restored { removeUndoAssets(assets, stepID: id) }
        for (label, requests) in forward {
            pushUndo(UndoStep(label: "\(label) on \(requests.count)", previous: requests.map { ($0.id, $0.before) }),
                     expected: Dictionary(uniqueKeysWithValues: requests.map { ($0.id, $0.after) }))
        }
        return result
    }

    private func removeUndoAssets(_ ids: Set<String>, stepID: UUID) {
        guard !ids.isEmpty, let index = undoStack.firstIndex(where: { $0.id == stepID }) else { return }
        undoStack[index].previous.removeAll { ids.contains($0.0) }
        for id in ids { undoExpected[stepID]?.removeValue(forKey: id) }
        if undoStack[index].previous.isEmpty {
            undoStack.remove(at: index)
            undoExpected.removeValue(forKey: stepID)
        }
    }

    /// Changes only a hosted fixture owned by this model.
    func setHostedFixtureSelection(_ selection: [SelectedItem]) {
        guard executionMode == .hostedXCTest, hostedItems != nil else { return }
        hostedItems = selection
        setItems(selection)
        selectionReadState = .valid
    }

    #if DEBUG
    func withHostedOperationLock(_ operation: @MainActor () async -> Void) async {
        guard executionMode == .hostedXCTest, !busy else { return }
        busy = true
        defer { busy = false }
        await operation()
    }
    #endif

    private func pushUndo(_ step: UndoStep, expected: [String: [String]]) {
        undoExpected[step.id] = expected
        undoStack.append(step)
        if undoStack.count > 20 {
            let removed = undoStack.removeFirst()
            undoExpected.removeValue(forKey: removed.id)
        }
    }

    private func noteRecent(_ kw: String) {
        if executionMode.isolatesPhotosServices { PhotosBoundaryAudit.record(.persistence, .synthetic) }
        recent.removeAll { $0 == kw }
        recent.insert(kw, at: 0)
        if recent.count > recentLimit { recent = Array(recent.prefix(recentLimit)) }
        defaults.set(recent, forKey: "recent")
    }

    func clearRecent() {
        if executionMode.isolatesPhotosServices { PhotosBoundaryAudit.record(.persistence, .synthetic) }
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
            PhotosBoundaryAudit.record(.database, .synthetic)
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
        if executionMode == .hostedXCTest, let hostedItems {
            uuids = hostedItems.filter { $0.keywords == [kw] }.map(\.id)
        } else if uiTest != nil {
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
    func openFilterWorkQueue(named rawName: String, filter: FilterExpression, albumName: String? = nil) async -> Bool {
        #if DEBUG
        if nativeQALaunch?.isEnabled == true {
            status = "Isolated QA: Photos album operations are disabled."
            return false
        }
        #endif
        let baseName = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !baseName.isEmpty, !isCreatingAlbum else { return false }
        let name = albumName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? Self.workQueueAlbumName(for: baseName)
        guard !name.isEmpty else { return false }
        isCreatingAlbum = true
        defer { isCreatingAlbum = false }

        while busy || selectionPollInFlight { try? await Task.sleep(for: .milliseconds(50)) }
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
        let result = await albums.createNew(name: name, uuids: matches.uuids) { added, total in
            await MainActor.run { self.status = AlbumStatus.progressMessage(name: name, added: added, total: total) }
        }
        switch result {
        case .failure(let failure):
            status = failure.message
            return false
        case .success(let r):
            if r.failed == 0 && matches.withoutID == 0 { await albums.revealCreated(r) }
            let skipped = matches.withoutID > 0 ? " (\(matches.withoutID) without a Photos ID skipped)" : ""
            status = "Queue “\(name)” has \(r.added) item(s)\(skipped). Select them in Photos to tag."
            return r.failed == 0 && matches.withoutID == 0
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
        while busy || selectionPollInFlight { try? await Task.sleep(for: .milliseconds(50)) }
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
        let result = await albums.createNew(name: name, uuids: matches.uuids) { added, total in
            await MainActor.run { self.status = AlbumStatus.progressMessage(name: name, added: added, total: total) }
        }
        switch result {
        case .failure(let failure):
            status = failure.message
        case .success(let r):
            if r.failed == 0 { await albums.revealCreated(r) }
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

    /// Same shape as `PhotosLibraryReader.readLibrary`. The failure scenario is represented
    /// locally so hosted XCTest never delegates to the production reader.
    func librarySnapshot() -> (LibrarySnapshot?, String) {
        if scenario == .badLibraryPath {
            return (nil, "HOSTED_XCTEST_ISOLATION:LIBRARY_ACCESS_REJECTED; scenario=badLibraryPath")
        }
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
