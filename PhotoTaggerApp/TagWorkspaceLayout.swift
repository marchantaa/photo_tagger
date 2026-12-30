import SwiftUI

enum TagWorkspacePane: String, Equatable {
    case categoryRail
    case inspector

    var title: String { self == .categoryRail ? "Categories" : "Selection" }
    var accessibilityID: String { "tagDrawer.\(rawValue)" }
    var openingHelp: String { "Open the \(title) drawer" }
}

/// One owner coordinates the mutually exclusive Tag workspace presentations.
enum TagWorkspacePresentation: Equatable {
    case none
    case drawer(TagWorkspacePane)
    case newKeyword

    var drawerPane: TagWorkspacePane? {
        guard case let .drawer(pane) = self else { return nil }
        return pane
    }

    static func requestingDrawer(_ pane: TagWorkspacePane, while current: Self) -> Self {
        guard current != .newKeyword else { return .none }
        if case let .drawer(openPane) = current {
            return openPane == pane ? .none : .drawer(pane)
        }
        return .drawer(pane)
    }

    func afterNavigation(from oldSection: AppSection, to newSection: AppSection) -> Self {
        if oldSection == .tag && newSection != .tag && drawerPane != nil { return .none }
        return self
    }

    static func outsideDismissal(from current: Self) -> Self {
        guard current != .none else { return current }
        return .none
    }
}

/// A selection must be complete and current before a keyword can be applied.
enum SelectionReadState: Equatable {
    case refreshing, valid, invalid, incomplete
}

struct SelectionScopePresentation: Equatable {
    let state: SelectionReadState
    let count: Int

    var allowsTagging: Bool { state == .valid && count > 0 }

    var title: String {
        switch state {
        case .refreshing: "Refreshing selection"
        case .invalid: "Selection unavailable"
        case .incomplete: "Incomplete selection"
        case .valid: count > 0 ? "\(count) selected" : "No photos selected"
        }
    }
}

struct NewKeywordIntent: Equatable {
    private(set) var ids: Set<String>?
    private(set) var requiresConfirmation = false
    private(set) var submissionRejected = false

    init() {}

