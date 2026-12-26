//  PhotoTaggerApp.swift  —  v4  (time limits so a slow Photos can't freeze it; Refresh button)
//  Photo Tagger — a big, always-on-top keyword grid for Apple Photos.
//
//  What it does
//  • Floating panel that never steals focus from Photos: select in Photos, click a tag, repeat.
//  • Every keyword is a wide button with its full name and photo count, grouped under headers.
//      Filled = all selected photos have it · Outline = some do · Gray = none
//  • Recent row at the top (last 10 tags you added).
//  • Undo (last 20 actions).
//  • Keyword list + counts read live from your Photos library (no list to maintain).
//  • Work queues: right-click any tag → "Work queue: only <tag>" builds an album of every photo
//    whose ONLY keyword is that tag (e.g. the BYU-only photos) and opens it in Photos.
//  • Thumbnails of the current selection, and S / M / L button sizes.
//  • Adding "X - Something" removes a bare "X" umbrella (except those in keepUmbrellas).
//
//  Setup is the same as before (App Sandbox OFF). Notes at the bottom.

import SwiftUI
import AppKit
import Combine
import SQLite3

// MARK: - Settings ------------------------------------------------------------

/// Default library location. Change it in the app with the gear menu › Choose Library…
let defaultLibraryPath = "/Volumes/X9 Pro/Photos Library.photoslibrary"

/// Your rule: adding "X - Something" removes a bare "X".
let stripUmbrellas = true
/// Umbrellas that are never auto-removed.
let keepUmbrellas: Set<String> = ["Pro Pics"]
/// Sections shown first (after Recent). The rest follow alphabetically.
let pinnedSections = ["Sports", "Other"]
/// Seconds between checks of Photos' selection.
let pollSeconds: Double = 1.0
/// How many tags the Recent row remembers.
let recentLimit = 10

/// Backup list, used only if the library database can't be read.
let fallbackKeywords: [String] = [
    "9/11", "AI Generated", "Album Art (Music/Book/Movie/TV Show)", "Anxiety", "Apple", "BRHS", "BYU", "Books",
    "Challenge Coins", "Charlie Kirk", "Church", "Church - Christofferson", "Church - Elder Bednar",
    "Church - Elder Eyring", "Church - Elder Holland", "Church - Elder Kearon", "Church - Elder Rasband",
    "Church - Elder Stevenson", "Church - Elder Uchtdorf", "Church - Jesus Christ", "Church - President Benson",
    "Church - President Hinckley", "Church - President Monson", "Church - President Nelson",
    "Church - President Oaks", "Church - Temples", "Cosmo", "Drone", "Family Pics - Saved Extended Family Photos",
    "Funny", "Funny - AI Music", "Funny - Bloopers", "Funny - Fails", "Funny - Fart", "Funny - Impressions",
    "Funny - In Sync", "Funny - Movie / TV Clip", "Funny - News Clips", "Funny - Skits", "Gender", "Generational",
    "Holiday - Birthday", "Holiday - Christmas", "Holiday - Easter", "Holiday - Father's Day", "Holiday - Halloween",
    "Holiday - Independence Day", "Holiday - Labor Day", "Holiday - MLK Day", "Holiday - Memorial Day",
    "Holiday - Mother's Day", "Holiday - New Years Day", "Holiday - Pioneer Day", "Holiday - Presidents Day",
    "Holiday - Thanksgiving", "Holiday - Valentine's Day", "Holiday - Veteran's Day", "Informational Images",
    "Journal Entry", "Life Advice", "Meme (Picture with Words)", "Military", "Motivational", "Movie Promo / Info",
    "Music", "Music - Cool Use of a Song", "Music - Dancing", "Music - Guitar", "Music - Music Video",
    "Music - Performance", "Music - Piano", "Music - Reaction / Feeling", "Music - Remixing / DJ Work",
    "Music - Singing", "Music - Top Hits", "My Selections", "Neat / Cool / Awesome / Fun", "News", "Nikon",
    "Nostalgia", "Older Pictures of Mine", "Patriotic", "Photography - All Things", "Photoshop Tips", "Police",
    "Politics", "Pro Pics", "Pro Pics - Animals", "Pro Pics - Baptism Photos", "Pro Pics - Bridals",
    "Pro Pics - Class Royalty", "Pro Pics - Dance Pictures", "Pro Pics - Department Pictures", "Pro Pics - Drone",
    "Pro Pics - Emergency Vehicles", "Pro Pics - Family Pictures", "Pro Pics - Fighter Jets",
    "Pro Pics - Landscapes", "Pro Pics - Nature", "Pro Pics - Parade", "Pro Pics - Portraits",
    "Pro Pics - Senior Pictures", "Pro Pics - Temple Photography", "Pro Pics - Weddings", "Products / Shopping",
    "Quote", "Race / Racism", "Recipes / Food", "Saved Photo", "Saved Video", "Sorenson / Estrada", "South Summit",
    "Sports - Baseball", "Sports - Basketball - Men's", "Sports - Basketball - Women's", "Sports - Cheerleading",
    "Sports - Cheerleading / Dance", "Sports - Dance", "Sports - Football", "Sports - Golf", "Sports - Lacrosse",
    "Sports - Rodeo", "Sports - Soccer - Men's", "Sports - Soccer - Women's", "Sports - Softball",
    "Sports - Swimming", "Sports - Tennis", "Sports - Track and Field", "Sports - Volleyball - Men's",
    "Sports - Volleyball - Women's", "Sports - Wrestling", "Text Threads - Family", "Text Threads - Photography",
    "Text Threads - Work", "Travel Inspiration", "Twisted Sugar", "Utah Jazz", "Utes", "Wallpaper",
]

