#if DEBUG
import SwiftUI

// MARK: - Filters mode design mockup (iteration 2) ------------------------------
//
// Static, sample-data-only mockup for design review (Xcode previews).
// Not wired to TaggerModel, FilterExpression, or Photos; compiled in Debug only.
// Delete or replace once the real views exist (UI plan, Steps 2-4).
//
// Iteration 2: colour-coded groups, compact saved-filter sidebar, richer preview controls,
// persistent results bar in narrow mode, and a navigation bar prepared for later phases.

// MARK: Model

private enum MockOp: String, CaseIterable, Identifiable {
    case all, any, none, notAll
    var id: String { rawValue }

    // Maps to FilterExpression: all=.and, any=.or, none=.not(.or), notAll=.not(.and)
    var title: String {
        switch self {
        case .all: "Match ALL of these"
        case .any: "Match ANY of these"
        case .none: "Match NONE of these"
        case .notAll: "Match NOT ALL of these"
        }
    }
    var symbol: String {
        switch self {
        case .all: "checkmark.circle"
        case .any: "arrow.triangle.branch"
        case .none: "nosign"
        case .notAll: "xmark.circle"
        }
    }
    var tint: Color {
        switch self {
        case .all: .blue
        case .any: .purple
        case .none, .notAll: MockStyle.exclusion
        }
    }
}

private enum MockStyle {
    static let exclusion = Color(red: 0.85, green: 0.58, blue: 0.10)   // amber
    static let success = Color.green
    static let warning = Color.orange
}

private struct MockNode: Identifiable {
    enum Kind {
        case condition(negated: Bool, keyword: String?)   // nil keyword = not chosen yet (invalid)
        case group(op: MockOp, children: [MockNode])
    }
    let id = UUID()
    var kind: Kind

    static func has(_ k: String?) -> MockNode { MockNode(kind: .condition(negated: false, keyword: k)) }
    static func missing(_ k: String?) -> MockNode { MockNode(kind: .condition(negated: true, keyword: k)) }
    static func group(_ op: MockOp, _ children: [MockNode]) -> MockNode {
        MockNode(kind: .group(op: op, children: children))
    }
}

private enum MockPreviewState {
    case result(match: Int, total: Int, outdated: Bool)
    case invalid(problems: Int)
    case failure(String)
}

private enum MockNav: CaseIterable, Identifiable {
    case tag, filters, intelligence, review, dashboard, settings
    var id: Self { self }
    var title: String {
        switch self {
        case .tag: "Tag"
        case .filters: "Filters"
        case .intelligence: "Intelligence"
        case .review: "Review"
        case .dashboard: "Dashboard"
        case .settings: "Settings"
        }
    }
    var symbol: String {
        switch self {
        case .tag: "tag"
        case .filters: "line.3.horizontal.decrease.circle"
        case .intelligence: "sparkles"
        case .review: "checklist"
        case .dashboard: "chart.bar"
        case .settings: "gearshape"
        }
    }
    /// Only Tag and Filters are operational in this phase.
    var isAvailable: Bool { self == .tag || self == .filters }
}

private struct MockSaved: Identifiable {
    let id = UUID()
    let name: String
    let symbol: String
    let count: Int
}

private struct MockSavedSection: Identifiable {
    let id = UUID()
    let title: String
    let symbol: String
    let items: [MockSaved]
}

// MARK: Sample data

private enum MockData {
    static let valid = MockNode.group(.all, [
        .has("BYU Football"),
        .group(.any, [.has("Stadium"), .has("Tailgate")]),
        .group(.none, [.has("Edited"), .has("Duplicate")]),
    ])
    static let validSentence = "Find photos tagged BYU Football that also have either Stadium or Tailgate, excluding any tagged Edited or Duplicate."
    static let validExact = "has “BYU Football” AND (has “Stadium” OR has “Tailgate”) AND not (has “Edited” OR has “Duplicate”)"