    static func validIDs(_ items: [SelectedItem], state: SelectionReadState) -> Set<String>? {
        guard state == .valid, !items.isEmpty else { return nil }
        let ids = Set(items.map(\.id))
        guard ids.count == items.count,
              ids.allSatisfy({ !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else { return nil }
        return ids
    }

    mutating func capture(_ items: [SelectedItem], state: SelectionReadState) {
        ids = Self.validIDs(items, state: state)
        requiresConfirmation = ids == nil
        submissionRejected = false
    }

    mutating func rejectSubmission() {
        requiresConfirmation = true
        submissionRejected = true
    }

    mutating func observe(_ items: [SelectedItem], state: SelectionReadState) {
        guard ids != nil, state != .refreshing else { return }
        if Self.validIDs(items, state: state) != ids {
            requiresConfirmation = true
            submissionRejected = false
        }
    }

    func matches(_ items: [SelectedItem], state: SelectionReadState) -> Bool {
        guard !requiresConfirmation, let ids, let current = Self.validIDs(items, state: state) else { return false }
        return ids == current
    }

    mutating func clear() {
        ids = nil
        requiresConfirmation = false
        submissionRejected = false
    }
}

nonisolated enum TagWorkspaceFocus: Hashable {
    case categoryAccess
    case inspectorAccess
    case drawerClose
    case dividerRail
    case dividerInspector
    case filterField
    case newKeywordTrigger
    case newKeywordField
}

enum DrawerFocusPolicy {
    static let focusWhenOpened: TagWorkspaceFocus = .drawerClose

    static func focusWhenClosed(
        previousDrawer: TagWorkspacePane,
        railInline: Bool,
        inspectorInline: Bool
    ) -> TagWorkspaceFocus? {
        if previousDrawer == .categoryRail && !railInline { return .categoryAccess }
        if !inspectorInline { return .inspectorAccess }
        return nil
    }
}

nonisolated enum KeywordDensity: Int, CaseIterable {
    case compact = 0
    case medium = 1
    case spacious = 2
}

nonisolated struct TagWorkspacePreferences: Equatable {
    static let railWidthKey = "tagWorkspace.railWidth"
    static let railVisibleKey = "tagWorkspace.railVisible"
    static let inspectorWidthKey = "tagWorkspace.inspectorWidth"
    static let inspectorVisibleKey = "tagWorkspace.inspectorVisible"
    static let densityKey = "buttonSize"
    static let previewHeightKey = "tagWorkspace.previewHeight"

    var railWidth: CGFloat = 210
    var railVisible = true
    var inspectorWidth: CGFloat = 288
    var inspectorVisible = true
    var density: KeywordDensity = .medium
    var previewHeight: CGFloat = 168

    init(
        railWidth: CGFloat = 210,
        railVisible: Bool = true,
        inspectorWidth: CGFloat = 288,
        inspectorVisible: Bool = true,
        density: KeywordDensity = .medium,
        previewHeight: CGFloat = 168
    ) {
        self.railWidth = railWidth
        self.railVisible = railVisible
        self.inspectorWidth = inspectorWidth
        self.inspectorVisible = inspectorVisible
        self.density = density
        self.previewHeight = previewHeight
    }

    init(defaults: UserDefaults) {
        railWidth = min(300, max(168, defaults.object(forKey: Self.railWidthKey) as? Double ?? 210))
        railVisible = defaults.object(forKey: Self.railVisibleKey) as? Bool ?? true
        inspectorWidth = min(380, max(240, defaults.object(forKey: Self.inspectorWidthKey) as? Double ?? 288))
        inspectorVisible = defaults.object(forKey: Self.inspectorVisibleKey) as? Bool ?? true
        density = KeywordDensity(rawValue: defaults.object(forKey: Self.densityKey) as? Int ?? KeywordDensity.medium.rawValue) ?? .medium
        previewHeight = min(240, max(110, defaults.object(forKey: Self.previewHeightKey) as? Double ?? 168))
    }

    func save(to defaults: UserDefaults) {
        defaults.set(Double(railWidth), forKey: Self.railWidthKey)
        defaults.set(railVisible, forKey: Self.railVisibleKey)
        defaults.set(Double(inspectorWidth), forKey: Self.inspectorWidthKey)
        defaults.set(inspectorVisible, forKey: Self.inspectorVisibleKey)
        defaults.set(density.rawValue, forKey: Self.densityKey)
        defaults.set(Double(previewHeight), forKey: Self.previewHeightKey)
    }

    mutating func reset() {
        self = TagWorkspacePreferences()
    }
}

nonisolated enum DrawerTapDisposition: Equatable {
    case keywordActivation
    case dismissDrawer
}

enum DrawerInteractionPolicy {
    static func backgroundTap(drawerIsOpen: Bool) -> DrawerTapDisposition {
        drawerIsOpen ? .dismissDrawer : .keywordActivation
    }

    static func allowsBackgroundActivation(drawerIsOpen: Bool) -> Bool {
        !drawerIsOpen
    }
}

struct TagWorkspaceEffectiveLayout: Equatable {
    static let centerMinimum: CGFloat = 360
    static let dividerWidth: CGFloat = 1

    let railInline: Bool
    let inspectorInline: Bool
    let drawerTier: Bool
    let centerWidth: CGFloat

    static func toggledDrawer(current: TagWorkspacePane?, requested: TagWorkspacePane) -> TagWorkspacePane? {
        current == requested ? nil : requested
    }

    static func resolve(availableWidth: CGFloat, preferences: TagWorkspacePreferences, outerInsets: CGFloat = 0) -> Self {
        let width = max(0, availableWidth - max(0, outerInsets))
        let divider = dividerWidth

        if width <= 700 {
            return Self(railInline: false, inspectorInline: false, drawerTier: true, centerWidth: width)
        }

        let railCanFit = preferences.railVisible
            && width >= preferences.railWidth + divider + centerMinimum
        let inspectorCanFit = preferences.inspectorVisible
            && width >= preferences.inspectorWidth + divider + centerMinimum
        let bothCanFit = railCanFit && inspectorCanFit
            && width >= preferences.railWidth + preferences.inspectorWidth + centerMinimum + 2 * divider

        let railInline = bothCanFit || (railCanFit && !inspectorCanFit)
        let inspectorInline = bothCanFit || inspectorCanFit
        let occupied = (railInline ? preferences.railWidth + divider : 0)
            + (inspectorInline ? preferences.inspectorWidth + divider : 0)
        return Self(
            railInline: railInline,
            inspectorInline: inspectorInline,
            drawerTier: false,
            centerWidth: max(centerMinimum, width - occupied)
        )
    }

    static func resizedWidth(
        pane: TagWorkspacePane,
        startWidth: CGFloat,
        signedDisplacement: CGFloat,
        availableWidth: CGFloat,
        otherInlineWidth: CGFloat?,
        outerInsets: CGFloat = 0
    ) -> CGFloat {
        let minWidth: CGFloat = pane == .categoryRail ? 168 : 240
        let preferredMaximum: CGFloat = pane == .categoryRail ? 300 : 380
        let usable = max(0, availableWidth - max(0, outerInsets))
        let otherOccupancy = otherInlineWidth ?? 0
        let feasibleMaximum = usable - otherOccupancy - centerMinimum - 2 * dividerWidth
        let maximum = min(preferredMaximum, max(minWidth, feasibleMaximum))
        let direction: CGFloat = pane == .categoryRail ? 1 : -1
        return min(maximum, max(minWidth, startWidth + direction * signedDisplacement))
    }
}

/// Accounting for the selected-photo thumbnail strip. Every selected asset is either represented
/// by a slot (a thumbnail or the approved placeholder) or counted in the overflow, so
/// `representedCount + overflowCount == selectedCount` always holds.
struct SelectionThumbnailAccounting: Equatable {
    static let visibleLimit = 4

    let selectedCount: Int
    let representedCount: Int
    let overflowCount: Int
    let placeholderCount: Int

    static func overflowBadgeText(for count: Int) -> String? {
        count > 0 ? "+\(count)" : nil
    }

    /// `slots` has one entry per leading selected item; nil is an unavailable thumbnail.
    init(selectedCount: Int, slotAvailability slots: [Bool]) {
        let total = max(0, selectedCount)
        let represented = min(total, Self.visibleLimit)
        let visible = (0..<represented).map { $0 < slots.count ? slots[$0] : false }
        self.selectedCount = total
        self.representedCount = represented
        self.overflowCount = total - represented
        self.placeholderCount = visible.filter { !$0 }.count
    }
}

extension Notification.Name {
    static let tagWorkspaceToggleRail = Notification.Name("PhotoTagger.tagWorkspace.toggleRail")
    static let tagWorkspaceToggleInspector = Notification.Name("PhotoTagger.tagWorkspace.toggleInspector")
    static let tagWorkspaceReset = Notification.Name("PhotoTagger.tagWorkspace.reset")
}

struct TagWorkspaceCommands: Commands {
    var body: some Commands {
        CommandGroup(after: .toolbar) {
            Button("Show/Hide Category Rail") {
                NotificationCenter.default.post(name: .tagWorkspaceToggleRail, object: nil)
            }
            Button("Show/Hide Selection Inspector") {
                NotificationCenter.default.post(name: .tagWorkspaceToggleInspector, object: nil)
            }
            Divider()
            Button("Reset Workspace Layout") {
                NotificationCenter.default.post(name: .tagWorkspaceReset, object: nil)
            }
        }
    }
}
