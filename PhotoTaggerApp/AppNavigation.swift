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

    /// Tag, Filters, Intelligence, Review Center, and Processing Dashboard are operational.
    var isAvailable: Bool {
        self == .tag || self == .filters || self == .intelligence || self == .review || self == .dashboard
    }

    /// ⌘1…⌘n for available sections.
    var shortcut: KeyEquivalent? {
        switch self {
        case .tag: "1"
        case .filters: "2"
        case .intelligence: "3"
        case .review: "4"
        case .dashboard: "5"
        default: nil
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
    let compact: Bool      // compact: only the selected item shows its label

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppSection.visible) { item in
                button(for: item)
            }
        }
    }

    @ViewBuilder
    private func button(for item: AppSection) -> some View {
        let isSelected = item == selection
        let base = Button {
            selection = item
        } label: {
            HStack(spacing: 5) {
                Image(systemName: item.symbol)
                if !compact || isSelected { Text(item.title) }
            }
            .font(.callout.weight(isSelected ? .semibold : .regular))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(isSelected ? Color.accentColor.opacity(0.22) : .clear))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!item.isAvailable)
        .opacity(item.isAvailable ? 1 : 0.45)
        .help(item.isAvailable ? item.title : "\(item.title): coming later")
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])

        // ⌘1/⌘2 live in the menu bar (`SectionCommands`), which works even when the
        // non-activating panel isn't the key window.
        base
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
