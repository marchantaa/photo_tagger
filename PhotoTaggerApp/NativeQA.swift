import AppKit
import Foundation
import Observation
import SwiftUI

/// Explicit native QA launch and persistence boundaries. Only compiled into Debug builds.
#if DEBUG
nonisolated struct NativeQALaunch {
    static let flag = "-nativeTagQA"
    static let fixtureFlag = "-qaFixture"
    static let outcomeFlag = "-qaOutcome"
    static let defaultsSuite = "PhotoTagger.NativeQA"
    static let indicator = "ISOLATED NATIVE QA"
    static let current = NativeQALaunch(arguments: ProcessInfo.processInfo.arguments)

    let isEnabled: Bool
    let fixture: NativeQAFixtureKind
    let outcome: NativeQASimulatedOutcome

    init(arguments: [String]) {
        func value(after flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag),
                  arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }
        isEnabled = arguments.contains(Self.flag)
        fixture = value(after: Self.fixtureFlag).flatMap(NativeQAFixtureKind.init(rawValue:)) ?? .sixMixed
        outcome = value(after: Self.outcomeFlag).flatMap(NativeQASimulatedOutcome.init(rawValue:)) ?? .accepted
    }
}
#endif

enum AppIsolationMode {
    static var isEnabled: Bool {
        if UITestLaunch.current.isEnabled { return true }
        #if DEBUG
        return NativeQALaunch.current.isEnabled
        #else
        return false
        #endif
    }

    static var preferences: UserDefaults {
        #if DEBUG
        if NativeQALaunch.current.isEnabled {
            return UserDefaults(suiteName: NativeQALaunch.defaultsSuite) ?? UserDefaults()
        }
        #endif
        return .standard
    }
}

#if DEBUG
nonisolated enum NativeQAFixtureKind: String, CaseIterable, Identifiable, Sendable {
    case none
    case oneApplied
    case sixApplied
    case sixMixed
    case sixPartial
    case sixUnapplied
    case thumbnailsUnavailable
    case representative139

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: "0 selected"
        case .oneApplied: "1 selected · applied"
        case .sixApplied: "6 selected · applied"
        case .sixMixed: "6 selected · mixed thumbnails"
        case .sixPartial: "6 selected · partial keywords"
        case .sixUnapplied: "6 selected · unapplied"
        case .thumbnailsUnavailable: "6 selected · no thumbnails"
        case .representative139: "139 keywords"
        }
    }

    var selectedItems: [SelectedItem] {
        if self == .none { return [] }
        let count = self == .oneApplied ? 1 : (self == .representative139 ? 1 : 6)
        return (1...count).map { index in
            let base: [String]
            switch self {
            case .oneApplied, .sixApplied:
                base = ["People - Synthetic Portrait", "Places - Example Park", "Long Synthetic Keyword Name for Wrapping"]
            case .sixPartial:
                base = index <= 3 ? ["People - Synthetic Portrait", "Places - Example Park"] : ["People - Synthetic Portrait"]
            case .sixUnapplied, .thumbnailsUnavailable, .sixMixed, .none, .representative139:
                base = []
            }
            return SelectedItem(id: "SYNTHETIC-ASSET-\(index)", keywords: base)
        }
    }

    var keywordNames: [String] {
        let base = [
            "People - Synthetic Portrait",
            "Places - Example Park",
            "Events - Sample Gathering",
            "Nature - Fictional Meadow",
            "Objects - Studio Camera",
            "Long Synthetic Keyword Name for Wrapping",
            "Very Long Synthetic Category Name - Keyword Label to Exercise Two Line Tile Containment",
            "Recent - Example Keyword",
            "Unapplied Synthetic Keyword"
        ]
        guard self == .representative139 else { return base }
        return base + (1...130).map { index in
            let categories = ["Architecture", "Botany", "Geology", "Inventions", "Weather"]
            return "\(categories[(index - 1) % categories.count]) - Synthetic Collection Item \(String(format: "%03d", index))"
        }
    }

    var availableThumbnailIndexes: Set<Int> {
        switch self {
        case .none: []
        case .sixMixed: [1, 3, 5]
        case .thumbnailsUnavailable: []
        default: Set(selectedItems.indices)
        }
    }

    var librarySnapshot: LibrarySnapshot {
        var counts: [String: Int] = [:]
        for keyword in keywordNames { counts[keyword] = max(1, selectedItems.filter { $0.keywords.contains(keyword) }.count) }
        return LibrarySnapshot(counts: counts, onlyCounts: [:])
    }
}

