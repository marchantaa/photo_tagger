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
    @AppStorage("buttonSize") private var sizeRaw = ButtonSize.medium.rawValue
    @AppStorage(AppDelegate.keepOnTopKey) private var keepOnTop = true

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
                .accessibilityIdentifier("tagKeywordSearchField")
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
                // Apply from the binding's setter: an `.onChange` inside a Menu may not run once the
                // menu dismisses, which would save the preference without moving the panel.
                Toggle("Keep on top", isOn: Binding(
                    get: { keepOnTop },
                    set: { newValue in
                        keepOnTop = newValue
                        Task { @MainActor in
                            await Task.yield()    // let the menu finish closing first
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
