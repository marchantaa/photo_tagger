import SwiftUI

// MARK: - Phase 7: Settings & Personalization view ---------------------------------
//
// Exposes disable, inspect, and reset controls for app-owned learned signals.
// All personalization stays separate from Apple Photos originals and database internals.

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

            personalizationSection
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear { personalization.loadIfNeeded() }
    }

    private var personalizationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(
                "Learn from Review Center decisions",
                isOn: Binding(
                    get: { personalization.isEnabled },
                    set: { personalization.setEnabled($0) }
                )
            )
            .accessibilityIdentifier("personalizationToggle")

            Text("When enabled, accepted and rejected keyword matches gently boost (+8% each, max +20%) or penalize (−8% each, max −25%) future Intelligence proposals for the same Vision/OCR label. Disabling keeps your learned signals paused without deleting them.")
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

            HStack {
                Text("Learned Signals (\(personalization.signals.count))")
                    .font(.callout.weight(.semibold))
                Spacer()
                if !personalization.signals.isEmpty {
                    if confirmingReset {
                        Text("Reset all learned signals?").font(.caption)
                        Button("Cancel") { confirmingReset = false }
                            .controlSize(.small)
                        Button("Reset", role: .destructive) {
                            personalization.reset()
                            confirmingReset = false
                        }
                        .controlSize(.small)
                        .accessibilityIdentifier("personalizationConfirmResetButton")
                    } else {
                        Button("Reset…", role: .destructive) {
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
                    .padding(.top, 4)
            } else {
                ScrollView {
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
}
