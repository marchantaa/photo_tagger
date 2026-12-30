import SwiftUI

// MARK: - Saved filters sidebar --------------------------------------------------
//
// Lists saved filters beside the builder: New, Save, Save As, Rename, Duplicate, Delete and
// Revert, a summary per filter, an unsaved-changes dot, and a warning on filters that use a
// keyword no longer in the library (still loadable). Confirmations and renames are inline
// rather than sheets or alerts, which behave unreliably in the non-activating panel.

struct SavedFiltersSidebar: View {
    @Environment(\.frameWorkPalette) private var palette
    let library: SavedFilterLibrary
    @Binding var draft: FilterDraft
    /// The library's keywords, or `nil` while the library hasn't loaded (then nothing is flagged).
    let libraryKeywords: Set<String>?
    /// Optional action to open a saved filter's matches straight into a Tag-mode work queue.
    var onOpenQueue: ((SavedFilter) -> Void)? = nil

    @State private var renamingID: UUID?
    @State private var renameText = ""
    @State private var movingFolderID: UUID?
    @State private var folderText = ""
    @State private var collapsedFolders: Set<String> = []
    @State private var pendingDeleteID: UUID?
    @State private var pendingLoadID: UUID?
    @FocusState private var renameFocused: Bool
    @FocusState private var folderFocused: Bool

