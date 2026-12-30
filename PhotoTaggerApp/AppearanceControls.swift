import SwiftUI

struct AppAppearanceSelector: View {
    @ObservedObject var store: AppAppearanceStore
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        Menu {
            Picker(selection: Binding(
                get: { store.preference },
                set: { store.select($0) }
            )) {
                ForEach(AppAppearancePreference.allCases) { preference in
                    Text(preference.title)
                        .tag(preference)
                }
            } label: {
                Text("Appearance")
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: FrameWorkSpacing.small) {
                Image(systemName: store.preference.symbol)
                    .imageScale(.medium)
                Text(store.preference.title)
                    .font(FrameWorkTypography.secondary.weight(.medium))
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
            }
            .foregroundStyle(palette.textPrimary)
            .padding(.horizontal, FrameWorkSpacing.medium)
            .padding(.vertical, FrameWorkSpacing.small)
            .background(palette.control, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(palette.border, lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        }
        .menuStyle(.borderlessButton)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Appearance: \(String(localized: store.preference.title))")
        .accessibilityIdentifier("appearanceToolbarMenu")
        .help("Application appearance: \(String(localized: store.preference.title))")
    }

}

struct AppAppearanceCommands: Commands {
    @ObservedObject var store: AppAppearanceStore

    var body: some Commands {
        // Exactly one "Appearance" submenu in the View menu, holding the three direct choices.
        CommandGroup(after: .toolbar) {
            Menu("Appearance") {
                Picker(selection: Binding(
                    get: { store.preference },
                    set: { store.select($0) }
                )) {
                    ForEach(AppAppearancePreference.allCases) { preference in
                        Text(preference.title)
                            .tag(preference)
                    }
                } label: {
                    Text("Appearance")
                }
                .pickerStyle(.inline)
            }
        }
    }
}

struct LibraryStatusSummary: View {
    @ObservedObject var model: TaggerModel
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        Group {
            if let library = model.library {
                FrameWorkStatusIndicator(
                    title: "\(library.counts.count.formatted()) keywords",
                    kind: .success
                )
                .accessibilityLabel("Photos library: \(library.counts.count.formatted()) keywords")
                .help("Photos library connected: \(library.counts.count.formatted()) keywords")
            } else if model.hasAttemptedLibraryRead {
                FrameWorkStatusIndicator(title: "Library unavailable", kind: .warning)
                    .accessibilityLabel("Photos library unavailable")
                    .help(model.libraryReadError ?? "The Photos library could not be read.")
            } else {
                FrameWorkStatusIndicator(title: "Reading library", kind: .neutral)
                    .accessibilityLabel("Reading Photos library")
                    .help("Reading the Photos library keyword list.")
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background(palette.surface, in: Capsule())
        .overlay {
            Capsule().strokeBorder(palette.border, lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 1)
    }
}

struct FrameWorkToolbarBackground: View {
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        palette.toolbar
    }
}
