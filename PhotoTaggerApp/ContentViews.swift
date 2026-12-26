import SwiftUI
import AppKit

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