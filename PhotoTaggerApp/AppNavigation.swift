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

struct AppBrandMark: View {
    let compact: Bool
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(palette.accent)
                    .frame(width: 26, height: 26)
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }
            if !compact {
                Text("Photo Tagger")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Photo Tagger")
    }
}

struct AppNavBar: View {
    @Binding var selection: AppSection
    let compact: Bool
    var reviewReadyCount = 0
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        HStack(spacing: 3) {
            ForEach(AppSection.visible) { item in
                button(for: item)
            }
        }
        .padding(4)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(palette.border, lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.06), radius: 4, x: 0, y: 1)
    }

    @ViewBuilder
    private func button(for item: AppSection) -> some View {
        let isSelected = item == selection
        Button {
            selection = item
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.symbol)
                    .imageScale(.small)
                if !compact || isSelected {
                    Text(item.title)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                if item == .review, reviewReadyCount > 0 {
                    FrameWorkCountBadge(count: reviewReadyCount, isEmphasized: isSelected, style: .amber)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(FrameWorkNavigationButtonStyle(isSelected: isSelected))
        .disabled(!item.isAvailable)
        .help(item.isAvailable ? item.title : "\(item.title): coming later")
        .accessibilityLabel(item.title)
        .accessibilityValue(accessibilityValue(for: item, isSelected: isSelected))
        .accessibilityHint("Switches to the \(item.title) workspace")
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
