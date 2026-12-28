import SwiftUI

// MARK: - Navigation ----------------------------------------------------------
// Top-level sections. All six are modelled now so later phases only flip `isAvailable`.
// Release builds show available sections only; Debug builds also show the rest, dimmed.

enum AppSection: CaseIterable, Identifiable {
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

    /// All six top-level sections are now operational.
    var isAvailable: Bool { true }

    /// ⌘1…⌘n for available sections.
    var shortcut: KeyEquivalent? {
        switch self {
        case .tag: "1"
        case .filters: "2"
        case .intelligence: "3"
        case .review: "4"
        case .dashboard: "5"
        case .settings: "6"
        }
    }

    /// Sections shown in the navigation bar for this build configuration.
    static var visible: [AppSection] {
        #if DEBUG
        return allCases
        #else
        return allCases.filter(\.isAvailable)
        #endif
    }
}

struct AppNavBar: View {
    @Binding var selection: AppSection
    let compact: Bool
    var reviewReadyCount = 0

    var body: some View {
        HStack(spacing: FrameWorkSpacing.xSmall) {
            ForEach(AppSection.visible) { item in
                button(for: item)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Workspaces")
    }

    @ViewBuilder
    private func button(for item: AppSection) -> some View {
        let isSelected = item == selection
        Button {
            selection = item
        } label: {
            HStack(spacing: FrameWorkSpacing.small) {
                Image(systemName: item.symbol)
                if !compact || isSelected {
                    Text(item.title)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                if item == .review, reviewReadyCount > 0 {
                    FrameWorkCountBadge(count: reviewReadyCount, isEmphasized: isSelected)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        }
        .buttonStyle(FrameWorkNavigationButtonStyle(isSelected: isSelected))
        .disabled(!item.isAvailable)
        .help(item.isAvailable ? item.title : "\(item.title): coming later")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.title)
        .accessibilityValue(accessibilityValue(for: item, isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("workspaceNavigation.\(item.title)")
    }

    private func accessibilityValue(for item: AppSection, isSelected: Bool) -> String {
        let reviewStatus = item == .review && reviewReadyCount > 0
            ? "\(reviewReadyCount) items ready to apply"
            : nil
        let selectionStatus = isSelected ? "Selected" : nil
        return [selectionStatus, reviewStatus].compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - Menu bar ------------------------------------------------------------

extension Notification.Name {
    /// Posted by the menu bar; `object` is the `AppSection` to show.
    static let showSection = Notification.Name("PhotoTagger.showSection")
}

/// "Go" menu with ⌘1/⌘2. Menu shortcuts work whether or not the panel is the key window.
struct SectionCommands: Commands {
    var body: some Commands {
        CommandMenu("Go") {
            ForEach(AppSection.allCases.filter(\.isAvailable)) { item in
                if let key = item.shortcut {
                    Button(item.title) {
                        NotificationCenter.default.post(name: .showSection, object: item)
                    }
                    .keyboardShortcut(key, modifiers: .command)
                }
            }
        }
    }
}
