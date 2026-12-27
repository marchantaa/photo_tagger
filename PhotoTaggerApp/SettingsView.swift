import SwiftUI

// MARK: - Phase 7: Settings & Personalization view ---------------------------------
//
// Exposes disable, inspect, and reset controls for app-owned learned signals and
// user-taught custom label → keyword aliases. All personalization stays separate
// from Apple Photos originals and database internals.

struct SettingsView: View {
    let personalization: PersonalizationStore
    @State private var confirmingReset = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Settings").font(.title2.bold())
                Text("App-owned preferences and personalization stored separately from Photos (\(personalization.storageDescription)).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            ScrollView {
                personalizationSection
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear { personalization.loadIfNeeded() }
    }

    private var personalizationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(
                "Learn from Review Center decisions & custom aliases",
                isOn: Binding(
                    get: { personalization.isEnabled },
                    set: { personalization.setEnabled($0) }
                )
            )
            .accessibilityIdentifier("personalizationToggle")

            Text("When enabled, accepted/rejected Review decisions gently boost (+8% each, max +20%) or penalize (−8% each, max −25%) future proposals, and custom aliases map raw Vision/OCR labels to your existing Photos keywords. Disabling pauses both without deleting them.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let error = personalization.lastError {
                Label {
                    Text(error).foregroundStyle(.primary)
                } icon: {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                .font(.caption)
            }

            // MARK: Custom aliases

            HStack {
                Text("Custom Keyword Aliases (\(personalization.aliases.count))")
                    .font(.callout.weight(.semibold))
                Spacer()
            }

            if personalization.aliases.isEmpty {
                Text("No custom aliases yet. In Intelligence, expand “Not in your Photos keywords” and click Map… next to any detection to teach it.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(personalization.sortedAliases, id: \.rawLabel) { entry in
                        HStack(alignment: .center, spacing: 8) {
                            Text("“\(entry.rawLabel)” → \(entry.keyword)")
                                .font(.callout.weight(.medium))
                            Spacer()
                            Button {
                                personalization.removeAlias(rawLabel: entry.rawLabel)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove alias for \(entry.rawLabel)")
                        }
                        .padding(8)
                        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 6))
                    }
                }
            }

            Divider()

            // MARK: Learned signals

            HStack {
                Text("Learned Signals (\(personalization.signals.count))")
                    .font(.callout.weight(.semibold))
                Spacer()
                if !personalization.signals.isEmpty || !personalization.aliases.isEmpty {
                    if confirmingReset {
                        Text("Reset all learned signals & aliases?").font(.caption)
                        Button("Cancel") { confirmingReset = false }
                            .controlSize(.small)
                        Button("Reset", role: .destructive) {
                            personalization.reset()
                            confirmingReset = false
                        }
                        .controlSize(.small)
                        .accessibilityIdentifier("personalizationConfirmResetButton")
                    } else {
                        Button("Reset All…", role: .destructive) {
                            confirmingReset = true
                        }
                        .controlSize(.small)
                        .accessibilityIdentifier("personalizationResetButton")
                    }
                }
            }

            if personalization.signals.isEmpty {
                Text("No signals learned yet. Apply decisions in Review Center to start personalizing suggestions.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(personalization.signals) { signal in
                        HStack(alignment: .center, spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("“\(signal.rawLabel)” → \(signal.keyword)")
                                    .font(.callout.weight(.medium))
                                Text(signal.explanation)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                personalization.removeSignal(id: signal.id)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove learned signal for \(signal.keyword)")
                        }
                        .padding(8)
                        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 6))
                    }
                }
            }
        }
    }
}