    static let invalid = MockNode.group(.all, [
        .has("BYU Football"),
        .has(nil),
        .group(.any, [.has("Stadium"), .has(nil)]),
    ])
    static let invalidSentence = "Find photos tagged BYU Football that also have … (choose a keyword for each highlighted condition to finish this filter)."
    static let invalidExact = "has “BYU Football” AND (has ?) AND (has “Stadium” OR has ?)"

    // Counts are illustrative; real counts would be cached and refreshed in the background.
    static let savedSections = [
        MockSavedSection(title: "Favourites", symbol: "star.fill", items: [
            MockSaved(name: "BYU stadium, unedited", symbol: "sportscourt", count: 412),
            MockSaved(name: "Needs a second tag", symbol: "tag.circle", count: 238),
            MockSaved(name: "Travel without people", symbol: "airplane", count: 86),
        ]),
        MockSavedSection(title: "Cleanup", symbol: "folder", items: [
            MockSaved(name: "Only “Family”", symbol: "person.2", count: 326),
            MockSaved(name: "Only “BYU”", symbol: "graduationcap", count: 142),
        ]),
    ]
}

// MARK: Navigation bar

private struct MockNavBar: View {
    let selected: MockNav
    let compact: Bool    // compact: only the selected item shows its label

    var body: some View {
        HStack(spacing: 4) {
            ForEach(MockNav.allCases) { item in
                Button { } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.symbol)
                        if !compact || item == selected { Text(item.title) }
                    }
                    .font(.callout.weight(item == selected ? .semibold : .regular))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(item == selected ? Color.accentColor.opacity(0.22) : .clear))
                }
                .buttonStyle(.plain)
                .disabled(!item.isAvailable)
                .opacity(item.isAvailable ? 1 : 0.45)
                .help(item.isAvailable ? item.title : "\(item.title): coming later")
                .accessibilityLabel(item.title)
            }
        }
    }
}

// MARK: Filter editor

private struct MockConditionRow: View {
    let negated: Bool
    let keyword: String?

    var body: some View {
        HStack(spacing: 8) {
            Menu {
                Button("Has") {}
                Button("Doesn't have") {}
            } label: {
                Label(negated ? "Doesn't have" : "Has", systemImage: negated ? "minus.circle" : "checkmark")
                    .foregroundStyle(negated ? MockStyle.exclusion : Color.primary)
            }
            .fixedSize()

            Button { } label: {
                Text(keyword ?? "Choose keyword…").font(.callout.weight(keyword == nil ? .regular : .medium))
                Image(systemName: "chevron.up.chevron.down").font(.caption2)
            }
            .buttonStyle(.bordered)

            if keyword == nil {
                // Warning is text + icon + outline, never colour alone.
                Label("Choose a keyword", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(MockStyle.warning)
            }
            Spacer()
            Button { } label: { Image(systemName: "minus.circle") }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Remove condition")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8).fill(.background))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(keyword == nil ? MockStyle.warning : Color.primary.opacity(0.12),
                        lineWidth: keyword == nil ? 1.5 : 1)
        )
    }
}

private struct MockGroupCard: View {
    let op: MockOp
    let children: [MockNode]
    let depth: Int

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(op.tint).frame(width: 4)      // colour bar; the label carries the meaning too
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Menu {
                        ForEach(MockOp.allCases) { o in
                            Button { } label: { Label(o.title, systemImage: o.symbol) }
                        }
                    } label: {
                        Label(op.title, systemImage: op.symbol)
                            .font(.callout.bold())
                            .foregroundStyle(op.tint)
                    }
                    .fixedSize()
                    Spacer()
                    if depth > 0 {
                        Button { } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Remove group")
                    }
                }
                ForEach(children) { MockNodeView(node: $0, depth: depth + 1) }
                HStack(spacing: 8) {
                    Button { } label: { Label("Condition", systemImage: "plus") }
                    Button { } label: { Label("Group", systemImage: "plus.square.on.square") }
                        .disabled(depth >= 3)     // real limit is FilterExpression.maxDepth
                }
                .controlSize(.small)
            }
            .padding(10)
        }
        .background(op.tint.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(op.tint.opacity(0.45)))
    }
}

