import SwiftUI

private enum SettingsSection: String, CaseIterable, Identifiable {
    case personalization = "Personalization"
    case signals = "Learned Signals"
    case aliases = "Keyword Aliases"
    case storage = "Storage & Reset"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .personalization: "slider.horizontal.3"
        case .signals: "chart.bar.xaxis"
        case .aliases: "arrow.triangle.branch"
        case .storage: "externaldrive"
        }
    }
}

struct SettingsView: View {
    let personalization: PersonalizationStore
    @Environment(\.frameWorkPalette) private var palette
    @State private var section: SettingsSection = .personalization
    @State private var confirmingReset = false
    @State private var removal: Removal?
    @State private var showingRemoval = false

    private enum Removal {
        case signal(String)
        case alias(String)

        var title: String {
            switch self {
            case .signal(let id): "Remove learned signal “\(id)”?"
            case .alias(let label): "Remove alias “\(label)”?"
            }
        }
    }

    var body: some View {
        GeometryReader { geometry in
            VStack(alignment: .leading, spacing: 12) {
                Text("Settings").font(.title2.bold())
                if geometry.size.width >= 720 {
                    HStack(alignment: .top, spacing: 16) {
                        sidebar.frame(width: 185)
                        Divider()
                        detail
                    }
                } else {
                    Picker("Settings section", selection: $section) {
                        ForEach(SettingsSection.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu)
                    detail
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .onAppear { personalization.loadIfNeeded() }
        .confirmationDialog("Reset learned signals and aliases?", isPresented: $confirmingReset) {
            Button("Reset All", role: .destructive) { personalization.reset() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all learned signals and custom aliases from Photo Tagger. Your Photos keywords and the personalization on/off setting are unchanged.")
        }
        .confirmationDialog(removal?.title ?? "Remove item?", isPresented: $showingRemoval) {
            Button("Remove", role: .destructive) {
                if let removal {
                    switch removal {
                    case .signal(let id): personalization.removeSignal(id: id)
                    case .alias(let label): personalization.removeAlias(rawLabel: label)
                    }
                }
                removal = nil
            }
            Button("Cancel", role: .cancel) { removal = nil }
        } message: {
            Text("This changes Photo Tagger's saved personalization only.")
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(SettingsSection.allCases) { item in
                Button {
                    section = item
                } label: {
                    Label(item.rawValue, systemImage: item.icon)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(section == item ? Color.accentColor.opacity(0.16) : .clear,
                                    in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                }
                .buttonStyle(.plain)
                .accessibilityValue(section == item ? "Selected" : "Not selected")
            }
            Spacer()
        }
    }

    private var detail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(section.rawValue).font(FrameWorkTypography.sectionTitle)
                if let error = personalization.lastError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.callout).foregroundStyle(.secondary)
                }
                switch section {
                case .personalization: personalizationControls
                case .signals: signals
                case .aliases: aliases
                case .storage: storage
                }
            }
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var personalizationControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Use learned signals and custom aliases", isOn: Binding(
                get: { personalization.isEnabled },
                set: { personalization.setEnabled($0) }
            ))
            .accessibilityIdentifier("personalizationToggle")
            Text("Review decisions can adjust proposal scores by 8 percentage points per net decision, up to a 20-point boost or 25-point penalty. Aliases map detected labels to existing Photos keywords.")
                .font(.callout).foregroundStyle(.secondary)
            Text("Turning this off pauses both features and keeps their saved data.")
                .font(.callout).foregroundStyle(.secondary)
            Button("Inspect learned signals") { section = .signals }
            Button("Inspect keyword aliases") { section = .aliases }
        }
    }

    private var signals: some View {
        VStack(alignment: .leading, spacing: 8) {
            if personalization.signals.isEmpty {
                Text("No signals learned yet. Applied Review decisions can create signals.")
                    .foregroundStyle(.secondary)
            }
            ForEach(personalization.signals) { signal in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top) {
                        Text("\(signal.rawLabel) → \(signal.keyword)").font(.callout.weight(.medium))
                        Spacer()
                        Button("Remove", role: .destructive) { removal = .signal(signal.id); showingRemoval = true }
                            .controlSize(.small)
                    }
                    Text(signal.explanation).font(.caption).foregroundStyle(.secondary)
                    SignalAdjustmentMeter(delta: signal.confidenceDelta)
                }
                .padding(10)
                .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            }
        }
    }

    private var aliases: some View {
        VStack(alignment: .leading, spacing: 8) {
            if personalization.aliases.isEmpty {
                Text("No custom aliases yet. Map an unmatched detection in Intelligence to teach an alias.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            ForEach(personalization.sortedAliases, id: \.rawLabel) { entry in
                HStack(alignment: .top) {
                    Text("\(entry.rawLabel) → \(entry.keyword)").font(.callout.weight(.medium))
                    Spacer()
                    Button("Remove", role: .destructive) { removal = .alias(entry.rawLabel); showingRemoval = true }
                        .controlSize(.small)
                }
                .padding(10)
                .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            }
        }
    }

    private var storage: some View {
        VStack(alignment: .leading, spacing: 14) {
            FrameWorkCard {
                VStack(alignment: .leading, spacing: 8) {
                    Label("App-Owned Storage", systemImage: "externaldrive")
                        .font(FrameWorkTypography.sectionTitle)
                    Label(personalization.storageDescription, systemImage: "doc.text")
                        .font(.callout)
                        .textSelection(.enabled)
                    Text("Personalization is stored by Photo Tagger separately from your Photos library.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Danger Zone · Reset Learned Signals")
                        .font(FrameWorkTypography.sectionTitle)
                        .foregroundStyle(palette.destructive)
                    Text("Remove \(personalization.signals.count) learned signals and \(personalization.aliases.count) custom aliases. Your Photos library and existing keywords are never affected.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 12)
                Button("Reset All…", role: .destructive) { confirmingReset = true }
                    .buttonStyle(FrameWorkButtonStyle(role: .destructive))
                    .disabled(personalization.signals.isEmpty && personalization.aliases.isEmpty)
                    .accessibilityIdentifier("personalizationResetButton")
            }
            .padding(FrameWorkSpacing.large)
            .background(palette.destructiveSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(palette.destructive.opacity(0.42), lineWidth: 1)
            }
        }
    }
}

private struct SignalAdjustmentMeter: View {
    let delta: Double

    private var percentage: Int { Int((delta * 100).rounded()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            GeometryReader { geometry in
                let half = geometry.size.width / 2
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.15)).frame(height: 6)
                    Capsule()
                        .fill(delta < 0 ? Color.orange : Color.accentColor)
                        .frame(width: half * min(1, abs(delta) / 0.25), height: 6)
                        .offset(x: delta < 0 ? half * (1 - min(1, abs(delta) / 0.25)) : half)
                    Rectangle().fill(Color.secondary).frame(width: 1, height: 10).offset(x: half)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 12)
            Text(percentage > 0 ? "+\(percentage) points" : "\(percentage) points")
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Proposal score adjustment")
        .accessibilityValue("\(percentage) percentage points")
    }
}
