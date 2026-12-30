import SwiftUI

private enum SettingsSection: String, CaseIterable, Identifiable {
    case personalization = "Personalization"
    case aliases = "Custom Aliases"
    case signals = "Learned Signals"
    case storage = "Storage & Reset"

    var id: String { rawValue }
}

struct SettingsView: View {
    let personalization: PersonalizationStore
    @Environment(\.frameWorkPalette) private var palette
    @State private var section: SettingsSection = .personalization
    @State private var confirmingReset = false
    @State private var removal: Removal?
    @State private var showingRemoval = false
    @State private var aliasesExpanded = false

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
            ScrollViewReader { proxy in
                if geometry.size.width >= 720 {
                    HStack(spacing: 0) {
                        sidebar(scrollProxy: proxy)
                            .frame(width: 215)
                        Divider()
                        detail(scrollProxy: proxy)
                    }
                } else {
                    VStack(spacing: 0) {
                        HStack {
                            Picker("Settings section", selection: $section) {
                                ForEach(SettingsSection.allCases) { Text($0.rawValue).tag($0) }
                            }
                            .pickerStyle(.menu)
                            .onChange(of: section) { _, target in
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    proxy.scrollTo(target, anchor: .top)
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, FrameWorkSpacing.large)
                        .padding(.vertical, FrameWorkSpacing.small)
                        Divider()
                        detail(scrollProxy: proxy)
                    }
                }
            }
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

    private func dotColor(for item: SettingsSection) -> Color {
        switch item {
        case .personalization: palette.accent
        case .aliases: palette.success
        case .signals: Color(red: 0.28, green: 0.65, blue: 0.72)
        case .storage: palette.destructive
        }
    }

    private func count(for item: SettingsSection) -> Int? {
        switch item {
        case .aliases: personalization.aliases.count
        case .signals: personalization.signals.count
        default: nil
        }
    }

    private func sidebar(scrollProxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: FrameWorkSpacing.medium) {
            VStack(alignment: .leading, spacing: 4) {
                Text("PREFERENCES")
                    .font(.system(size: 10.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(palette.textTertiary)
                    .padding(.horizontal, 10)
                    .padding(.bottom, 4)

                ForEach(SettingsSection.allCases) { item in
                    let isSelected = section == item
                    Button {
                        section = item
                        if item == .aliases { aliasesExpanded = true }
                        withAnimation(.easeInOut(duration: 0.2)) {
                            scrollProxy.scrollTo(item, anchor: .top)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(dotColor(for: item))
                                .frame(width: 7, height: 7)
                            Text(item.rawValue)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .foregroundStyle(isSelected ? palette.accentText : palette.textPrimary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            if let itemCount = count(for: item) {
                                FrameWorkCountBadge(count: itemCount, isEmphasized: isSelected)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            isSelected ? palette.selected : .clear,
                            in: RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                                .strokeBorder(isSelected ? palette.accent.opacity(0.42) : .clear, lineWidth: 1)
                        }
                        .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(isSelected ? "Selected" : "Not selected")
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                Text("App-Owned Storage")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Text("Saved separately from your Photos library in Personalization.json.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(palette.border, lineWidth: 1)
            }
            .help(personalization.storageDescription)
        }
        .padding(12)
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .background(palette.sidebar)
    }

    private func detail(scrollProxy _: ScrollViewProxy) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Settings")
                        .font(.title2.bold())
                        .foregroundStyle(palette.textPrimary)
                    Text("App-owned preferences and personalization stored separately from Photos (Personalization.json).")
                        .font(FrameWorkTypography.secondary)
                        .foregroundStyle(palette.textSecondary)
                }
                .padding(.bottom, 2)

                if let error = personalization.lastError {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(palette.warning)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.warningSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
                        .overlay {
                            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                                .strokeBorder(palette.warning.opacity(0.35), lineWidth: 1)
                        }
                }

                personalizationCard
                    .id(SettingsSection.personalization)

                aliasesCard
                    .id(SettingsSection.aliases)

                signalsCard
                    .id(SettingsSection.signals)

                dangerZoneCard
                    .id(SettingsSection.storage)
            }
            .frame(maxWidth: 1080, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var personalizationCard: some View {
        FrameWorkCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Learn from Review Center decisions & custom aliases")
                            .font(FrameWorkTypography.sectionTitle)
                            .foregroundStyle(palette.textPrimary)
                        Text("When enabled, accepted/rejected Review decisions gently boost or penalize future proposals, and custom aliases map raw Vision/OCR labels to your existing Photos keywords. Disabling pauses both without deleting them.")
                            .font(FrameWorkTypography.secondary)
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 12)
                    Toggle("Use learned signals and custom aliases", isOn: Binding(
                        get: { personalization.isEnabled },
                        set: { personalization.setEnabled($0) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(palette.accent)
                    .accessibilityLabel("Use learned signals and custom aliases")
                    .accessibilityIdentifier("personalizationToggle")
                }

                HStack(spacing: 12) {
                    policyMetricBox(
                        title: "ACCEPTED DECISION BOOST",
                        value: "+8% each · max +20%",
                        accent: palette.success,
                        status: personalization.isEnabled ? "Active" : "Paused",
                        statusColor: personalization.isEnabled ? palette.success : palette.textSecondary,
                        statusBackground: personalization.isEnabled ? palette.successSurface : palette.control
                    )
                    policyMetricBox(
                        title: "REJECTED DECISION PENALTY",
                        value: "−8% each · max −25%",
                        accent: palette.warning,
                        status: personalization.isEnabled ? "Active" : "Paused",
                        statusColor: personalization.isEnabled ? palette.warning : palette.textSecondary,
                        statusBackground: personalization.isEnabled ? palette.warningSurface : palette.control
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func policyMetricBox(
        title: String,
        value: String,
        accent: Color,
        status: String,
        statusColor: Color,
        statusBackground: Color
    ) -> some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.4)
                    .foregroundStyle(palette.textTertiary)
                Text(value)
                    .font(.system(size: 13.5, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(accent)
            }
            Spacer(minLength: 8)
            Text(status)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(statusColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(statusBackground, in: Capsule())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(palette.border.opacity(0.8), lineWidth: 1)
        }
    }

    private var aliasesCard: some View {
        FrameWorkCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("Custom Keyword Aliases")
                        .font(FrameWorkTypography.sectionTitle)
                        .foregroundStyle(palette.textPrimary)
                    FrameWorkCountBadge(count: personalization.aliases.count, isEmphasized: false)
                    Spacer()
                    if !personalization.aliases.isEmpty {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                aliasesExpanded.toggle()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(aliasesExpanded ? "Hide" : "Show \(personalization.aliases.count)")
                                    .font(.system(size: 11.5, weight: .semibold))
                                Image(systemName: aliasesExpanded ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundStyle(palette.accentText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(palette.control, in: RoundedRectangle(cornerRadius: 6))
                            .overlay {
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(palette.border, lineWidth: 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(aliasesExpanded ? "Collapse custom keyword aliases" : "Expand custom keyword aliases")
                        .accessibilityIdentifier("settingsAliasesDisclosureButton")
                    }
                }

                if personalization.aliases.isEmpty {
                    Text("No custom aliases yet. Map an unmatched detection in Intelligence to teach an alias.")
                        .font(FrameWorkTypography.secondary)
                        .foregroundStyle(palette.textSecondary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                        .overlay {
                            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                                .strokeBorder(palette.border.opacity(0.7), lineWidth: 1)
                        }
                } else if !aliasesExpanded {
                    Text("Raw Vision/OCR labels mapped to your existing Photos keywords. Expand to view or remove aliases.")
                        .font(FrameWorkTypography.secondary)
                        .foregroundStyle(palette.textSecondary)
                } else {
                    VStack(spacing: 8) {
                        ForEach(personalization.sortedAliases, id: \.rawLabel) { entry in
                            HStack(spacing: 10) {
                                Text("\"\(entry.rawLabel)\"")
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(palette.textPrimary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 5))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 5)
                                            .strokeBorder(palette.border, lineWidth: 1)
                                    }
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(palette.textTertiary)
                                Text(entry.keyword)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(palette.accentText)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(palette.selected, in: Capsule())
                                    .overlay {
                                        Capsule().strokeBorder(palette.accent.opacity(0.3), lineWidth: 1)
                                    }
                                Spacer()
                                deleteIconButton(accessibilityLabel: "Remove alias \(entry.rawLabel)") {
                                    removal = .alias(entry.rawLabel)
                                    showingRemoval = true
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                            .overlay {
                                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                                    .strokeBorder(palette.border.opacity(0.8), lineWidth: 1)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var signalsCard: some View {
        FrameWorkCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("Learned Signals")
                        .font(FrameWorkTypography.sectionTitle)
                        .foregroundStyle(palette.textPrimary)
                    FrameWorkCountBadge(count: personalization.signals.count, isEmphasized: false)
                    Spacer()
                    Text("Meter scaled to +20% boost / −25% penalty")
                        .font(FrameWorkTypography.caption)
                        .foregroundStyle(palette.textTertiary)
                }

                if personalization.signals.isEmpty {
                    Text("No signals learned yet. Applied Review decisions can create signals.")
                        .font(FrameWorkTypography.secondary)
                        .foregroundStyle(palette.textSecondary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                        .overlay {
                            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                                .strokeBorder(palette.border.opacity(0.7), lineWidth: 1)
                        }
                } else {
                    VStack(spacing: 8) {
                        ForEach(personalization.signals) { signal in
                            HStack(spacing: 12) {
                                Text("\"\(signal.rawLabel)\"")
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(palette.textPrimary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 5))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 5)
                                            .strokeBorder(palette.border, lineWidth: 1)
                                    }
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(palette.textTertiary)
                                Text(signal.keyword)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(palette.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: 8)
                                Text(signal.explanation)
                                    .font(FrameWorkTypography.caption)
                                    .foregroundStyle(palette.textSecondary)
                                    .lineLimit(1)
                                SignalAdjustmentMeter(delta: signal.confidenceDelta)
                                    .frame(width: 116)
                                deleteIconButton(accessibilityLabel: "Remove learned signal \(signal.id)") {
                                    removal = .signal(signal.id)
                                    showingRemoval = true
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                            .overlay {
                                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                                    .strokeBorder(palette.border.opacity(0.8), lineWidth: 1)
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func deleteIconButton(accessibilityLabel: String, action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Image(systemName: "trash")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(palette.destructive)
                .frame(width: 28, height: 28)
                .background(palette.destructiveSurface, in: RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(palette.destructive.opacity(0.32), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .help(accessibilityLabel)
    }

    private var dangerZoneCard: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Danger Zone · Reset Learned Signals")
                    .font(FrameWorkTypography.sectionTitle)
                    .foregroundStyle(palette.destructive)
                Text("Permanently clears \(personalization.signals.count) learned signals and \(personalization.aliases.count) custom aliases in Personalization.json. Your Photos library and existing keywords are never affected.")
                    .font(FrameWorkTypography.secondary)
                    .foregroundStyle(palette.textSecondary)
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

private struct SignalAdjustmentMeter: View {
    let delta: Double
    @Environment(\.frameWorkPalette) private var palette

    private var percentage: Int { Int((delta * 100).rounded()) }
    private var fillColor: Color { delta < 0 ? palette.warning : palette.success }
    private var maxMagnitude: Double { delta < 0 ? 0.25 : 0.20 }
    private var fraction: Double { min(1, max(0.06, abs(delta) / maxMagnitude)) }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(percentage > 0 ? "+\(percentage)% boost" : (percentage < 0 ? "\(percentage)% penalty" : "0%"))
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(fillColor)
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.border)
                        .frame(height: 5)
                    Capsule()
                        .fill(fillColor)
                        .frame(width: geometry.size.width * fraction, height: 5)
                }
            }
            .frame(height: 5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Proposal score adjustment")
        .accessibilityValue("\(percentage) percentage points")
    }
}