private struct MockNodeView: View {
    let node: MockNode
    var depth = 0

    var body: some View {
        switch node.kind {
        case .condition(let negated, let keyword):
            MockConditionRow(negated: negated, keyword: keyword)
        case .group(let op, let children):
            MockGroupCard(op: op, children: children, depth: depth)
        }
    }
}

private struct MockSummary: View {
    let sentence: String
    let exact: String
    var showExact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("In plain English").font(.caption.bold()).foregroundStyle(.secondary)
            Text(sentence).font(.callout).textSelection(.enabled)
            // The sentence is friendlier; the exact logic stays one click away so nesting is never ambiguous.
            DisclosureGroup("Exact logic", isExpanded: .constant(showExact)) {
                Text(exact).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
            .font(.caption)
        }
    }
}

// MARK: Results

private struct MockTile: View {
    let color: Color
    var caption: String?      // shown on hover

    var body: some View {
        RoundedRectangle(cornerRadius: 6).fill(color.gradient)
            .aspectRatio(1, contentMode: .fit)
            .overlay(Image(systemName: "photo").foregroundStyle(.white.opacity(0.7)))
            .overlay(alignment: .bottom) {
                if let caption {
                    Text(caption).font(.caption2).lineLimit(2)
                        .padding(4).frame(maxWidth: .infinity)
                        .background(.ultraThinMaterial)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

private struct MockResultControls: View {
    var body: some View {
        HStack(spacing: 10) {
            Menu("Oldest first") {
                Button("Oldest first") {}
                Button("Newest first") {}
                Button("Random") {}
            }
            .fixedSize()
            HStack(spacing: 4) {
                Image(systemName: "square.grid.3x3").font(.caption2)
                Slider(value: .constant(0.4)).frame(width: 70).controlSize(.small)
                Image(systemName: "square.grid.2x2").font(.caption)
            }
            .accessibilityLabel("Thumbnail size")
            Button { } label: { Image(systemName: "arrow.clockwise") }
                .help("Refresh results")
                .accessibilityLabel("Refresh results")
        }
        .controlSize(.small)
    }
}

private struct MockPreviewPane: View {
    let state: MockPreviewState

    private let colors = (0..<12).map { Color(hue: Double($0) / 12, saturation: 0.35, brightness: 0.8) }
    private let columns = [GridItem(.adaptive(minimum: 64), spacing: 6)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Preview").font(.title3.bold())
                Spacer()
            }
            content
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.primary.opacity(0.04)))
    }

    @ViewBuilder private var content: some View {
        switch state {
        case .result(let match, let total, let outdated):
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(match > 0 ? MockStyle.success : .secondary)
                    Text(match.formatted()).font(.system(size: 34, weight: .bold, design: .rounded))
                    Text("of \(total.formatted()) match").foregroundStyle(.secondary)
                }
                if outdated {
                    Label("Out of date, updating…", systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption).foregroundStyle(MockStyle.warning)
                }
                if match == 0 {
                    Text("No photos match. This is a real result, not an error.")
                        .font(.callout).foregroundStyle(.secondary)
                } else {
                    MockResultControls()
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(Array(colors.enumerated()), id: \.offset) { i, c in
                            MockTile(color: c, caption: i == 2 ? "BYU Football · Stadium" : nil)   // i == 2 shows the hover state
                        }
                    }
                    Button { } label: { Label("Browse all \(match.formatted())", systemImage: "square.grid.3x3") }
                        .controlSize(.small)
                }
            }
            .opacity(outdated ? 0.45 : 1)
        case .invalid(let problems):
            Label("\(problems) condition\(problems == 1 ? "" : "s") need a keyword. Fix them to see a preview.",
                  systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(MockStyle.warning)
        case .failure(let message):
            VStack(alignment: .leading, spacing: 6) {
                Label("Couldn't run the preview", systemImage: "xmark.octagon.fill").foregroundStyle(.red)
                Text(message).font(.callout).foregroundStyle(.secondary)
                Button("Try again") { }.controlSize(.small)
            }
        }
    }
}