// MARK: - App + floating panel ------------------------------------------------

@main
struct PhotoTaggerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    var body: some Scene {
        Settings { EmptyView() }
    }
}

/// Lets the first click on a button work even though the panel isn't the active window.
final class FirstMouseHostingView: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: NSPanel?
    private let model = TaggerModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 1000, height: 900),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .nonactivatingPanel],
            backing: .buffered, defer: false)
        p.title = "Photo Tagger"
        p.level = .floating
        p.isFloatingPanel = true
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true      // only takes keyboard focus for the text fields
        p.collectionBehavior = [.fullScreenAuxiliary]
        p.minSize = NSSize(width: 600, height: 400)
        p.contentView = FirstMouseHostingView(rootView: AnyView(ContentView().environmentObject(model)))
        if !p.setFrameUsingName("PhotoTaggerPanel") { p.center() }
        p.setFrameAutosaveName("PhotoTaggerPanel")
        p.orderFrontRegardless()
        panel = p
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panel?.orderFrontRegardless()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

// MARK: - Keyword grouping ----------------------------------------------------

/// Text before the first " - ", e.g. "Sports" for "Sports - Football".
func groupPrefix(_ k: String) -> String? {
    guard let r = k.range(of: " - ") else { return nil }
    let p = String(k[..<r.lowerBound])
    return p.isEmpty ? nil : p
}

struct KeywordSection: Identifiable {
    let title: String
    let keywords: [String]
    var id: String { title }
}

