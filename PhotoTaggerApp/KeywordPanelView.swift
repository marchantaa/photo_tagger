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
    @AppStorage("buttonSize") private var sizeRaw = ButtonSize.medium.rawValue
    @AppStorage(AppDelegate.keepOnTopKey) private var keepOnTop = true

    private var size: ButtonSize { ButtonSize(rawValue: sizeRaw) ?? .medium }
    private var columns: [GridItem] { [GridItem(.adaptive(minimum: size.minWidth), spacing: 8)] }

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

    private var thumbnailAccounting: SelectionThumbnailAccounting {
        SelectionThumbnailAccounting(
            selectedCount: model.items.count,
            slotAvailability: model.thumbSlots.map { $0 != nil }
        )
    }

    @ViewBuilder
    private func thumbnailTile(_ image: NSImage?) -> some View {
        if let image {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: 40, height: 40)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .accessibilityLabel("Selected photo thumbnail")
        } else {
            Image(systemName: "photo")
                .foregroundStyle(.secondary)
                .frame(width: 40, height: 40)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .accessibilityLabel("Selected photo, thumbnail unavailable")
        }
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
    }

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(model.items.isEmpty ? "No photos selected" : "\(model.items.count) selected")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityIdentifier("tagSelectionHeading")
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            // One tile per leading selected item; unavailable thumbnails keep their
                            // place as a matte placeholder so the overflow count stays truthful.
                            ForEach(0..<thumbnailAccounting.representedCount, id: \.self) { index in
                                thumbnailTile(model.thumbSlots.indices.contains(index) ? model.thumbSlots[index] : nil)
                            }
                        }
                    }
                    .frame(maxWidth: 180, minHeight: 40, maxHeight: 40)
                    .accessibilityIdentifier("tagSelectedPhotoThumbnails")

                    if let badge = SelectionThumbnailAccounting.overflowBadgeText(for: thumbnailAccounting.overflowCount) {
                        Text(badge)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: true, vertical: false)
                            .layoutPriority(1)
                            .accessibilityLabel("\(thumbnailAccounting.overflowCount) more selected photos")
                    }
                }
                // Keep the thumbnail viewport and badge at their measured content widths. The
                // surrounding header may compress its title and spacer, but never the count.
                .fixedSize(horizontal: true, vertical: false)
            }

            FlowLayout(spacing: 8) {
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
                    .accessibilityLabel("Search keywords")
                    .accessibilityIdentifier("tagKeywordSearchField")
                    .frame(width: 140)
                    .focused($focusedElement, equals: .filterField)

                HStack(spacing: 6) {
                    TextField("New keyword", text: $newKeyword)
                        .textFieldStyle(.roundedBorder)
                        .accessibilityLabel("New keyword")
                        .focused($focusedElement, equals: .newKeywordField)
                        .frame(width: 125)
                        .onSubmit(addNew)
                    Button("Add", action: addNew)
                        .disabled(newKeyword.trimmingCharacters(in: .whitespaces).isEmpty || model.items.isEmpty)
                }

                Picker("Keyword density", selection: $sizeRaw) {
                    ForEach(ButtonSize.allCases, id: \.rawValue) { size in
                        Text(size.label).tag(size.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                // The visible label inflates the segmented control's ideal height (~224 pt),
                // which FlowLayout then uses as the row height. Hiding it restores the intrinsic
                // ~24 pt height; the Picker title remains available to accessibility.
                .labelsHidden()
                .frame(width: 90)
                .help("Keyword density")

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
                    Image(systemName: "gearshape")
                        .accessibilityLabel("Tag workspace settings")
                }
                .menuStyle(.borderlessButton)
                .frame(width: 36)
                .help("Tag workspace settings")
                .accessibilityLabel("Tag workspace settings")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