/// Persistent summary in narrow mode so the match count never scrolls out of view.
private struct MockResultsBar: View {
    let state: MockPreviewState

    var body: some View {
        HStack(spacing: 8) {
            switch state {
            case .result(let match, _, let outdated):
                if outdated {
                    ProgressView().controlSize(.small)
                    Text("Updating…").foregroundStyle(MockStyle.warning)
                } else {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(match > 0 ? MockStyle.success : .secondary)
                    Text(match == 0 ? "No matches" : "\(match.formatted()) matches").font(.callout.bold())
                }
                Spacer()
                Button { } label: { Text("View results ›") }
                    .buttonStyle(.link)
                    .disabled(match == 0 || outdated)
            case .invalid(let problems):
                Label("\(problems) conditions need a keyword", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(MockStyle.warning)
                Spacer()
            case .failure:
                Label("Preview failed", systemImage: "xmark.octagon.fill").font(.callout).foregroundStyle(.red)
                Spacer()
                Button("Try again") { }.buttonStyle(.link)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

// MARK: Saved filters

private struct MockSavedList: View {
    let sections: [MockSavedSection]
    var selected: String? = "BYU stadium, unedited"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Saved").font(.title3.bold())
                Spacer()
                Button { } label: { Image(systemName: "plus") }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Save current filter")
            }
            ForEach(sections) { section in
                VStack(alignment: .leading, spacing: 2) {
                    Label(section.title, systemImage: section.symbol)
                        .font(.caption.bold()).foregroundStyle(.secondary)
                        .padding(.bottom, 2)
                    ForEach(section.items) { s in
                        HStack(spacing: 6) {
                            Image(systemName: s.symbol).frame(width: 18).foregroundStyle(.secondary)
                            Text(s.name).font(.callout).lineLimit(1)
                            Spacer(minLength: 4)
                            Text(s.count.formatted()).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        }
                        .padding(.horizontal, 6).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6)
                            .fill(s.name == selected ? Color.accentColor.opacity(0.22) : .clear))
                    }
                }
            }
            Spacer(minLength: 0)
            Label("Counts updated 2 min ago", systemImage: "arrow.clockwise")
                .font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: Whole mode

private struct MockFiltersMode: View {
    let root: MockNode
    let sentence: String
    let exact: String
    let preview: MockPreviewState
    var showExact = false
    var savedSelection: String? = "BYU stadium, unedited"

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.width < 860
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    MockNavBar(selected: .filters, compact: compact)
                    Spacer()
                    if !compact {
                        Text("Previewing filters never modifies your Photos library.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                Divider()
                if compact { narrow } else { wide }
            }
        }
    }

    private var wide: some View {
        HStack(alignment: .top, spacing: 12) {
            MockSavedList(sections: MockData.savedSections, selected: savedSelection).frame(width: 200)
            editor
            VStack(spacing: 8) {
                MockPreviewPane(state: preview)
                albumAction
            }
            .frame(width: 310)
        }
        .padding(12)
    }

    private var narrow: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Menu("Saved filters") {
                    ForEach(MockData.savedSections) { sec in
                        Section(sec.title) { ForEach(sec.items) { Button($0.name) {} } }
                    }
                }
                .fixedSize()
                editor
            }
            .padding(12)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { MockResultsBar(state: preview) }
    }

