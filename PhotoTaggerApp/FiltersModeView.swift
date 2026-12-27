import SwiftUI

struct FiltersModeView: View {
    @EnvironmentObject private var model: TaggerModel
    // Owned by ContentView so the draft and preview survive switching to Tag and back.
    @Binding var draft: FilterDraft
    @Binding var preview: FilterPreviewResult?
    let savedFilters: SavedFilterLibrary
    @State private var isLoading = false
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

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            SavedFiltersSidebar(library: savedFilters, draft: $draft, libraryKeywords: libraryKeywords)
                .frame(minWidth: 170, idealWidth: 200, maxWidth: 240, maxHeight: .infinity, alignment: .topLeading)

            Divider()

            editor
                .frame(minWidth: 280, maxWidth: 520, maxHeight: .infinity, alignment: .topLeading)

            Divider()

            previewPane
                .frame(minWidth: 180, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(16)
        .onChange(of: draft) {
            invalidatePreview()
            if !model.isCreatingAlbum { showAlbumStatus = false }
        }
        .sheet(item: $albumRequest) { request in
            AlbumConfirmationSheet(request: request) { name in
                albumRequest = nil
                showAlbumStatus = true
                Task {
                    await model.createAlbum(named: name, filter: request.expression,
                                            previewedCount: request.matchCount)
                }
            } onCancel: {
                albumRequest = nil
            }
            .environmentObject(model)
        }
    }

    /// Default album name: the loaded saved filter's name, else the filter's summary.
    private var suggestedAlbumName: String {
        if let current = savedFilters.current, current.expression == filter { return current.name }
        let summary = filter.summary
        return summary.count > 60 ? String(summary.prefix(59)) + "…" : summary
    }

    private var editor: some View {
        let issues = draft.issues()
        return VStack(alignment: .leading, spacing: 12) {
            Text("Filter").font(.title2.bold())

            ScrollView {
                FilterGroupCard(
                    draft: $draft,
                    group: draft.root,
                    isRoot: true,
                    issues: issues,
                    keywords: model.allKeywords
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(filter.summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                if !issues.isEmpty {
                    Label("Fix the highlighted rows to preview.", systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            HStack {
                Spacer()
                Button {
                    runPreview()
                } label: {
                    if isLoading {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Preview", systemImage: "magnifyingglass")
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(isLoading || !issues.isEmpty)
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
                ContentUnavailableView(
                    "Ready to preview",
                    systemImage: "line.3.horizontal.decrease.circle",
                    description: Text("Choose a keyword for each condition, then select Preview.")
                )
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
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
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private func previewContent(_ result: FilterPreviewResult) -> some View {
        switch result {
        case .success(let value):
            VStack(alignment: .leading, spacing: 8) {
                Text("\(value.matchCount.formatted()) of \(value.totalCount.formatted()) photos match")
                    .font(.title3.weight(.semibold))
                Text(filter.summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                if value.matchCount > 0 {
                    Button {
                        albumRequest = AlbumRequest(suggestedName: suggestedAlbumName,
                                                    matchCount: value.matchCount,
                                                    expression: filter)
                    } label: {
                        Label("Create Album in Photos…", systemImage: "rectangle.stack.badge.plus")
                    }
                    .disabled(model.isCreatingAlbum)
                    .help("Make a Photos album containing every matching photo. You confirm first.")
                    sampleGrid(value)
                } else {
                    Label("No photos match this filter.", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                }
            }
        case .invalidFilter(let issues):
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(issues.enumerated()), id: \.offset) { _, issue in
                    Label(issue.message, systemImage: "exclamationmark.triangle")
                }
            }
            .foregroundStyle(.orange)
        case .failure(let failure):
            Label(failure.message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.orange)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Thumbnails of the sample matches. Photos with no local preview image get a placeholder tile.
    private func sampleGrid(_ value: FilterPreview) -> some View {
        let tile: CGFloat = 72
        return VStack(alignment: .leading, spacing: 6) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: tile, maximum: tile), spacing: 6)],
                      alignment: .leading, spacing: 6) {
                ForEach(value.sampleIDs, id: \.self) { id in
                    Group {
                        if let img = model.thumbnail(for: id) {
                            Image(nsImage: img)
                                .resizable()
                                .scaledToFill()
                        } else {
                            Image(systemName: "photo")
                                .font(.title2)
                                .foregroundStyle(.tertiary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(.quaternary.opacity(0.5))
                        }
                    }
                    .frame(width: tile, height: tile)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .accessibilityLabel("Matching photo")
                }
            }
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
        let libraryPath = model.libraryPath
        let expression = filter
        isLoading = true

        previewTask = Task { @MainActor in
            let result = await Task.detached(priority: .userInitiated) {
                PhotosLibraryReader.previewFilter(libraryPath, expression)
            }.value
            // The library read itself can't be interrupted, so check the result is still
            // wanted: not cancelled, no newer run or edit since, and the draft is unchanged.
            guard !Task.isCancelled, generation == previewGeneration, draft == snapshot else { return }
            preview = result
            isLoading = false
            previewTask = nil
        }
    }
}

// MARK: - Builder views ---------------------------------------------------------

/// One group of conditions with its operator. Groups nest by rendering child cards recursively.
private struct FilterGroupCard: View {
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
                    Label(problem.message, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            HStack(spacing: 12) {
                Button { draft.addCondition(to: group.id) } label: { Label("Condition", systemImage: "plus") }
                Button { draft.addGroup(to: group.id) } label: { Label("Group", systemImage: "plus.square.on.square") }
            }
            .buttonStyle(.borderless)
            .font(.callout)
        }
        .padding(10)
        .background(.quaternary.opacity(isRoot ? 0.25 : 0.5), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(issues[group.id] == nil ? .clear : Color.orange))
    }

    private var operatorBinding: Binding<FilterDraft.GroupOperator> {
        Binding(
            get: { group.op },
            set: { newValue in draft.updateGroup(group.id) { $0.op = newValue } }
        )
    }
}

/// One "Has / Doesn't have <keyword>" row. A row with a problem gets an orange outline.
private struct FilterConditionRow: View {
    @Binding var draft: FilterDraft
    let condition: FilterDraft.Condition
    let issues: [FilterExpression.Issue]
    let keywords: [String]

    var body: some View {
        HStack(spacing: 8) {
            Picker("Condition", selection: matchBinding) {
                ForEach(FilterDraft.Match.allCases) { Text($0.title).tag($0) }
            }
            .labelsHidden()
            .fixedSize()
            .accessibilityLabel("Condition type")

            Picker("Keyword", selection: keywordBinding) {
                Text("Choose keyword…").tag(String?.none)
                ForEach(keywords, id: \.self) { Text($0).tag(Optional($0)) }
            }
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Keyword")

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
        .padding(8)
        .background(.background.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(issues.isEmpty ? .clear : Color.orange))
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