nonisolated enum NativeQASimulatedOutcome: String, CaseIterable, Identifiable, Sendable {
    case accepted
    case rejected
    var id: String { rawValue }
}

nonisolated struct NativeQAWriteEvent: Codable, Equatable, Sendable {
    let sequence: Int
    let timestamp: String
    let phase: String
    let operation: String
    let assetIDs: [String]
    let keyword: String
    let simulatedOutcome: String
}

/// JSONL recorder under the user's temporary directory. It never reads or writes app preferences.
final class NativeQAWriteRecorder {
    let fileURL: URL
    private(set) var events: [NativeQAWriteEvent] = []

    init(fileURL: URL = FileManager.default.temporaryDirectory
        .appendingPathComponent("PhotoTagger-NativeQA", isDirectory: true)
        .appendingPathComponent("keyword-write-events.jsonl")) throws {
        self.fileURL = fileURL
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            let data = try Data(contentsOf: fileURL)
            events = try data.split(separator: 0x0A).map { try JSONDecoder().decode(NativeQAWriteEvent.self, from: Data($0)) }
        } else {
            guard FileManager.default.createFile(atPath: fileURL.path, contents: Data()) else {
                throw CocoaError(.fileWriteUnknown)
            }
        }
    }

    func reset() throws {
        events = []
        try Data().write(to: fileURL, options: .atomic)
    }

    func record(operation: String, assetIDs: [String], keyword: String, outcome: NativeQASimulatedOutcome) throws {
        let timestamp = Date.now.formatted(.iso8601)
        let results = [
            NativeQAWriteEvent(sequence: events.count + 1, timestamp: timestamp, phase: "attempted",
                               operation: operation, assetIDs: assetIDs, keyword: keyword,
                               simulatedOutcome: outcome.rawValue),
            NativeQAWriteEvent(sequence: events.count + 2, timestamp: timestamp,
                               phase: outcome == .accepted ? "accepted" : "rejected",
                               operation: operation, assetIDs: assetIDs, keyword: keyword,
                               simulatedOutcome: outcome.rawValue)
        ]
        let encoded = try results.map { try JSONEncoder().encode($0) + Data([0x0A]) }
        let handle = try FileHandle(forWritingTo: fileURL)
        try handle.seekToEnd()
        for line in encoded { try handle.write(contentsOf: line) }
        try handle.close()
        events.append(contentsOf: results)
    }
}
#endif

#if DEBUG
// MARK: - Workspace width controls (Debug + explicit native QA only) --------------------------

/// Pure planning for deterministic workspace-width QA. It never touches the layout algorithm.
nonisolated enum NativeQAWidthPlanner {
    static let presets: [Int] = [
        600, 699, 700, 701, 740, 741, 809,
        859, 860, 861, 900, 960, 961, 962,
        1041, 1042, 1139, 1140, 1141,
        1280, 1440, 1920
    ]
    static let acceptedRange = 1...10_000

    enum Limit: Equatable {
        case windowMinimum(CGFloat)
        case displayMaximum(CGFloat)

        var reason: String {
            switch self {
            case .windowMinimum(let w): "window minimum content width is \(Int(w)) pt"
            case .displayMaximum(let w): "display visible width limits the window to \(Int(w)) pt"
            }
        }
    }

    struct Plan: Equatable {
        let requested: CGFloat
        /// Window content width to apply (workspace width plus any horizontal chrome).
        let targetContentWidth: CGFloat
        /// The workspace width the plan can reach given the limits.
        let reachableWorkspaceWidth: CGFloat
        let limit: Limit?
    }

    /// Accepts only plain whole numbers inside the accepted range.
    static func parse(_ text: String) -> Int? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.allSatisfy(\.isASCII), trimmed.allSatisfy(\.isNumber),
              let value = Int(trimmed), acceptedRange.contains(value) else { return nil }
        return value
    }

    /// `chrome` is window content width minus measured workspace width (usually 0).
    static func plan(requested: Int, chrome: CGFloat, minContentWidth: CGFloat, maxContentWidth: CGFloat) -> Plan {
        let wanted = CGFloat(requested) + chrome
        if wanted < minContentWidth {
            return Plan(requested: CGFloat(requested), targetContentWidth: minContentWidth,
                        reachableWorkspaceWidth: minContentWidth - chrome, limit: .windowMinimum(minContentWidth))
        }
        if wanted > maxContentWidth {
            return Plan(requested: CGFloat(requested), targetContentWidth: maxContentWidth,
                        reachableWorkspaceWidth: maxContentWidth - chrome, limit: .displayMaximum(maxContentWidth))
        }
        return Plan(requested: CGFloat(requested), targetContentWidth: wanted,
                    reachableWorkspaceWidth: CGFloat(requested), limit: nil)
    }

    /// Distinguishes requested from achieved width; tolerance absorbs sub-point rounding only.
    static func isAchieved(requested: CGFloat, measured: CGFloat, tolerance: CGFloat = 0.5) -> Bool {
        abs(requested - measured) <= tolerance
    }
}

