import SwiftUI

// MARK: - Phase 5: Review Center view ---------------------------------------------
//
// Shows per-photo proposals with accept/reject/edit controls, inline before/after
// preview, and an inline confirmation panel before any metadata is written to Photos.
// Applied changes are recorded in TaggerModel's undo stack per photo.

struct ReviewCenterView: View {
    @EnvironmentObject private var model: TaggerModel
    let store: ReviewBatchStore
    var personalization: PersonalizationStore? = nil
    var onOpenIntelligence: (() -> Void)? = nil

    @State private var showingConfirm = false
    @State private var isApplying = false
    @State private var applySummary: String?

    private var pendingChanges: [ReviewKeywordChange] {
        store.buildPendingApplyChanges()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            if showingConfirm {
                confirmationPanel
            }
            if let applySummary {
                Label {
                    Text(applySummary).foregroundStyle(.primary)
                } icon: {
                    Image(systemName: "info.circle").foregroundStyle(.secondary)
                }
                .font(.caption)
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Review").font(.title2.bold())
                Text(summaryLine)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !store.items.isEmpty {
                Button("Accept High") {
                    store.acceptAllHighConfidence()
                }
                .controlSize(.small)
                .disabled(isApplying)
                .help("Accept every high-confidence keyword proposal.")

                Button {
                    showingConfirm = true
                } label: {
                    Label("Apply \(pendingChanges.count)", systemImage: "checkmark.circle")
                }
                .disabled(isApplying || pendingChanges.isEmpty)
                .accessibilityIdentifier("reviewApplyButton")
                .help("Preview exact changes and confirm before writing to Photos.")
            }
        }
    }

    private var summaryLine: String {
        if store.items.isEmpty {
            return "Approve, reject, or edit proposals before anything touches Photos."
        }
        var parts = ["\(store.totalCount) \(store.totalCount == 1 ? "photo" : "photos")"]
        parts.append("\(store.readyToApplyCount) ready")
        if store.appliedCount > 0 { parts.append("\(store.appliedCount) applied") }
        if store.skippedCount > 0 { parts.append("\(store.skippedCount) skipped") }
        if store.failedCount > 0 { parts.append("\(store.failedCount) failed") }
        return parts.joined(separator: " · ")
    }

    // MARK: Inline confirmation panel

    private var confirmationPanel: some View {
        let changes = pendingChanges
        let totalKeywords = changes.reduce(0) { $0 + $1.added.count }
        return VStack(alignment: .leading, spacing: 8) {
            Label {
                Text("Apply \(totalKeywords) keyword \(totalKeywords == 1 ? "addition" : "additions") across \(changes.count) \(changes.count == 1 ? "photo" : "photos")?")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
            }

            Text("Existing keywords are preserved. Applied changes are added to Undo.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(changes.prefix(5), id: \.assetID) { change in
                Text("• \(shortID(change.assetID)): +\(change.added.joined(separator: ", "))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if changes.count > 5 {
                Text("…and \(changes.count - 5) more")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            HStack {
                Spacer()
                Button("Cancel") { showingConfirm = false }
                    .disabled(isApplying)
                Button("Confirm & Apply") {
                    Task { await applyPending(changes) }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(isApplying || changes.isEmpty)
                .accessibilityIdentifier("reviewConfirmApplyButton")
            }
            .controlSize(.small)
        }
        .padding(10)
        .background(.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.orange.opacity(0.6)))
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if store.items.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "checklist")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("No proposals to review")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("reviewEmptyStateTitle")
                Text("Run Analyze Selection in Intelligence, then click Send to Review.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                if let onOpenIntelligence {
                    Button("Open Intelligence") { onOpenIntelligence() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(store.items) { item in
                        ReviewItemCard(
                            item: item,
                            thumbnail: model.thumbnail(for: item.assetID),
                            store: store,
                            isDisabled: isApplying
                        )
                    }
                }
            }
        }
    }

    // MARK: Apply

    @MainActor
    private func applyPending(_ changes: [ReviewKeywordChange]) async {
        isApplying = true
        showingConfirm = false
        let outcomes = await model.applyReviewKeywords(changes)
        var applied = 0
        var failed = 0
        for change in changes {
            let outcome = outcomes[change.assetID] ?? .failed("No response")
            store.recordOutcome(assetID: change.assetID, outcome: outcome)
            switch outcome {
            case .applied: applied += 1
            case .failed: failed += 1
            default: break
            }
        }
        personalization?.recordReviewOutcomes(for: store.items, outcomes: outcomes)
        if failed == 0 {
            applySummary = "Applied keywords to \(applied) \(applied == 1 ? "photo" : "photos"). Use Undo in Tag mode to revert."
        } else {
            applySummary = "Applied to \(applied) \(applied == 1 ? "photo" : "photos"); \(failed) failed. Check each card for details."
        }
        isApplying = false
    }
}

