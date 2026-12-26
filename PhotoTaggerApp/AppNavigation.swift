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

    /// Only Tag and Filters are operational in this phase.
    var isAvailable: Bool { self == .tag || self == .filters }

    /// ⌘1…⌘n for available sections.
    var shortcut: KeyEquivalent? {
        switch self {
        case .tag: "1"
        case .filters: "2"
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

        if let key = item.shortcut {
            base.keyboardShortcut(key, modifiers: .command)
        } else {
            base
        }
    }
}