    private var canAct: Bool {
        if case .result(let match, _, let outdated) = preview { return match > 0 && !outdated }
        return false
    }

    private var albumAction: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button { } label: { Label("Create Album in Photos…", systemImage: "rectangle.stack.badge.plus") }
                .disabled(!canAct)
            Text("You'll confirm first, and be told if an album with this name would be replaced.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var editor: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Filter").font(.title3.bold())
                MockNodeView(node: root)
                MockSummary(sentence: sentence, exact: exact, showExact: showExact).padding(.top, 4)
                HStack {
                    Button("Save…") { }
                    Button("Clear") { }
                }
                .controlSize(.small)
            }
            .padding(.trailing, 2)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

// MARK: Full results browser (opened from "Browse all" / "View results")

private struct MockResultsBrowser: View {
    let match: Int
    private let colors = (0..<48).map { Color(hue: Double($0 % 12) / 12, saturation: 0.35, brightness: 0.8) }
    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 8)]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { } label: { Label("Filter", systemImage: "chevron.left") }
                Text("\(match.formatted()) matches").font(.headline)
                Spacer()
                MockResultControls()
            }
            .padding(12)
            Divider()
            ScrollView {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { i, c in
                        MockTile(color: c, caption: i == 5 ? "BYU Football · Stadium · Tailgate" : nil)
                    }
                }
                .padding(12)
            }
            HStack {
                Text("Hover a photo to see its keywords. Click to enlarge.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button { } label: { Label("Create Album in Photos…", systemImage: "rectangle.stack.badge.plus") }
            }
            .padding(12)
            .background(.bar)
        }
    }
}

// MARK: Previews

private let wideSize = (width: 1000.0, height: 680.0)

#Preview("Valid, result", traits: .fixedLayout(width: wideSize.width, height: wideSize.height)) {
    MockFiltersMode(root: MockData.valid, sentence: MockData.validSentence, exact: MockData.validExact,
                    preview: .result(match: 412, total: 12_431, outdated: false), showExact: true)
}

#Preview("Editing, out of date", traits: .fixedLayout(width: wideSize.width, height: wideSize.height)) {
    MockFiltersMode(root: MockData.valid, sentence: MockData.validSentence, exact: MockData.validExact,
                    preview: .result(match: 412, total: 12_431, outdated: true))
}

#Preview("Invalid, two rows flagged", traits: .fixedLayout(width: wideSize.width, height: wideSize.height)) {
    MockFiltersMode(root: MockData.invalid, sentence: MockData.invalidSentence, exact: MockData.invalidExact,
                    preview: .invalid(problems: 2), savedSelection: nil)
}

#Preview("Zero matches", traits: .fixedLayout(width: wideSize.width, height: wideSize.height)) {
    MockFiltersMode(root: MockData.valid, sentence: MockData.validSentence, exact: MockData.validExact,
                    preview: .result(match: 0, total: 12_431, outdated: false))
}

#Preview("Failure", traits: .fixedLayout(width: wideSize.width, height: wideSize.height)) {
    MockFiltersMode(root: MockData.valid, sentence: MockData.validSentence, exact: MockData.validExact,
                    preview: .failure("Can't open the Photos database. Check the library path in the gear menu."))
}

#Preview("Narrow with results bar", traits: .fixedLayout(width: 620, height: 640)) {
    MockFiltersMode(root: MockData.valid, sentence: MockData.validSentence, exact: MockData.validExact,
                    preview: .result(match: 412, total: 12_431, outdated: false))
}

#Preview("Narrow, invalid", traits: .fixedLayout(width: 620, height: 640)) {
    MockFiltersMode(root: MockData.invalid, sentence: MockData.invalidSentence, exact: MockData.invalidExact,
                    preview: .invalid(problems: 2))
}

#Preview("Results browser", traits: .fixedLayout(width: wideSize.width, height: wideSize.height)) {
    MockResultsBrowser(match: 412)
}
#endif