    /// Whether the editor differs from the loaded saved filter (or from a blank filter if none is loaded).
    var isDirty: Bool {
        // Compare in the draft's normalized form: a saved `.has(x)` loads as `.and([.has(x)])`,
        // which would otherwise read as an unsaved change straight after loading.
        if let current = library.current { return draft.expression != FilterDraft(current.expression).expression }
        return draft.expression != FilterDraft().expression
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            notices
            list
            if let pendingLoadID, let target = library.filter(id: pendingLoadID) {
                discardPrompt(loading: target)
            }
            Spacer(minLength: 0)
            localOnlyFooter
        }
        .onAppear { library.loadIfNeeded() }
    }

    private var localOnlyFooter: some View {
        Text("Saved filters stay local and never alter albums until you explicitly click Create Album in Photos…")
            .font(.caption2)
            .foregroundStyle(palette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(palette.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("SAVED FILTERS")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                if isDirty {
                    Circle()
                        .fill(palette.warning)
                        .frame(width: 7, height: 7)
                        .help("Unsaved changes")
                        .accessibilityLabel("Unsaved changes")
                }
                Spacer()
                FrameWorkCountBadge(count: library.filters.count, isEmphasized: !library.filters.isEmpty)
            }
            HStack(spacing: 6) {
                Button { newFilter() } label: { Image(systemName: "plus") }
                    .help("New filter")
                    .accessibilityLabel("New filter")

                Button("Save") { saveCurrent() }
                    .disabled(!library.canWrite || library.current == nil || !isDirty || !draft.isValid)
                    .help(library.current == nil ? "Use Save As to save a new filter" : "Save changes to “\(library.current?.name ?? "")”")

                Button("Save As…") { saveAs() }
                    .disabled(!library.canWrite || !draft.isValid)
                    .help(draft.isValid ? "Save the editor as a new filter" : "Fix the highlighted rows to save")

                Menu {
                    currentActions
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.button)
                .buttonStyle(.borderless)
                .menuIndicator(.hidden)
                .fixedSize()
                .disabled(library.current == nil)
                .accessibilityLabel("More actions for the loaded filter")
            }
            .controlSize(.small)
        }
    }

    @ViewBuilder
    private var currentActions: some View {
        if let current = library.current {
            Button("Revert to Saved") { draft = FilterDraft(current.expression) }
                .disabled(!isDirty)
            Divider()
            rowActions(current)
        }
    }

    @ViewBuilder
    private func rowActions(_ filter: SavedFilter) -> some View {
        if let onOpenQueue {
            Button("Open in Tag Queue") { onOpenQueue(filter) }
                .disabled(!filter.expression.validate().isEmpty)
            Divider()
        }
        let isFav = filter.isFavorite ?? false
        Button(isFav ? "Remove from Favorites" : "Add to Favorites") {
            library.toggleFavorite(filter.id)
        }
        .disabled(!library.canWrite)
        Button("Move to Folder…") { startFolderEdit(filter) }
            .disabled(!library.canWrite)
        if filter.folder != nil {
            Button("Remove from Folder") { library.setFolder(filter.id, to: nil) }
                .disabled(!library.canWrite)
        }
        Divider()
        Button("Rename") { startRename(filter) }
            .disabled(!library.canWrite)
        Button("Duplicate") { library.duplicate(filter.id) }
            .disabled(!library.canWrite)
        Divider()
        Button("Delete…", role: .destructive) { pendingDeleteID = filter.id }
            .disabled(!library.canWrite)
    }

    // MARK: Notices

    @ViewBuilder
    private var notices: some View {
        if let loadError = library.loadError {
            notice(loadError + " Saving is off so nothing is overwritten.", systemImage: "exclamationmark.octagon", dismiss: nil)
        }
        if let backup = library.recoveredBackup {
            notice("The saved filters file was damaged. It was kept as “\(backup.lastPathComponent)” and the list starts empty.",
                   systemImage: "exclamationmark.triangle") { library.dismissRecoveryNotice() }
        }
        if let lastError = library.lastError {
            notice(lastError, systemImage: "exclamationmark.triangle") { library.dismissError() }
        }
    }

    private func notice(_ text: String, systemImage: String, dismiss: (() -> Void)?) -> some View {
        HStack(alignment: .top, spacing: 4) {
            Label {
                Text(text).foregroundStyle(.primary)
            } icon: {
                Image(systemName: systemImage).foregroundStyle(.orange)
            }
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            if let dismiss {
                Spacer(minLength: 0)
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Dismiss")
            }
        }
    }

    // MARK: List

    private var favorites: [SavedFilter] {
        library.filters.filter { $0.isFavorite ?? false }
    }

    private var unfoldered: [SavedFilter] {
        library.filters.filter { !($0.isFavorite ?? false) && $0.folder == nil }
    }

    private var folderGroups: [(name: String, items: [SavedFilter])] {
        let grouped = Dictionary(grouping: library.filters.filter { !($0.isFavorite ?? false) && $0.folder != nil }) {
            $0.folder!
        }
        return grouped.keys
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
            .map { (name: $0, items: grouped[$0] ?? []) }
    }

    @ViewBuilder
    private var list: some View {
        if library.filters.isEmpty {
            ContentUnavailableView(
                "No saved filters",
                systemImage: "bookmark",
                description: Text("Build a filter, then choose Save As.")
            )
            .frame(maxHeight: .infinity, alignment: .top)
            .accessibilityIdentifier("savedFiltersEmptyState")
        } else {
            let favs = favorites
            let ungrouped = unfoldered
            let folders = folderGroups
            let showSectionHeaders = !favs.isEmpty || !folders.isEmpty
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    if !favs.isEmpty {
                        sectionHeader("Favorites", systemImage: "star.fill", iconColor: .yellow)
                        ForEach(favs) { filter in
                            row(filter)
                        }
                    }

                    if !ungrouped.isEmpty {
                        if showSectionHeaders {
                            sectionHeader("All Filters", systemImage: "line.3.horizontal.decrease", iconColor: .secondary)
                                .padding(.top, favs.isEmpty ? 0 : 6)
                        }
                        ForEach(ungrouped) { filter in
                            row(filter)
                        }
                    }

                    ForEach(folders, id: \.name) { group in
                        let collapsed = collapsedFolders.contains(group.name)
                        folderHeader(group.name, count: group.items.count, collapsed: collapsed)
                            .padding(.top, 6)
                        if !collapsed {
                            ForEach(group.items) { filter in
                                row(filter)
                                    .padding(.leading, 10)
                            }
                        }
                    }
                }
            }
        }
    }

    private func sectionHeader(_ title: String, systemImage: String, iconColor: Color) -> some View {
        Label {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        } icon: {
            Image(systemName: systemImage)
                .font(.caption2)
                .foregroundStyle(iconColor)
        }
        .padding(.horizontal, 6)
        .padding(.top, 2)
    }

    private func folderHeader(_ name: String, count: Int, collapsed: Bool) -> some View {
        Button {
            if collapsed { collapsedFolders.remove(name) } else { collapsedFolders.insert(name) }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: collapsed ? "chevron.right" : "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .frame(width: 10)
                Image(systemName: "folder")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text("\(count)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name) folder, \(count) \(count == 1 ? "filter" : "filters")")
        .accessibilityValue(collapsed ? "Collapsed" : "Expanded")
    }

    private func row(_ filter: SavedFilter) -> some View {
        let isCurrent = filter.id == library.currentID
        let isFav = filter.isFavorite ?? false
        let missing = libraryKeywords.map { filter.expression.missingKeywords(in: $0) } ?? []
        let isInlineEditing = renamingID == filter.id || movingFolderID == filter.id || pendingDeleteID == filter.id
        return VStack(alignment: .leading, spacing: 2) {
            if renamingID == filter.id {
                TextField("Name", text: $renameText)
                    .textFieldStyle(.roundedBorder)
                    .focused($renameFocused)
                    .onAppear { renameFocused = true }
                    .onSubmit { commitRename(filter.id) }
                    .onExitCommand { renamingID = nil }
                    .onChange(of: renameFocused) { _, focused in
                        if !focused, renamingID == filter.id { commitRename(filter.id) }
                    }
                    .accessibilityLabel("Filter name")
            } else {
                HStack(spacing: 5) {
                    if isFav {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(palette.warning)
                            .accessibilityHidden(true)
                    }
                    Text(filter.name)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(isCurrent ? palette.accentText : palette.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .help(filter.name)
                    if isCurrent && isDirty {
                        Circle().fill(palette.warning).frame(width: 6, height: 6)
                            .accessibilityLabel("Unsaved changes")
                    }
                    Spacer(minLength: 0)
                    if !missing.isEmpty {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(palette.warning)
                            .help(missingHelp(missing))
                            .accessibilityLabel("Warning: " + missingHelp(missing))
                            .accessibilityIdentifier("savedFilterMissingKeywordWarning")
                    } else if let count = filter.lastMatchCount {
                        FrameWorkCountBadge(count: count, isEmphasized: isCurrent)
                    }
                }
            }
            Text(filter.expression.summary)
                .font(.caption.monospaced())
                .foregroundStyle(palette.textSecondary)
                .lineLimit(2)
                .help(filter.expression.summary)

            metadataRow(filter)

            if movingFolderID == filter.id {
                TextField("Folder name (empty to remove)", text: $folderText)
                    .textFieldStyle(.roundedBorder)
                    .focused($folderFocused)
                    .onAppear { folderFocused = true }
                    .onSubmit { commitFolderEdit(filter.id) }
                    .onExitCommand { movingFolderID = nil }
                    .onChange(of: folderFocused) { _, focused in
                        if !focused, movingFolderID == filter.id { commitFolderEdit(filter.id) }
                    }
                    .accessibilityLabel("Folder name")
            }

            if pendingDeleteID == filter.id {
                HStack(spacing: 6) {
                    Text("Delete this saved filter?").font(.caption)
                    Spacer(minLength: 0)
                    Button("Cancel") { pendingDeleteID = nil }
                    Button("Delete", role: .destructive) {
                        library.delete(filter.id)
                        pendingDeleteID = nil
                    }
                }
                .controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isCurrent ? palette.selected : palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(isCurrent ? palette.accent.opacity(0.45) : palette.border, lineWidth: 1)
        }
        .contentShape(Rectangle())
        .onTapGesture { requestLoad(filter) }
        // Keyboard: with full keyboard access, Tab reaches the row and Return/Space loads it.
        // Not focusable while its inline rename/folder field or delete confirmation is showing.
        .focusable(!isInlineEditing)
        .onKeyPress(keys: [.return, .space]) { _ in
            requestLoad(filter)
            return .handled
        }
        .contextMenu { rowActions(filter) }
        // Combine for a single readable row, but keep children reachable while editing or confirming.
        .accessibilityElement(children: isInlineEditing ? .contain : .combine)
        .accessibilityLabel(rowAccessibilityLabel(filter, isCurrent: isCurrent, missing: missing))
        .accessibilityHint(isCurrent ? "Loaded in the editor" : "Loads this filter into the editor")
        .accessibilityAddTraits(isCurrent ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { requestLoad(filter) }
        .accessibilityIdentifier("savedFilterRow.\(filter.name)")
    }

    private func metadataRow(_ filter: SavedFilter) -> some View {
        let updated = filter.updatedAt ?? filter.createdAt
        let updatedText = updated.formatted(.relative(presentation: .named))
        return HStack(spacing: 6) {
            if let count = filter.lastMatchCount {
                Text("\(count.formatted()) \(count == 1 ? "photo" : "photos")")
                    .monospacedDigit()
                    .help(previewedHelp(count: count, date: filter.lastPreviewedAt))
                    .accessibilityIdentifier("savedFilterRowCount.\(filter.name)")
            }
            Spacer(minLength: 0)
            Text("Updated \(updatedText)")
                .lineLimit(1)
                .help("Updated \(updated.formatted(date: .abbreviated, time: .shortened))")
        }
        .font(.caption2)
        .foregroundStyle(.tertiary)
    }

    private func previewedHelp(count: Int, date: Date?) -> String {
        let label = "\(count.formatted()) matching \(count == 1 ? "photo" : "photos")"
        guard let date else { return label }
        return "\(label) (previewed \(date.formatted(date: .abbreviated, time: .shortened)))"
    }

    /// One sentence VoiceOver reads for a row: name, what it matches, count, updated time, then any state or warning.
    private func rowAccessibilityLabel(_ filter: SavedFilter, isCurrent: Bool, missing: [String]) -> String {
        var parts = ["\(filter.name), \(filter.expression.summary)"]
        if filter.isFavorite ?? false { parts.append("Favorite") }
        if let folder = filter.folder { parts.append("In folder \(folder)") }
        if let count = filter.lastMatchCount {
            parts.append("\(count.formatted()) \(count == 1 ? "photo" : "photos")")
        }
        let updated = filter.updatedAt ?? filter.createdAt
        parts.append("Updated \(updated.formatted(.relative(presentation: .named)))")
        if isCurrent && isDirty { parts.append("Unsaved changes") }
        if !missing.isEmpty { parts.append("Warning: " + missingHelp(missing)) }
        return parts.joined(separator: ". ")
    }

    private func missingHelp(_ missing: [String]) -> String {
        let list = missing.map { "“\($0)”" }.joined(separator: ", ")
        return missing.count == 1
            ? "Uses a keyword no longer in the library: \(list)"
            : "Uses keywords no longer in the library: \(list)"
    }

    private func discardPrompt(loading target: SavedFilter) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Discard unsaved changes and load “\(target.name)”?")
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Cancel") { pendingLoadID = nil }
                Button("Load") {
                    load(target)
                    pendingLoadID = nil
                }
            }
            .controlSize(.small)
        }
        .padding(6)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
    }

    // MARK: Actions

    private func requestLoad(_ filter: SavedFilter) {
        guard renamingID != filter.id, movingFolderID != filter.id else { return }
        if filter.id == library.currentID && !isDirty { return }
        if isDirty { pendingLoadID = filter.id } else { load(filter) }
    }

    private func load(_ filter: SavedFilter) {
        draft = FilterDraft(filter.expression)
        library.markCurrent(filter.id)
    }

    private func newFilter() {
        draft = FilterDraft()
        library.markCurrent(nil)
        pendingLoadID = nil
    }

    private func saveCurrent() {
        guard let id = library.currentID else { return }
        library.update(id, expression: draft.expression)
    }

    /// Saves as a new filter with a placeholder name and starts renaming it inline.
    private func saveAs() {
        guard let id = library.saveNew(name: "New filter", expression: draft.expression),
              let saved = library.filter(id: id) else { return }
        startRename(saved)
    }

    private func startRename(_ filter: SavedFilter) {
        movingFolderID = nil
        renameText = filter.name
        renamingID = filter.id
        renameFocused = true
    }

    private func commitRename(_ id: UUID) {
        guard renamingID == id else { return }
        renamingID = nil
        library.rename(id, to: renameText)
    }

    private func startFolderEdit(_ filter: SavedFilter) {
        renamingID = nil
        folderText = filter.folder ?? ""
        movingFolderID = filter.id
        folderFocused = true
    }

    private func commitFolderEdit(_ id: UUID) {
        guard movingFolderID == id else { return }
        movingFolderID = nil
        library.setFolder(id, to: folderText)
    }
}
