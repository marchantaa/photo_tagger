import SwiftUI
import AppKit

// MARK: - Tag mode ------------------------------------------------------------
// The existing keyword panel (previously the whole ContentView), unchanged in behavior.
// The two text fields are bindings owned by ContentView so switching modes doesn't clear them.
// The poll loop also lives in ContentView so it keeps running in every mode.

struct KeywordPanelView: View {
    @EnvironmentObject var model: TaggerModel
    @Binding var filter: String
    @Binding var newKeyword: String
    @Binding var category: String?
    @FocusState.Binding var focusedElement: TagWorkspaceFocus?
    @AccessibilityFocusState.Binding var accessibilityFocusedElement: TagWorkspaceFocus?
    @Binding var presentation: TagWorkspacePresentation
    @Binding var keywordIntent: NewKeywordIntent
    @Binding var keywordSubmitting: Bool
    let toolbarWidth: CGFloat
    var collapsedPanes: [TagWorkspacePane] = []
    @AppStorage("buttonSize") private var sizeRaw = ButtonSize.medium.rawValue
    @AppStorage(AppDelegate.keepOnTopKey) private var keepOnTop = true
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.frameWorkPalette) private var palette
    @FocusState private var focusedDensity: Int?

    private var size: ButtonSize { ButtonSize(rawValue: sizeRaw) ?? .medium }
    private var toolbarMode: TagToolbarMode { TagToolbarMode.resolve(width: toolbarWidth) }
    private var columns: [GridItem] {
        let available = max(0, toolbarWidth - 24)
        let maxColumns = size == .small ? 5 : 4
        let fit = max(1, Int((available + 8) / (size.minWidth + 8)))
        let count = min(maxColumns, fit)
        return Array(repeating: GridItem(.flexible(minimum: size.minWidth), spacing: 8), count: count)
    }

    private var sections: [KeywordSection] {
        let all = model.allKeywords
        let searched = filter.isEmpty ? all : all.filter { $0.localizedCaseInsensitiveContains(filter) }
        let shown: [String]
        if let category {
            let categoryKeywords = buildSections(all).first { $0.title == category }?.keywords ?? []
            shown = categoryKeywords.filter(searched.contains)
        } else {
            shown = searched
        }
        var result: [KeywordSection] = []
        let rec = category == nil ? model.recent.filter { shown.contains($0) } : []
        if !rec.isEmpty { result.append(KeywordSection(title: "Recent", keywords: rec)) }
        return result + buildSections(shown)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(sections) { section in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(section.title == "Recent" ? palette.warning : palette.success.opacity(0.85))
                                .frame(width: 6, height: 6)
                            Text(section.title.uppercased())
                                .font(.caption.weight(.bold))
                                .foregroundStyle(palette.textPrimary)
                            Text("(\(section.keywords.count))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                            Spacer(minLength: 8)
                            if section.title == "Recent" {
                                Button("Clear Recent") { model.clearRecent() }
                                    .buttonStyle(.plain)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.accentText)
                            }
                        }
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                            ForEach(section.keywords, id: \.self) { kw in
                                let state = model.state(of: kw)
                                KeywordButton(
                                    keyword: kw,
                                    label: displayLabel(kw, section: section.title),
                                    categorySubtitle: groupPrefix(kw),
                                    libraryCount: model.libraryCount(kw),
                                    presentation: KeywordTilePresentation(
                                        state: state,
                                        appliedCount: model.selCounts[kw] ?? 0,
                                        selectedCount: model.items.count,
                                        isEnabled: !model.items.isEmpty
                                    ),
                                    size: size,
                                    canInteract: model.selectionReadState == .valid
                                ) {
                                    Task { await model.toggle(kw, returnToPhotos: true) }
                                }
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
        .onExitCommand {
            if presentation == .newKeyword { presentation = .none }
        }
    }

    private func submitNewKeyword() {
        guard !keywordSubmitting, NewKeywordInputPolicy.canSubmit(newKeyword),
              keywordIntent.matches(model.items, state: model.selectionReadState),
              let ids = keywordIntent.ids else { return }
        let keyword = newKeyword
        keywordSubmitting = true
        Task { @MainActor in
            let applied = await model.addNewKeyword(keyword, expectedIDs: ids)
            keywordSubmitting = false
            guard newKeyword == keyword else { return }
            if !applied { keywordIntent.rejectSubmission() }
            if applied {
                newKeyword = ""
                keywordIntent.clear()
            }
        }
    }

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            actionToolbar
            selectionScope
            if collapsedPanes.contains(.categoryRail) && !toolbarMode.usesNewKeywordPopover && !newKeyword.isEmpty {
                inlineKeywordActions
            }
        }
        .padding(12)
    }

    private var selectionScope: some View {
        let scope = SelectionScopePresentation(state: model.selectionReadState, count: model.items.count)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(model.selectionReadState != .valid && !model.items.isEmpty
                     ? "Last confirmed · \(model.items.count) selected" : scope.title)
                    .font(.headline)
                    .accessibilityIdentifier("tagSelectionHeading")
                Spacer(minLength: 0)
                TagOperationStatus(model: model, compact: toolbarWidth < 540)
                ForEach(collapsedPanes, id: \.self) { pane in
                    Button(pane.title) {
                        presentation = .requestingDrawer(pane, while: presentation)
                    }
                    .controlSize(.small)
                    .accessibilityIdentifier(pane.accessibilityID)
                    .help(pane.openingHelp)
                    .focused($focusedElement, equals: pane == .categoryRail ? .categoryAccess : .inspectorAccess)
                    .accessibilityFocused($accessibilityFocusedElement, equals: pane == .categoryRail ? .categoryAccess : .inspectorAccess)
                }
            }
            Text("Tags apply to the entire valid Photos selection. Preview is local.")
                .font(.caption).foregroundStyle(palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(palette.border, lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tagSelectionScope")
    }

    @ViewBuilder
    private var actionToolbar: some View {
        if toolbarMode.usesTwoRows {
            VStack(alignment: .leading, spacing: 6) {
                searchField(width: toolbarMode.searchWidth)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 6) {
                    densityPicker(width: 90)
                    if collapsedPanes.contains(.categoryRail) {
                        newKeywordEntry(width: toolbarMode.newKeywordWidth, compact: false)
                    }
                    undoControl(compact: true)
                    refreshControl(compact: true)
                    settingsMenu(compact: true)
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 6) {
                searchField(width: toolbarMode.searchWidth)
                densityPicker(width: toolbarMode == .wide ? 84 : (toolbarMode == .medium ? 80 : 72))
                if collapsedPanes.contains(.categoryRail) {
                    newKeywordControl
                }
                Spacer(minLength: 0)
                undoControl(compact: !toolbarMode.usesTextActionLabels)
                refreshControl(compact: !toolbarMode.usesTextActionLabels)
                settingsMenu(compact: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var newKeywordControl: some View {
        if toolbarMode.usesNewKeywordPopover {
            Button {
                presentation = .newKeyword
            } label: {
                Image(systemName: "plus")
                    .frame(width: 28, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .focusable()
            .focused($focusedElement, equals: .newKeywordTrigger)
            .accessibilityFocused($accessibilityFocusedElement, equals: .newKeywordTrigger)
            .accessibilityLabel("New keyword")
            .accessibilityIdentifier("tagNewKeywordTrigger")
            .help("Create and apply a new keyword")
        } else {
            newKeywordEntry(width: toolbarMode.newKeywordWidth, compact: !toolbarMode.usesTextActionLabels)
        }
    }

    private func searchField(width: CGFloat) -> some View {
        TextField("Filter…", text: $filter)
            .textFieldStyle(.roundedBorder)
            .accessibilityLabel("Search keywords")
            .accessibilityIdentifier("tagKeywordSearchField")
            .frame(width: width)
            .focused($focusedElement, equals: .filterField)
    }

    private func densityPicker(width: CGFloat) -> some View {
        HStack(spacing: 1) {
            ForEach(ButtonSize.allCases, id: \.rawValue) { density in
                let isSelected = sizeRaw == density.rawValue
                Button {
                    sizeRaw = density.rawValue
                } label: {
                    Text(density.label)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .frame(maxWidth: .infinity, minHeight: 20)
                        .background(
                            isSelected
                                ? (colorScheme == .light ? KeywordContrastPalette.approvedLightBlue : Color.accentColor)
                                : Color.clear,
                            in: RoundedRectangle(cornerRadius: 4)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(DensitySegmentButtonStyle(isSelected: isSelected, colorScheme: colorScheme))
                .focused($focusedDensity, equals: density.rawValue)
                .overlay {
                    if focusedDensity == density.rawValue {
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(isSelected ? Color.white : (colorScheme == .light ? KeywordContrastPalette.lightTextBlue : Color.accentColor), lineWidth: 2)
                            .padding(-1)
                    }
                }
                .onKeyPress(.leftArrow) {
                    moveDensityFocus(from: density.rawValue, by: -1)
                    return .handled
                }
                .onKeyPress(.rightArrow) {
                    moveDensityFocus(from: density.rawValue, by: 1)
                    return .handled
                }
                .accessibilityLabel("Keyword density, \(density.label)")
                .accessibilityValue(isSelected ? "Selected" : "Not selected")
                .accessibilityIdentifier("tagKeywordDensity.\(density.label)")
            }
        }
        .padding(2)
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.secondary.opacity(0.25)))
        .frame(width: width)
        .help("Keyword density")
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tagKeywordDensityPicker")
    }

    private func moveDensityFocus(from current: Int, by offset: Int) {
        guard let next = TagDensityFocusPolicy.next(current: current, offset: offset) else { return }
        sizeRaw = next
        focusedDensity = next
    }

    private func newKeywordEntry(width: CGFloat, compact: Bool) -> some View {
        HStack(spacing: 4) {
            TextField("New keyword", text: $newKeyword)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("New keyword")
                .focused($focusedElement, equals: .newKeywordField)
                .frame(width: width)
                .onSubmit(submitNewKeyword)
                .onChange(of: focusedElement) { _, focus in
                    if focus == .newKeywordField && keywordIntent.ids == nil && newKeyword.isEmpty {
                        keywordIntent.capture(model.items, state: model.selectionReadState)
                    }
                }

            Button(action: submitNewKeyword) {
                if compact {
                    Image(systemName: "plus")
                } else {
                    Text("Add")
                }
            }
            .accessibilityLabel("Add keyword")
            .accessibilityIdentifier("tagAddKeywordButton")
            .help("Add keyword to the library and current selection")
            .disabled(keywordSubmitting || !NewKeywordInputPolicy.canSubmit(newKeyword)
                      || !keywordIntent.matches(model.items, state: model.selectionReadState))
        }
    }

    private var inlineKeywordActions: some View {
        HStack {
            if !keywordIntent.matches(model.items, state: model.selectionReadState) {
                Text(keywordIntent.submissionRejected
                     ? "Keyword could not be applied. Confirm the current selection to try again."
                     : "Selection changed or is unavailable.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Use current selection") {
                    keywordIntent.capture(model.items, state: model.selectionReadState)
                }
                .disabled(NewKeywordIntent.validIDs(model.items, state: model.selectionReadState) == nil)
            }
            Button("Create without applying") {
                if !keywordSubmitting && model.createKeywordWithoutApplying(newKeyword) {
                    newKeyword = ""
                    keywordIntent.clear()
                }
            }
            .disabled(keywordSubmitting || !NewKeywordInputPolicy.canSubmit(newKeyword))
        }
        .controlSize(.small)
    }

    private func undoControl(compact: Bool) -> some View {
        KeywordUndoControl(model: model, compact: compact)
    }

    private func refreshControl(compact: Bool) -> some View {
        Button {
            Task { await model.forceRefresh() }
        } label: {
            if compact {
                Image(systemName: "arrow.clockwise")
            } else {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
        }
        .accessibilityLabel("Refresh Photos selection")
        .help("Re-read what's selected in Photos")
    }

    private func settingsMenu(compact: Bool) -> some View {
        Menu {
            Toggle("Keep on top", isOn: Binding(
                get: { keepOnTop },
                set: { newValue in
                    keepOnTop = newValue
                    Task { @MainActor in
                        await Task.yield()
                        AppDelegate.applyKeepOnTop(newValue)
                    }
                }))
            Divider()
            Button("Choose Library…") { model.chooseLibrary() }
            Button("Reload keywords from library") { Task { await model.refreshLibrary() } }
            Divider()
            Text(model.libraryPath)
        } label: {
            if compact {
                Image(systemName: "gearshape")
            } else {
                Label("Library & Settings", systemImage: "gearshape")
            }
        }
        .menuStyle(.borderlessButton)
        .accessibilityLabel("Library and Tag workspace settings")
        .help("Choose or reload the Photos library and change Tag workspace settings")
        .frame(minWidth: compact ? 32 : 110)
    }

    private var currentTagsBar: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("On selection:")
                .font(.callout.bold())
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            if model.selectionReadState != .valid && model.items.isEmpty {
                Text("Selection not confirmed")
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            } else if model.items.isEmpty {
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
                        TagChip(name: t.name, count: t.count, total: model.items.count,
                                canRemove: model.selectionReadState == .valid) {
                            Task { await model.toggle(t.name, forceRemove: true, returnToPhotos: true) }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
            TagOperationStatus(model: model, compact: toolbarWidth < 540)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

}

private struct DensitySegmentButtonStyle: ButtonStyle {
    let isSelected: Bool
    let colorScheme: ColorScheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed && !isSelected ? 0.88 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
            .overlay {
                if configuration.isPressed {
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(isSelected ? Color.white.opacity(0.65) : (colorScheme == .light ? KeywordContrastPalette.lightTextBlue.opacity(0.6) : Color.accentColor.opacity(0.6)), lineWidth: 1)
                }
            }
    }
}

enum NewKeywordInputPolicy {
    static func canSubmit(_ draft: String) -> Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func isEligible(draft: String, selectedCount: Int) -> Bool {
        selectedCount > 0 && canSubmit(draft)
    }

    static func shouldDismissForTierChange(isPresented: Bool, destinationMode: TagToolbarMode) -> Bool {
        isPresented && !destinationMode.usesNewKeywordPopover
    }

    static func focusAfterDismissal(_ mode: TagToolbarMode) -> TagWorkspaceFocus {
        mode.usesNewKeywordPopover ? .newKeywordTrigger : .newKeywordField
    }
}