// MARK: - Per-photo review card --------------------------------------------------

private struct ReviewItemCard: View {
    let item: ReviewItem
    let thumbnail: NSImage?
    let store: ReviewBatchStore
    let isDisabled: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Group {
                if let thumbnail {
                    Image(nsImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "photo")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.quaternary.opacity(0.5))
                }
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 6))

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(shortID(item.assetID))
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    outcomeBadge(item.outcome)
                    Spacer()
                    HStack(spacing: 6) {
                        Button("All") { store.acceptAll(assetID: item.assetID) }
                        Button("None") { store.rejectAll(assetID: item.assetID) }
                        Button("Skip") { store.skip(assetID: item.assetID) }
                    }
                    .controlSize(.mini)
                    .disabled(isDisabled)
                }

                if item.proposedKeywords.isEmpty {
                    Text("No keyword proposals for this photo.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(item.proposedKeywords) { kw in
                        HStack(spacing: 6) {
                            Text(kw.keyword)
                                .font(.callout.weight(kw.decision == .accepted ? .medium : .regular))
                                .strikethrough(kw.decision == .rejected, color: .secondary)
                                .foregroundStyle(kw.decision == .rejected ? .secondary : .primary)

                            Text("\(Int((kw.confidence * 100).rounded()))%")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.tertiary)

                            if kw.level != .high {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.caption2)
                                    .foregroundStyle(.orange)
                                    .help("Low/medium confidence — review before applying.")
                            }

                            Spacer()

                            Button {
                                store.setKeywordDecision(
                                    assetID: item.assetID,
                                    keyword: kw.keyword,
                                    decision: kw.decision == .accepted ? .pending : .accepted
                                )
                            } label: {
                                Image(systemName: kw.decision == .accepted ? "checkmark.circle.fill" : "checkmark.circle")
                                    .foregroundStyle(kw.decision == .accepted ? .green : .secondary)
                            }
                            .buttonStyle(.plain)
                            .disabled(isDisabled)
                            .accessibilityLabel("Accept \(kw.keyword)")

                            Button {
                                store.setKeywordDecision(
                                    assetID: item.assetID,
                                    keyword: kw.keyword,
                                    decision: kw.decision == .rejected ? .pending : .rejected
                                )
                            } label: {
                                Image(systemName: kw.decision == .rejected ? "xmark.circle.fill" : "xmark.circle")
                                    .foregroundStyle(kw.decision == .rejected ? .red : .secondary)
                            }
                            .buttonStyle(.plain)
                            .disabled(isDisabled)
                            .accessibilityLabel("Reject \(kw.keyword)")
                        }
                    }
                }

                if !item.keywordsToAdd.isEmpty {
                    Text("Adds: \(item.keywordsToAdd.joined(separator: ", "))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                if !item.proposedTitle.isEmpty {
                    TextField("Proposed title", text: Binding(
                        get: { item.proposedTitle },
                        set: { store.setTitle(assetID: item.assetID, text: $0) }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .font(.caption)
                    .disabled(isDisabled)
                }

                if !item.proposedCaption.isEmpty {
                    TextField("Proposed caption", text: Binding(
                        get: { item.proposedCaption },
                        set: { store.setCaption(assetID: item.assetID, text: $0) }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .font(.caption)
                    .disabled(isDisabled)
                }
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private func outcomeBadge(_ outcome: ReviewOutcome) -> some View {
        switch outcome {
        case .pending:
            Text("Pending")
                .font(.caption2)
                .foregroundStyle(.secondary)
        case .applied:
            Label(outcome.label, systemImage: "checkmark.circle.fill")
                .font(.caption2)
                .foregroundStyle(.green)
        case .skipped:
            Text("Skipped")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        case .failed(let why):
            Label {
                Text("Failed: \(why)").foregroundStyle(.primary)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
            }
            .font(.caption2)
        }
    }
}

private func shortID(_ id: String) -> String {
    let uuid = ThumbnailLoader.assetUUID(from: id)
    return uuid.count > 12 ? String(uuid.prefix(8)) + "…" : uuid
}
