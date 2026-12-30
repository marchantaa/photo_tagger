import SwiftUI

nonisolated enum FiltersLayoutTier: Equatable {
    case stacked, twoPane, threePane

    static func forWidth(_ width: Double) -> Self {
        if width >= 900 { return .threePane }
        if width >= 640 { return .twoPane }
        return .stacked
    }
}

struct FiltersModeView: View {
    @EnvironmentObject private var model: TaggerModel
    @Environment(\.frameWorkPalette) private var palette
    // Owned by ContentView so the draft and preview survive switching to Tag and back.
    @Binding var draft: FilterDraft
    @Binding var preview: FilterPreviewResult?
    let savedFilters: SavedFilterLibrary
    var onSwitchToTag: (() -> Void)? = nil
    @AppStorage(FilterThumbnailSize.preferenceKey) private var thumbnailSizeRaw = FilterThumbnailSize.small.rawValue
    @State private var isLoading = false
    @State private var showingSaved = false
    private enum KeyboardTarget: Hashable { case savedTrigger, savedClose }
    @FocusState private var keyboardTarget: KeyboardTarget?
    @State private var showingPreview = false
    // The running preview and a generation token. Editing the draft bumps the generation, so
    // a preview that finishes for an older filter is discarded instead of overwriting the UI.
    @State private var previewTask: Task<Void, Never>?
    @State private var previewGeneration = 0
    /// Non-nil while the "Create Album in Photos…" confirmation sheet is open.
    @State private var albumRequest: AlbumRequest?
    /// Shows the shared status line under the preview once an album action has started.
    @State private var showAlbumStatus = false

    private var filter: FilterExpression { draft.expression }

    /// Keywords for the missing-keyword warning. `nil` until the library has been read, so the
    /// built-in fallback list never causes false warnings.
    private var libraryKeywords: Set<String>? {
        model.library == nil ? nil : Set(model.allKeywords)
    }