func buildSections(_ keywords: [String]) -> [KeywordSection] {
    var prefixCounts: [String: Int] = [:]
    for k in keywords { if let p = groupPrefix(k) { prefixCounts[p, default: 0] += 1 } }
    let groups = Set(prefixCounts.filter { $0.value >= 2 }.map(\.key))

    var bySection: [String: [String]] = [:]
    for k in keywords {
        let section: String
        if let p = groupPrefix(k), groups.contains(p) { section = p }
        else if groups.contains(k) { section = k }
        else { section = "Other" }
        bySection[section, default: []].append(k)
    }

    let titles = bySection.keys.sorted { a, b in
        let ia = pinnedSections.firstIndex(of: a) ?? Int.max
        let ib = pinnedSections.firstIndex(of: b) ?? Int.max
        if ia != ib { return ia < ib }
        return a.localizedCaseInsensitiveCompare(b) == .orderedAscending
    }
    return titles.map { t in
        let list = bySection[t]!.sorted { a, b in
            if a == t { return true }
            if b == t { return false }
            return a.localizedCaseInsensitiveCompare(b) == .orderedAscending
        }
        return KeywordSection(title: t, keywords: list)
    }
}

/// Button text: drop the section prefix so more of the name fits.
func displayLabel(_ k: String, section: String) -> String {
    if section == "Other" || section == "Recent" { return k }
    if k == section { return "\(section) (general)" }
    let pre = section + " - "
    return k.hasPrefix(pre) ? String(k.dropFirst(pre.count)) : k
}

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

    private var busy = false
    private var thumbCache: [String: NSImage] = [:]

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
        let (out, err) = await Self.runOSA(Self.readSelectionScript, timeout: 10)
        if !err.isEmpty {
            // Don't keep showing (and tagging) a selection we can't confirm.
            setItems([])
            status = Self.friendlyError(err)
            return
        }
        if status.hasPrefix("Open Photos") || status.hasPrefix("Not allowed")
            || status.hasPrefix("Photos error") || status.hasPrefix("Photos isn't responding") {
            status = ""
        }
        setItems(Self.parseSelection(out))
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
            let list = kws.map(Self.asQuote).joined(separator: ", ")
            src += "set keywords of media item id \(Self.asQuote(id)) to {\(list)}\n"
        }
        src += "end tell\nreturn \"ok\"\n"
        let (_, err) = await Self.runOSA(src, timeout: 60)
        if !err.isEmpty {
            status = err == "TIMEOUT"
                ? "Photos took too long to save the tags. Check the photos, then try again."
                : Self.friendlyError(err)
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
        let (snap, err) = await Task.detached { Self.readLibrary(path) }.value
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
        let uuids = await Task.detached { Self.onlyKeywordUUIDs(path, kw) }.value
        guard !uuids.isEmpty else {
            status = "No photos have only “\(kw)”. Nothing to queue."
            return
        }
        let name = "To Tag – \(kw) only"
        let q = Self.asQuote(name)

        var src = """
        tell application "Photos"
            try
                if exists album \(q) then delete album \(q)
            end try
            if not (exists album \(q)) then make new album named \(q)
        end tell
        return "ok"
        """
        var (_, err) = await Self.runOSA(src, timeout: 60)
        if !err.isEmpty { status = Self.friendlyError(err); return }

        // Add in chunks; if a chunk fails, add its items one by one
        let ids = uuids.map { $0 + "/L0/001" }
        var added = 0
        for start in stride(from: 0, to: ids.count, by: 100) {
            let chunk = Array(ids[start..<min(start + 100, ids.count)])
            let list = chunk.map { "media item id \(Self.asQuote($0))" }.joined(separator: ", ")
            src = "tell application \"Photos\" to add {\(list)} to album \(q)\nreturn \"ok\""
            (_, err) = await Self.runOSA(src, timeout: 60)
            if err.isEmpty {
                added += chunk.count
            } else {
                for id in chunk {
                    src = "tell application \"Photos\" to add {media item id \(Self.asQuote(id))} to album \(q)\nreturn \"ok\""
                    let (_, e) = await Self.runOSA(src, timeout: 15)
                    if e.isEmpty { added += 1 }
                }
            }
            status = "Building “\(name)”… \(added) of \(ids.count)"
        }

        _ = await Self.runOSA("tell application \"Photos\"\nactivate\nspotlight album \(q)\nend tell\nreturn \"ok\"")
        status = "Album “\(name)” has \(added) item(s). Tag them, then right-click the tag again to rebuild it."
    }

    // MARK: Thumbnails

    private func thumbnail(for id: String) -> NSImage? {
        if let img = thumbCache[id] { return img }
        let uuid = String(id.split(separator: "/").first ?? "")
        guard let c = uuid.first else { return nil }
        let base = libraryPath + "/resources/derivatives/"
        let candidates = [
            "\(c)/\(uuid)_1_105_c.jpeg", "\(c)/\(uuid)_1_102_o.jpeg", "\(c)/\(uuid)_1_100_o.jpeg",
            "\(c)/\(uuid)_1_102_a.jpeg", "\(c)/\(uuid)_4_5005_c.jpeg", "masters/\(c)/\(uuid)_4_5005_c.jpeg",
        ]
        for rel in candidates {
            let p = base + rel
            if FileManager.default.fileExists(atPath: p), let img = NSImage(contentsOfFile: p) {
                if thumbCache.count > 300 { thumbCache.removeAll() }
                thumbCache[id] = img
                return img
            }
        }
        return nil
    }

    // MARK: SQLite helpers (run off the main thread)

    nonisolated static func openDB(_ lib: String) -> OpaquePointer? {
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

    nonisolated static func rows(_ db: OpaquePointer, _ sql: String, _ binds: [String] = []) -> [[String]] {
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
    nonisolated static func joinInfo(_ db: OpaquePointer) -> (table: String, assetCol: String, kwCol: String)? {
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

    nonisolated static func readLibrary(_ lib: String) -> (LibrarySnapshot?, String) {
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

    nonisolated static func onlyKeywordUUIDs(_ lib: String, _ kw: String) -> [String] {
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

    // MARK: AppleScript plumbing (runs /usr/bin/osascript off the main thread)

    /// Runs an AppleScript. If Photos doesn't answer within `timeout` seconds the request is
    /// cancelled and err = "TIMEOUT", so one slow answer can never freeze the app.
    nonisolated static func runOSA(_ source: String, timeout: Double = 6) async -> (String, String) {
        await Task.detached {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            let inPipe = Pipe(), outPipe = Pipe(), errPipe = Pipe()
            p.standardInput = inPipe
            p.standardOutput = outPipe
            p.standardError = errPipe
            do { try p.run() } catch { return ("", error.localizedDescription) }

            // Use the plain Unix kill() rather than Process.terminate(), which can throw an
            // Objective-C exception (a crash) if the process finishes at the same moment.
            let pid = p.processIdentifier
            let killer = DispatchWorkItem { _ = kill(pid, SIGTERM) }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)

            inPipe.fileHandleForWriting.write(Data(source.utf8))
            try? inPipe.fileHandleForWriting.close()
            let out = outPipe.fileHandleForReading.readDataToEndOfFile()
            let err = errPipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            killer.cancel()

            if p.terminationReason == .uncaughtSignal { return ("", "TIMEOUT") }
            return (String(decoding: out, as: UTF8.self),
                    String(decoding: err, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
        }.value
    }

    nonisolated static func asQuote(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    nonisolated static func parseSelection(_ raw: String) -> [SelectedItem] {
        var s = raw
        while s.hasSuffix("\n") { s.removeLast() }
        return s.split(separator: "\u{1E}").compactMap { rec in
            let parts = rec.split(separator: "\u{1F}", omittingEmptySubsequences: false).map(String.init)
            guard let id = parts.first, !id.isEmpty else { return nil }
            return SelectedItem(id: id, keywords: Array(parts.dropFirst()).filter { !$0.isEmpty })
        }
    }

    nonisolated static func friendlyError(_ err: String) -> String {
        if err == "TIMEOUT" {
            return "Photos isn't responding (it may be busy syncing or analyzing). Retrying…"
        }
        if err.contains("-1743") || err.localizedCaseInsensitiveContains("not authorized") {
            return "Not allowed to control Photos. Turn it on in System Settings › Privacy & Security › Automation."
        }
        return "Photos error: " + err
    }

    /// Returns each selected item as: id <US> kw <US> kw ... <RS>
    /// Handles the album-selection bug by re-pointing items at their library ID.
    nonisolated static let readSelectionScript = #"""
    on idOf(mi)
        try
            tell application "Photos" to return id of mi
        end try
        try
            set s to mi as text
        on error errMsg
            set s to errMsg
        end try
        set o to offset of "id \"" in s
        if o is 0 then return ""
        set r to text (o + 4) thru -1 of s
        return text 1 thru ((offset of "\"" in r) - 1) of r
    end idOf

    set RS to character id 30
    set US to character id 31
    tell application "Photos" to set sel to selection
    set out to ""
    repeat with mi in sel
        set theId to my idOf(contents of mi)
        if theId is not "" then
            tell application "Photos" to set kws to keywords of media item id theId
            if kws is missing value then set kws to {}
            set out to out & theId
            repeat with k in kws
                set out to out & US & (k as text)
            end repeat
            set out to out & RS
        end if
    end repeat
    return out
    """#
}

// MARK: - Views ---------------------------------------------------------------

enum ButtonSize: Int, CaseIterable {
    case small = 0, medium = 1, large = 2
    var font: CGFloat { [12, 14, 17][rawValue] }
    var minWidth: CGFloat { [160, 190, 240][rawValue] }
    var height: CGFloat { [34, 42, 52][rawValue] }
    var label: String { ["S", "M", "L"][rawValue] }
}

struct ContentView: View {
    @EnvironmentObject var model: TaggerModel
    @State private var filter = ""
    @State private var newKeyword = ""
    @AppStorage("buttonSize") private var sizeRaw = ButtonSize.medium.rawValue

    private var size: ButtonSize { ButtonSize(rawValue: sizeRaw) ?? .medium }
    private var columns: [GridItem] { [GridItem(.adaptive(minimum: size.minWidth), spacing: 8)] }

    private var sections: [KeywordSection] {
        let all = model.allKeywords
        let shown = filter.isEmpty ? all : all.filter { $0.localizedCaseInsensitiveContains(filter) }
        var result: [KeywordSection] = []
        let rec = model.recent.filter { shown.contains($0) }
        if !rec.isEmpty { result.append(KeywordSection(title: "Recent", keywords: rec)) }
        return result + buildSections(shown)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            currentTagsBar
            if !model.status.isEmpty {
                Text(model.status)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(sections) { section in
                        HStack {
                            Text(section.title).font(.title3.bold())
                            if section.title == "Recent" {
                                Button("Clear") { model.clearRecent() }
                                    .buttonStyle(.link)
                                    .font(.caption)
                            }
                        }
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                            ForEach(section.keywords, id: \.self) { kw in
                                KeywordButton(
                                    label: displayLabel(kw, section: section.title),
                                    count: model.libraryCount(kw),
                                    state: model.state(of: kw),
                                    enabled: !model.items.isEmpty,
                                    size: size
                                ) {
                                    Task { await model.toggle(kw) }
                                }
                                .help(kw)
                                .contextMenu {
                                    let n = model.onlyCount(kw)
                                    Button("Work queue: photos with only “\(kw)” (\(n))") {
                                        Task { await model.buildQueue(for: kw) }
                                    }
                                    .disabled(n == 0)
                                    Button("Copy keyword name") {
                                        NSPasteboard.general.clearContents()
                                        NSPasteboard.general.setString(kw, forType: .string)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(12)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .task { await model.pollLoop() }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.items.isEmpty ? "No photos selected" : "\(model.items.count) selected")
                    .font(.headline)
                HStack(spacing: 4) {
                    ForEach(Array(model.thumbs.enumerated()), id: \.offset) { _, img in
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    if model.items.count > model.thumbs.count && !model.thumbs.isEmpty {
                        Text("+\(model.items.count - model.thumbs.count)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(height: 44)
            }
            .frame(minWidth: 220, alignment: .leading)

            Spacer()

            Button {
                Task { await model.forceRefresh() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .help("Re-read what's selected in Photos")

            Button {
                Task { await model.undo() }
            } label: {
                Label("Undo", systemImage: "arrow.uturn.backward")
            }
            .disabled(model.undoStack.isEmpty)
            .help(model.undoStack.last.map { "Undo: \($0.label)" } ?? "Nothing to undo")

            TextField("Filter…", text: $filter)
                .textFieldStyle(.roundedBorder)
                .frame(width: 160)

            TextField("New keyword", text: $newKeyword)
                .textFieldStyle(.roundedBorder)
                .frame(width: 160)
                .onSubmit(addNew)
            Button("Add", action: addNew)
                .disabled(newKeyword.trimmingCharacters(in: .whitespaces).isEmpty || model.items.isEmpty)

            Picker("", selection: $sizeRaw) {
                ForEach(ButtonSize.allCases, id: \.rawValue) { s in Text(s.label).tag(s.rawValue) }
            }
            .pickerStyle(.segmented)
            .frame(width: 90)
            .help("Button size")

            Menu {
                Button("Choose Library…") { model.chooseLibrary() }
                Button("Reload keywords from library") { Task { await model.refreshLibrary() } }
                Divider()
                Text(model.libraryPath)
            } label: {
                Image(systemName: "gearshape")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 36)
        }
        .padding(12)
    }

    private var currentTagsBar: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("On selection:")
                .font(.callout.bold())
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            if model.items.isEmpty {
                Text("—")
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            } else if model.currentTags.isEmpty {
                Text("No keywords yet")
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            } else {
                FlowLayout(spacing: 6) {
                    ForEach(model.currentTags) { t in
                        TagChip(name: t.name, count: t.count, total: model.items.count) {
                            Task { await model.toggle(t.name, forceRemove: true) }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func addNew() {
        let kw = newKeyword
        newKeyword = ""
        Task { await model.addNewKeyword(kw) }
    }
}

/// One tag currently on the selection. "3/5" appears when only some selected photos have it.
struct TagChip: View {
    let name: String
    let count: Int
    let total: Int
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(name)
                .font(.callout)
            if count < total {
                Text("\(count)/\(total)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Remove “\(name)” from the selected photos")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(count == total ? Color.accentColor.opacity(0.28) : Color.gray.opacity(0.18))
        )
    }
}

/// Lays chips out left-to-right, wrapping onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > maxW {
                y += rowH + spacing
                x = 0
                rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX {
                y += rowH + spacing
                x = bounds.minX
                rowH = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

struct KeywordButton: View {
    let label: String
    let count: Int?
    let state: KeywordState
    let enabled: Bool
    let size: ButtonSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(label)
                    .font(.system(size: size.font, weight: .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                if let count {
                    Text(count.formatted())
                        .font(.system(size: size.font - 3))
                        .opacity(0.65)
                }
            }
            .frame(maxWidth: .infinity, minHeight: size.height)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(state == .all ? Color.accentColor : Color.gray.opacity(0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(state == .some ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .foregroundStyle(state == .all ? Color.white : Color.primary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.6)
    }
}

/*
 NOTES
 • Replace everything in PhotoTaggerApp.swift with this file (Command-A, Delete, paste), then Command-R.
 • App Sandbox must stay OFF (it was set to No earlier).
 • First run may ask for permission to access files on "X9 Pro" (a removable volume). Click Allow;
   that's how it reads keyword counts and thumbnails. It only READS the library database.
 • Work queue albums are normal albums named "To Tag – <keyword> only". They don't shrink on their own;
   right-click the tag again to rebuild the album with what's left.
 • If your library isn't on the X9, use the gear menu › Choose Library… and pick the .photoslibrary.
*/