/// Read-only record of what the real Tag workspace measured. The workspace reports into this;
/// nothing here feeds back into layout, preferences, or the production algorithm.
@MainActor
@Observable
final class NativeQALayoutProbe {
    static let shared = NativeQALayoutProbe()

    private(set) var workspaceWidth: CGFloat = 0
    private(set) var railWidth: CGFloat = 0
    private(set) var centerWidth: CGFloat = 0
    private(set) var inspectorWidth: CGFloat = 0
    private(set) var railInline = false
    private(set) var inspectorInline = false
    private(set) var drawerTier = false
    var lastRequest: NativeQAWidthPlanner.Plan?
    var message: String?
    @ObservationIgnored weak var mainWindow: NSWindow?

    func reportWorkspace(width: CGFloat, layout: TagWorkspaceEffectiveLayout) {
        workspaceWidth = width
        railInline = layout.railInline
        inspectorInline = layout.inspectorInline
        drawerTier = layout.drawerTier
        if !layout.railInline { railWidth = 0 }
        if !layout.inspectorInline { inspectorWidth = 0 }
    }

    func reportPane(_ pane: Pane, width: CGFloat) {
        switch pane {
        case .rail: railWidth = width
        case .center: centerWidth = width
        case .inspector: inspectorWidth = width
        }
    }

    func workspaceDisappeared() {
        workspaceWidth = 0; railWidth = 0; centerWidth = 0; inspectorWidth = 0
    }

    enum Pane { case rail, center, inspector }

    /// Resizes the real main window so the real workspace reaches `requested` where the OS allows.
    func apply(requested: Int) {
        guard let window = mainWindow, let content = window.contentView else {
            message = "Main window unavailable."; return
        }
        guard workspaceWidth > 0 else {
            message = "Open the Tag workspace first; no workspace width is being measured."; return
        }
        let chrome = content.bounds.width - workspaceWidth
        let minContent = window.contentRect(forFrameRect: NSRect(origin: .zero, size: window.minSize)).width
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame
        let maxContent = visible.map { window.contentRect(forFrameRect: NSRect(x: 0, y: 0, width: $0.width, height: 100)).width }
            ?? CGFloat.greatestFiniteMagnitude
        let plan = NativeQAWidthPlanner.plan(requested: requested, chrome: chrome,
                                             minContentWidth: minContent, maxContentWidth: maxContent)
        var frame = window.frameRect(forContentRect: NSRect(x: 0, y: 0, width: plan.targetContentWidth, height: content.bounds.height))
        frame.origin = CGPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
        if let visible, frame.maxX > visible.maxX { frame.origin.x = max(visible.minX, visible.maxX - frame.width) }
        lastRequest = plan
        message = plan.limit.map { "Requested \(requested) pt is limited: \($0.reason)." }
        window.setFrame(frame, display: true)
    }
}

extension View {
    /// Debug QA only: reports a pane's measured width without affecting layout.
    func nativeQAMeasure(_ pane: NativeQALayoutProbe.Pane) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
            guard NativeQALaunch.current.isEnabled else { return }
            NativeQALayoutProbe.shared.reportPane(pane, width: width)
        }
    }
}

@MainActor
struct NativeQAControlsView: SwiftUI.View {
    @ObservedObject var model: TaggerModel
    private let probe = NativeQALayoutProbe.shared
    @State private var widthText = "960"

    private func status(inline: Bool) -> String { inline ? "inline" : "drawer" }
    private func points(_ value: CGFloat) -> String { String(format: "%.1f pt", value) }