    private var sidebar: some View {
        SavedFiltersSidebar(library: savedFilters, draft: $draft, libraryKeywords: libraryKeywords) { filter in
            showingSaved = false
            requestQueue(named: filter.name, expression: filter.expression)
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let tier = FiltersLayoutTier.forWidth(Double(geometry.size.width))
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 12) {
                    if tier != .threePane {
                        Button { showingSaved = true } label: {
                            Label("Saved Filters", systemImage: "sidebar.left")
                        }
                        .focused($keyboardTarget, equals: .savedTrigger)
                        .accessibilityIdentifier("filtersSavedDrawerButton")
                    }
                    if tier == .threePane {
                        HStack(alignment: .top, spacing: 16) {
                            sidebar.frame(width: 224, alignment: .topLeading)
                            Divider()
                            editor.frame(minWidth: 280, idealWidth: 360, maxWidth: 520, maxHeight: .infinity, alignment: .topLeading)
                            Divider()
                            ScrollView { previewPane }.frame(minWidth: 180, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        }
                    } else if tier == .twoPane {
                        HStack(alignment: .top, spacing: 16) {
                            editor.frame(minWidth: 280, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            Divider()
                            ScrollView { previewPane }.frame(minWidth: 180, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        }
                    } else {
                        Picker("Filters section", selection: $showingPreview) {
                            Text("Editor").tag(false)
                            Text("Preview").tag(true)
                        }
                        .pickerStyle(.segmented)
                        if showingPreview {
                            ScrollView { previewPane }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        } else {
                            editor
                        }
                    }
                }
                .padding(16)
                .disabled(showingSaved && tier != .threePane)
                .accessibilityHidden(showingSaved && tier != .threePane)
                if showingSaved && tier != .threePane {
                    Color.black.opacity(0.24)
                        .ignoresSafeArea()
                        .onTapGesture { showingSaved = false }
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 12) {
                        Button("Close Saved Filters") { showingSaved = false }
                            .focused($keyboardTarget, equals: .savedClose)
                            .keyboardShortcut(.cancelAction)
                        sidebar
                    }
                    .padding(16)
                    .frame(width: min(300, max(180, geometry.size.width - 32)), alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .topLeading)
                    .background(.regularMaterial)
                    .accessibilityElement(children: .contain)
                }
            }
            .onChange(of: showingSaved) { _, isShowing in
                guard tier != .threePane else { return }
                Task { @MainActor in
                    await Task.yield()
                    guard showingSaved == isShowing else { return }
                    keyboardTarget = isShowing ? .savedClose : .savedTrigger
                }
            }
            .onChange(of: tier) { _, new in
                if new == .threePane { showingSaved = false }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if UITestLaunch.current.isEnabled { AppearanceProbe() }
        }
        .onChange(of: draft) {
            invalidatePreview()
            if !model.isCreatingAlbum { showAlbumStatus = false }
        }
        .sheet(item: $albumRequest) { request in
            AlbumConfirmationSheet(request: request) { name in
                albumRequest = nil
                showAlbumStatus = true
                Task {
                    if request.action == .queue {
                        if await model.openFilterWorkQueue(named: request.suggestedName, filter: request.expression, albumName: name) {
                            onSwitchToTag?()
                        }
                    } else {
                        await model.createAlbum(named: name, filter: request.expression,
                                                previewedCount: request.matchCount)
                    }
                }
            } onCancel: {
                albumRequest = nil
            }
            .environmentObject(model)
        }
    }

    /// Default album name: the loaded saved filter's name, else the filter's summary.
    private var suggestedAlbumName: String {
        // Compare in the draft's normalized form: a saved `.has(x)` loads as `.and([.has(x)])`.
        if let current = savedFilters.current, FilterDraft(current.expression).expression == filter {
            return current.name
        }
        let summary = filter.summary
        return summary.count > 60 ? String(summary.prefix(59)) + "…" : summary
    }

    private var editor: some View {
        let issues = draft.issues()
        let isValid = issues.isEmpty
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Condition Builder").font(.title2.bold())
                    Text("Combine keyword rules across your Photos library.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer(minLength: 8)
                Text("Read-Only")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.success)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(palette.successSurface, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(palette.success.opacity(0.35), lineWidth: 1)
                    }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    FilterGroupCard(
                        draft: $draft,
                        group: draft.root,
                        isRoot: true,
                        issues: issues,
                        keywords: model.allKeywords
                    )

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle")
                            .font(.caption)
                            .foregroundStyle(palette.accentText)
                            .padding(.top, 1)
                        Text(isValid
                             ? "Tip: Add a second condition (e.g., Has or Does Not Have another keyword) to narrow your match set before queuing for rapid tagging."
                             : "Choose a keyword for each row to preview. Saved filters stay local until you create an album.")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                    .overlay {
                        RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                            .strokeBorder(palette.accent.opacity(0.28), lineWidth: 1)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("LIVE FILTER QUERY")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.textTertiary)
                    Spacer()
                    Text(isValid ? "Valid syntax" : "Needs keyword")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(isValid ? palette.success : palette.textSecondary)
                }

                Text(filter.summary)
                    .font(.callout.monospaced())
                    .foregroundStyle(palette.textPrimary)
                    .textSelection(.enabled)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                    .overlay {
                        RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                            .strokeBorder(palette.border, lineWidth: 1)
                    }

                Button {
                    runPreview()
                } label: {
                    HStack {
                        Spacer()
                        if isLoading {
                            ProgressView().controlSize(.small)
                        } else {
                            Label("Run Preview", systemImage: "magnifyingglass")
                        }
                        Spacer()
                    }
                }
                .buttonStyle(FrameWorkButtonStyle(role: .primary))
                .keyboardShortcut(.defaultAction)
                .disabled(isLoading || !isValid || !model.filtersLibraryState.canPreview)
                .accessibilityLabel(isLoading ? "Previewing" : "Preview")
                .accessibilityHint("Counts the photos that match this filter. Nothing in Photos changes.")
                .accessibilityIdentifier("filtersPreviewButton")
            }
            .padding(12)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(palette.border, lineWidth: 1)
            }
        }
    }

    private var previewPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Preview").font(.title2.bold())

            albumStatusLine

            if isLoading {
                ProgressView("Checking the Photos library…")
            } else if let preview {
                previewContent(preview)
            } else {
                libraryStateView(model.filtersLibraryState)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    /// Placeholder shown before a preview: loading, no library, no keywords, or ready.
    /// Plain views rather than `ContentUnavailableView`: on macOS that view flattens its content
    /// and the container's identifier overrides the children's, so the title and message never
    /// showed up in the accessibility tree under their own identifiers.
    private func libraryStateView(_ state: FiltersLibraryState) -> some View {
        VStack(spacing: 10) {
            Group {
                if state == .loading {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: state.systemImage)
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityHidden(true)

            Text(state.title)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("filtersEmptyStateTitle")

            Text(state.message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("filtersEmptyStateMessage")

            if state.offersChooseLibrary {
                Button("Choose Library…") { model.chooseLibrary() }
                    .accessibilityHint("Pick the Photos library to read keywords from.")
                    .accessibilityIdentifier("filtersChooseLibraryButton")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filtersEmptyState")
    }

    /// Album creation goes through Photos; say so up front when Photos isn't open.
    @ViewBuilder
    private var photosNotRunningNote: some View {
        if !model.isPhotosRunning {
            Label("Photos isn't open. Creating an album will open it.", systemImage: "info.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Photos isn't open. Creating an album will open it.")
                .accessibilityIdentifier("photosNotRunningNote")
        }
    }

    /// The shared status line (the same text Tag mode shows), visible once an album action starts:
    /// progress while it runs, then the result with any partial-failure counts.
    @ViewBuilder
    private var albumStatusLine: some View {
        if showAlbumStatus || model.isCreatingAlbum, !model.status.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if model.isCreatingAlbum { ProgressView().controlSize(.small) }
                Text(model.status)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(model.isCreatingAlbum ? "In progress: \(model.status)" : "Status: \(model.status)")
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("statusLabel")
        }
    }

    @ViewBuilder
    private func previewContent(_ result: FilterPreviewResult) -> some View {
        switch result {
        case .success(let value):
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("\(value.matchCount.formatted()) of \(value.totalCount.formatted()) photos match")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                                .accessibilityIdentifier("filtersPreviewCount")
                            Text("Read-Only Preview")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(palette.success)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(palette.successSurface, in: Capsule())
                        }
                        Text("Query: \(filter.summary)")
                            .font(.caption.monospaced())
                            .foregroundStyle(palette.textSecondary)
                            .textSelection(.enabled)
                    }
                    Spacer(minLength: 8)
                    if value.matchCount > 0 {
                        HStack(spacing: 8) {
                            Button {
                                albumRequest = AlbumRequest(suggestedName: suggestedAlbumName,
                                                            matchCount: value.matchCount,
                                                            expression: filter)
                            } label: {
                                Label("Create Album in Photos…", systemImage: "rectangle.stack.badge.plus")
                            }
                            .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                            .disabled(model.isCreatingAlbum)
                            .accessibilityIdentifier("createAlbumButton")
                            .help("Make a Photos album containing every matching photo. You confirm first.")

                            Button {
                                requestQueue(named: suggestedAlbumName, expression: filter)
                            } label: {
                                Label("Open in Tag Queue", systemImage: "tag")
                            }
                            .buttonStyle(FrameWorkButtonStyle(role: .primary))
                            .disabled(model.isCreatingAlbum)
                            .accessibilityIdentifier("openTagQueueButton")
                            .help("Create a new Photos album with these matches, then open Tag mode after confirmation.")
                        }
                    }
                }
                if value.matchCount > 0 {
                    photosNotRunningNote
                    sampleGrid(value)
                } else {
                    Label("No photos match this filter.", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                }
            }
        case .invalidFilter(let issues):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(issues.enumerated()), id: \.offset) { _, issue in
                    Label {
                        Text(issue.message).foregroundStyle(.primary)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                    }
                }
            }
        case .failure(let failure):
            Label {
                Text(failure.message).foregroundStyle(.primary)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Thumbnails of the sample matches. Photos with no local preview image get a placeholder tile.
    private func sampleGrid(_ value: FilterPreview) -> some View {
        let tile = FilterThumbnailSize.resolve(thumbnailSizeRaw).tileSize
        return VStack(alignment: .leading, spacing: 6) {
            Picker("Thumbnail size", selection: $thumbnailSizeRaw) {
                ForEach(FilterThumbnailSize.allCases, id: \.self) { size in
                    Text(size.title).tag(size.rawValue)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("filtersThumbnailSize")
            .help("Change the size of preview thumbnails in Filters.")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: tile, maximum: tile), spacing: 8)],
                      alignment: .leading, spacing: 8) {
                ForEach(Array(value.sampleIDs.enumerated()), id: \.element) { index, id in
                    let short = ThumbnailLoader.assetUUID(from: id)
                    let displayID = short.count > 10 ? String(short.prefix(8)) + "…" : short
                    VStack(spacing: 0) {
                        ZStack(alignment: .topLeading) {
                            Group {
                                if let img = model.thumbnail(for: id) {
                                    Image(nsImage: img)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Image(systemName: "photo")
                                        .font(.title2)
                                        .foregroundStyle(palette.textTertiary)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                        .background(palette.insetSurface)
                                }
                            }
                            .frame(width: tile, height: max(64, tile - 22))
                            .clipped()

                            Text("#\(index + 1)")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.black.opacity(0.68), in: RoundedRectangle(cornerRadius: 4))
                                .padding(5)
                        }

                        HStack(spacing: 4) {
                            Text(displayID)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(palette.textSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .frame(width: tile, alignment: .leading)
                        .background(palette.surface)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(palette.border, lineWidth: 1)
                    }
                }
            }
            // One VoiceOver stop for the whole grid instead of a dozen identical "Matching photo" items.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(value.sampleIDs.count.formatted()) sample matching photos")
            .accessibilityAddTraits(.isImage)
            if value.matchCount > value.sampleIDs.count {
                Text("Showing the first \(value.sampleIDs.count.formatted()) of \(value.matchCount.formatted()), oldest first.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Drops any in-flight preview and clears the shown result. Called whenever the draft changes.
    @MainActor
    private func invalidatePreview() {
        previewTask?.cancel()
        previewTask = nil
        previewGeneration += 1
        isLoading = false
        preview = nil
    }

    @MainActor
    private func runPreview() {
        previewTask?.cancel()
        previewGeneration += 1
        let generation = previewGeneration
        let snapshot = draft
        let expression = filter
        isLoading = true

        previewTask = Task { @MainActor in
            let result = await model.previewFilter(expression)
            // The library read itself can't be interrupted, so check the result is still
            // wanted: not cancelled, no newer run or edit since, and the draft is unchanged.
            guard !Task.isCancelled, generation == previewGeneration, draft == snapshot else { return }
            preview = result
            showingPreview = true
            if case .success(let value) = result,
               let current = savedFilters.current,
               FilterDraft(current.expression).expression == expression {
                savedFilters.recordPreview(current.id, matchCount: value.matchCount, expression: expression)
            }
            isLoading = false
            previewTask = nil
        }
    }

    @MainActor
    private func requestQueue(named name: String, expression: FilterExpression) {
        Task {
            let result = await model.previewFilter(expression)
            guard case .success(let value) = result, value.matchCount > 0 else {
                showAlbumStatus = true
                model.status = "No matching photos could be confirmed. No album was created."
                return
            }
            albumRequest = AlbumRequest(action: .queue,
                                        suggestedName: TaggerModel.workQueueAlbumName(for: name),
                                        matchCount: value.matchCount, expression: expression)
        }
    }

}

/// Under `-uiTesting` only: reports the color scheme and contrast SwiftUI actually resolved, so UI
/// tests can check that `-uiAppearance dark` / `-uiContrast increased` took effect. Effectively
/// invisible. A real `Text` (static text) carrying the string in both its label and value: macOS
/// XCUITest dropped the value of a bare `Color.clear` element, reading only "Appearance ".
private struct AppearanceProbe: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    private var summary: String {
        "\(colorScheme == .dark ? "dark" : "light"), \(contrast == .increased ? "increased" : "standard")"
    }

    var body: some View {
        Text(summary)
            .font(.system(size: 1))
            .lineLimit(1)
            .fixedSize()
            .frame(width: 1, height: 1)
            .clipped()
            .allowsHitTesting(false)
            .accessibilityIdentifier("uiAppearanceProbe")
            .accessibilityLabel(summary)
            .accessibilityValue(summary)
    }
}

// MARK: - Builder views ---------------------------------------------------------

/// One group of conditions with its operator. Groups nest by rendering child cards recursively.
private struct FilterGroupCard: View {
    @Environment(\.frameWorkPalette) private var palette
    @Binding var draft: FilterDraft
    let group: FilterDraft.Group
    let isRoot: Bool
    let issues: [UUID: [FilterExpression.Issue]]
    let keywords: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Picker("Group operator", selection: operatorBinding) {
                    ForEach(FilterDraft.GroupOperator.allCases) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
                .accessibilityLabel("Group operator")

                Spacer()

                if !isRoot {
                    Button {
                        draft.remove(group.id)
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove group")
                }
            }

            ForEach(group.children) { child in
                switch child {
                case .condition(let condition):
                    FilterConditionRow(
                        draft: $draft,
                        condition: condition,
                        issues: issues[condition.id] ?? [],
                        keywords: keywords
                    )
                case .group(let inner):
                    FilterGroupCard(draft: $draft, group: inner, isRoot: false, issues: issues, keywords: keywords)
                }
            }

            if let problems = issues[group.id] {
                ForEach(problems, id: \.message) { problem in
                    // Orange only on the icon: orange text is ~2.2:1 on light backgrounds.
                    Label {
                        Text(problem.message).foregroundStyle(.primary)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                    }
                    .font(.caption)
                }
            }

            HStack(spacing: 12) {
                Button { draft.addCondition(to: group.id) } label: { Label("Condition", systemImage: "plus") }
                Button { draft.addGroup(to: group.id) } label: { Label("Group", systemImage: "plus.square.on.square") }
            }
            .buttonStyle(.borderless)
            .font(.callout)
        }
        .padding(12)
        .background(isRoot ? palette.surface : palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(issues[group.id] == nil ? palette.border : palette.warning.opacity(0.5), lineWidth: 1)
        }
    }

    private var operatorBinding: Binding<FilterDraft.GroupOperator> {
        Binding(
            get: { group.op },
            set: { newValue in draft.updateGroup(group.id) { $0.op = newValue } }
        )
    }
}

/// One "Has / Doesn't have <keyword>" row.
private struct FilterConditionRow: View {
    @Environment(\.frameWorkPalette) private var palette
    @Binding var draft: FilterDraft
    let condition: FilterDraft.Condition
    let issues: [FilterExpression.Issue]
    let keywords: [String]

    @State private var compact = false

    var body: some View {
        Group {
            if compact {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        conditionPicker
                        Spacer(minLength: 0)
                        rowActions
                    }
                    keywordPicker
                }
            } else {
                HStack(spacing: 8) {
                    conditionPicker
                    keywordPicker
                    rowActions
                }
            }
        }
        .padding(8)
        .onGeometryChange(for: Bool.self) { $0.size.width < 420 } action: { compact = $0 }
        .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private var conditionPicker: some View {
        Picker("Condition", selection: matchBinding) {
            ForEach(FilterDraft.Match.allCases) { Text($0.title).tag($0) }
        }
        .labelsHidden()
        .fixedSize()
        .accessibilityLabel("Condition type")
    }

    private var keywordPicker: some View {
        Picker("Keyword", selection: keywordBinding) {
            Text("Choose keyword…").tag(String?.none)
            ForEach(keywords, id: \.self) { Text($0).tag(Optional($0)) }
        }
        .labelsHidden()
        .frame(maxWidth: .infinity, alignment: .leading)
        .help(condition.keyword ?? "Choose keyword")
        .accessibilityLabel("Keyword")
    }

    private var rowActions: some View {
        HStack(spacing: 8) {
            Button {
                draft.wrap(condition.id)
            } label: {
                Image(systemName: "parentheses")
            }
            .buttonStyle(.plain)
            .help("Put this condition in its own group")
            .accessibilityLabel("Group this condition")

            Button {
                draft.remove(condition.id)
            } label: {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove condition")
        }
    }

    private var matchBinding: Binding<FilterDraft.Match> {
        Binding(
            get: { condition.match },
            set: { newValue in draft.updateCondition(condition.id) { $0.match = newValue } }
        )
    }

    private var keywordBinding: Binding<String?> {
        Binding(
            get: { condition.keyword },
            set: { newValue in draft.updateCondition(condition.id) { $0.keyword = newValue } }
        )
    }
}
