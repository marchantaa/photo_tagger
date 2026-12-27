import Foundation
import Observation

// MARK: - Saved filter library ---------------------------------------------------
//
// The UI-facing list of saved filters, backed by `SavedFilterStore`. Owned by `ContentView`
// so the list and the "which saved filter is in the editor" state survive a mode switch.
//
// Rules:
// - Every change is written to disk before it is shown. If the write fails, the list is left
//   as it was and `lastError` explains why, so the UI never shows something that isn't saved.
// - If the file exists but can't be read, writing is switched off (`canWrite == false`) for the
//   rest of the session, so a later save can't overwrite data we failed to read.
// - A damaged file is moved aside by the store; `recoveredBackup` names it for the UI.
// - Only the app's own JSON file is ever written or deleted. Nothing here touches Photos.

@Observable
final class SavedFilterLibrary {
    private(set) var filters: [SavedFilter] = []
    /// The saved filter currently loaded into the editor, if any.
    private(set) var currentID: UUID?
    /// Set when loading found a damaged file and moved it aside.
    private(set) var recoveredBackup: URL?
    /// Set when the file couldn't be read; writing is then disabled.
    private(set) var loadError: String?
    /// The most recent failed change (write error or rejected name). Cleared by the next success.
    private(set) var lastError: String?
    private(set) var hasLoaded = false

    private let store: SavedFilterStore?

    init(store: SavedFilterStore?) {
        self.store = store
    }

    /// The app's library at the default Application Support location.
    static func makeDefault() -> SavedFilterLibrary {
        do {
            return SavedFilterLibrary(store: SavedFilterStore(fileURL: try SavedFilterStore.defaultFileURL()))
        } catch {
            let library = SavedFilterLibrary(store: nil)
            library.loadError = "The saved filters folder isn't available: \(error.localizedDescription)"
            return library
        }
    }

    var canWrite: Bool { store != nil && loadError == nil && hasLoaded }

    var current: SavedFilter? { currentID.flatMap(filter(id:)) }

    func filter(id: UUID) -> SavedFilter? { filters.first { $0.id == id } }

    // MARK: Loading