    var body: some SwiftUI.View {
        SwiftUI.ScrollView {
            SwiftUI.VStack(alignment: .leading, spacing: 12) {
                SwiftUI.Label(NativeQALaunch.indicator, systemImage: "checkmark.shield.fill")
                    .font(.headline)
                    .foregroundStyle(.orange)
                SwiftUI.Text("Synthetic Tag fixture")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                SwiftUI.Picker("Fixture", selection: Binding(
                    get: { model.nativeQAFixture },
                    set: { model.selectNativeQAFixture($0) }
                )) {
                    ForEach(NativeQAFixtureKind.allCases) { fixture in
                        Text(fixture.title).tag(fixture)
                    }
                }
                .labelsHidden()
                .accessibilityIdentifier("nativeQA.fixturePicker")
                Button("Reset attempted-write recorder") {
                    model.resetNativeQARecorder()
                }
                .disabled(!model.nativeQAReady)
                Text(model.nativeQARecorderPath)
                    .font(.system(size: 10, design: .monospaced))
                    .textSelection(.enabled)
                    .accessibilityIdentifier("nativeQA.recorderPath")
                if let error = model.nativeQAError {
                    Text("QA initialization error: \(error)")
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Divider()
                widthControls
            }
            .padding(16)
            .frame(width: 348, alignment: .leading)
        }
    }

    private var widthControls: some SwiftUI.View {
        SwiftUI.VStack(alignment: .leading, spacing: 8) {
            Text("Workspace content width (pt)").font(.caption).foregroundStyle(.secondary)
            HStack {
                TextField("Width", text: $widthText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 90)
                    .accessibilityIdentifier("nativeQA.widthField")
                    .onSubmit(applyTyped)
                Button("Apply", action: applyTyped)
                    .accessibilityIdentifier("nativeQA.widthApply")
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 4)], alignment: .leading, spacing: 4) {
                ForEach(NativeQAWidthPlanner.presets, id: \.self) { preset in
                    Button("\(preset)") {
                        widthText = "\(preset)"
                        probe.apply(requested: preset)
                    }
                    .accessibilityIdentifier("nativeQA.widthPreset.\(preset)")
                }
            }
            .controlSize(.small)
            readout
        }
    }

    private var readout: some SwiftUI.View {
        SwiftUI.VStack(alignment: .leading, spacing: 3) {
            if let request = probe.lastRequest {
                let achieved = NativeQAWidthPlanner.isAchieved(requested: request.requested, measured: probe.workspaceWidth)
                Text("Requested: \(points(request.requested))")
                Text("Measured:  \(points(probe.workspaceWidth))  \(achieved ? "(achieved)" : "(NOT equal to request)")")
                    .foregroundStyle(achieved ? Color.green : Color.orange)
            } else {
                Text("Requested: —")
                Text("Measured:  \(points(probe.workspaceWidth))")
            }
            if let message = probe.message {
                Text(message).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            Text("Rail:       \(status(inline: probe.railInline)) \(probe.railInline ? points(probe.railWidth) : "")")
            Text("Center:     \(points(probe.centerWidth))")
            Text("Inspector:  \(status(inline: probe.inspectorInline)) \(probe.inspectorInline ? points(probe.inspectorWidth) : "")")
            Text("Tier:       \(probe.drawerTier ? "drawer (≤ 700 pt)" : "inline")")
        }
        .font(.system(size: 11, design: .monospaced))
        .textSelection(.enabled)
        .accessibilityIdentifier("nativeQA.widthReadout")
    }

    private func applyTyped() {
        guard let value = NativeQAWidthPlanner.parse(widthText) else {
            probe.message = "Enter a whole number between \(NativeQAWidthPlanner.acceptedRange.lowerBound) and \(NativeQAWidthPlanner.acceptedRange.upperBound)."
            return
        }
        probe.apply(requested: value)
    }
}

extension Notification.Name {
    static let nativeQAShowControls = Notification.Name("PhotoTagger.nativeQA.showControls")
}

/// Window-menu command that reopens the single QA utility window. Present only in native QA mode.
struct NativeQACommands: Commands {
    var body: some Commands {
        CommandGroup(after: .windowArrangement) {
            if NativeQALaunch.current.isEnabled {
                Button("Show Isolated QA Controls") {
                    NotificationCenter.default.post(name: .nativeQAShowControls, object: nil)
                }
                .keyboardShortcut("q", modifiers: [.command, .option, .control])
            }
        }
    }
}
#endif