    /// Loads from disk once. Later calls do nothing, so switching modes doesn't reload.
    func loadIfNeeded() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard let store else { return }
        do {
            let result = try store.load()
            filters = result.filters
            recoveredBackup = result.recoveredBackup
        } catch let error as SavedFilterStore.StoreError {
            switch error {
            case .unreadable(let why): loadError = "The saved filters file couldn't be read: \(why)"
            case .backupFailed(let why): loadError = "The saved filters file is damaged and couldn't be moved aside: \(why)"
            }
        } catch {
            loadError = "The saved filters file couldn't be read: \(error.localizedDescription)"
        }
    }

    func dismissRecoveryNotice() { recoveredBackup = nil }
    func dismissError() { lastError = nil }

    // MARK: Editing

    /// Saves `expression` as a new filter and makes it current. Returns the new id on success.
    @discardableResult
    func saveNew(name: String, expression: FilterExpression, now: Date = Date()) -> UUID? {
        guard let clean = validName(name) else { return nil }
        let new = SavedFilter(name: uniqueName(clean), expression: expression, createdAt: now, updatedAt: now)
        guard commit(filters + [new]) else { return nil }
        currentID = new.id
        return new.id
    }

    /// Replaces the expression of an existing filter (the "Save" action).
    @discardableResult
    func update(_ id: UUID, expression: FilterExpression, now: Date = Date()) -> Bool {
        guard let index = filters.firstIndex(where: { $0.id == id }) else { return false }
        var next = filters
        let expressionChanged = next[index].expression != expression
        next[index].expression = expression
        next[index].updatedAt = now
        if expressionChanged {
            next[index].lastMatchCount = nil
            next[index].lastPreviewedAt = nil
        }
        return commit(next)
    }

    @discardableResult
    func rename(_ id: UUID, to name: String, now: Date = Date()) -> Bool {
        guard let index = filters.firstIndex(where: { $0.id == id }) else { return false }
        guard let clean = validName(name) else { return false }
        if clean == filters[index].name { lastError = nil; return true }
        var next = filters
        next[index].name = uniqueName(clean, excluding: id)
        next[index].updatedAt = now
        return commit(next)
    }

    /// Records the cached match count from a preview, only if `expression` matches the saved filter
    /// (both compared in normalized draft form). Does not alter `updatedAt`.
    @discardableResult
    func recordPreview(_ id: UUID, matchCount: Int, expression: FilterExpression, now: Date = Date()) -> Bool {
        guard let index = filters.firstIndex(where: { $0.id == id }) else { return false }
        guard FilterDraft(filters[index].expression).expression == FilterDraft(expression).expression else { return false }
        var next = filters
        next[index].lastMatchCount = matchCount
        next[index].lastPreviewedAt = now
        return commit(next)
    }

    /// Toggles whether a saved filter is pinned to Favorites.
    @discardableResult
    func toggleFavorite(_ id: UUID, now: Date = Date()) -> Bool {
        guard let index = filters.firstIndex(where: { $0.id == id }) else { return false }
        var next = filters
        let newValue = !(next[index].isFavorite ?? false)
        next[index].isFavorite = newValue ? true : nil
        next[index].updatedAt = now
        return commit(next)
    }

    /// Moves a saved filter into `folder` (trimmed). Passing `nil` or a blank string removes it
    /// from its folder. Does not clear cached match counts.
    @discardableResult
    func setFolder(_ id: UUID, to folder: String?, now: Date = Date()) -> Bool {
        guard let index = filters.firstIndex(where: { $0.id == id }) else { return false }
        let trimmed = folder?.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = (trimmed?.isEmpty ?? true) ? nil : trimmed
        if filters[index].folder == normalized { lastError = nil; return true }
        var next = filters
        next[index].folder = normalized
        next[index].updatedAt = now
        return commit(next)
    }

    /// Inserts a copy right after the original. Does not change which filter is current.
    @discardableResult
    func duplicate(_ id: UUID, now: Date = Date()) -> UUID? {
        guard let index = filters.firstIndex(where: { $0.id == id }) else { return nil }
        let original = filters[index]
        let copy = SavedFilter(
            name: uniqueName("\(original.name) copy"),
            expression: original.expression,
            createdAt: now,
            updatedAt: now,
            isFavorite: nil,
            folder: original.folder
        )
        var next = filters
        next.insert(copy, at: index + 1)
        guard commit(next) else { return nil }
        return copy.id
    }

    /// Removes the filter from the app's own list. Never touches Photos.
    @discardableResult
    func delete(_ id: UUID) -> Bool {
        guard filters.contains(where: { $0.id == id }) else { return false }
        guard commit(filters.filter { $0.id != id }) else { return false }
        if currentID == id { currentID = nil }
        return true
    }

    /// Marks a saved filter as the one in the editor. The caller loads its expression into the draft.
    func markCurrent(_ id: UUID?) {
        currentID = id.flatMap { filter(id: $0) == nil ? nil : $0 }
    }

    // MARK: Helpers

    private func commit(_ next: [SavedFilter]) -> Bool {
        guard let store else {
            lastError = loadError ?? "Saved filters aren't available."
            return false
        }
        guard canWrite else {
            lastError = loadError.map { "\($0) Changes aren't saved, so the file isn't overwritten." }
                ?? "Saved filters haven't loaded yet."
            return false
        }
        do {
            try store.save(next)
        } catch {
            lastError = "Couldn't save filters: \(error.localizedDescription)"
            return false
        }
        filters = next
        lastError = nil
        return true
    }

    private func validName(_ name: String) -> String? {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            lastError = "A saved filter needs a name."
            return nil
        }
        return clean
    }

    /// `base`, or `base 2`, `base 3`… if another filter already uses the name (case-insensitive).
    func uniqueName(_ base: String, excluding id: UUID? = nil) -> String {
        let taken = Set(filters.filter { $0.id != id }.map { $0.name.lowercased() })
        if !taken.contains(base.lowercased()) { return base }
        var n = 2
        while taken.contains("\(base) \(n)".lowercased()) { n += 1 }
        return "\(base) \(n)"
    }
}

// MARK: - Keyword references ------------------------------------------------------

extension FilterExpression {
    /// Every keyword the expression mentions (blank ones excluded).
    nonisolated var keywords: Set<String> {
        switch self {
        case .has(let k):
            return k.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? [] : [k]
        case .and(let c), .or(let c):
            return c.reduce(into: Set<String>()) { $0.formUnion($1.keywords) }
        case .not(let c):
            return c.keywords
        }
    }

    /// Keywords the expression uses that aren't in `library`, sorted for display. Matching is
    /// case-sensitive, like `.has`.
    nonisolated func missingKeywords(in library: Set<String>) -> [String] {
        keywords.subtracting(library)
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
}
