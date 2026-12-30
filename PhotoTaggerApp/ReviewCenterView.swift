import SwiftUI

// MARK: - Phase 5: Review Center view ---------------------------------------------
//
// Shows per-photo proposals with accept/reject/edit controls, inline before/after
// preview, and an inline confirmation panel before any metadata is written to Photos.
// Applied changes are recorded in TaggerModel's undo stack per photo.

struct ReviewCenterView: View {
    @EnvironmentObject private var model: TaggerModel
    @Environment(\.frameWorkPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    let store: ReviewBatchStore
    var personalization: PersonalizationStore? = nil
    var onOpenIntelligence: (() -> Void)? = nil

    @State private var showingConfirm = false
    @State private var isApplying = false
    @State private var selectedAssetID: String?
    @State private var confirmationChanges: [ReviewKeywordChange] = []
    @State private var confirmationNotice: String?

    private var selectedItem: ReviewItem? {
        store.items.first(where: { $0.assetID == selectedAssetID }) ?? store.items.first
    }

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
            KeywordFeedbackView(model: model)
            if let confirmationNotice {
                Label(confirmationNotice, systemImage: "info.circle")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            content
            HStack(spacing: 10) {
                Label("Explicit Review Safeguard", systemImage: "lock.shield")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.success)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(palette.successSurface, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(palette.success.opacity(0.35), lineWidth: 1)
                    }
                Text("Nothing is written to your Photos library until you explicitly confirm Apply. Titles and captions remain drafts.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(palette.border, lineWidth: 1)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: model.lastRecoveryFeedback?.id, initial: true) { _, _ in
            for recovery in model.keywordRecoveryHistory { store.recordRecovery(recovery.result) }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Review Center").font(.title2.bold())
                Text(summaryLine)
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }

            Spacer()
            KeywordUndoControl(model: model, compact: true)
                .disabled(showingConfirm || isApplying)

            if !store.items.isEmpty {
                Button("Accept High") {
                    store.acceptAllHighConfidence()
                }
                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                .disabled(isApplying || showingConfirm)
                .help("Accept every high-confidence keyword proposal.")

                Button {
                    confirmationNotice = nil
                    confirmationChanges = pendingChanges
                    showingConfirm = true
                } label: {
                    Label("Apply All (\(pendingChanges.count))", systemImage: "checkmark.circle")
                }
                .buttonStyle(FrameWorkButtonStyle(role: .primary))
                .disabled(isApplying || showingConfirm || pendingChanges.isEmpty)
                .accessibilityIdentifier("reviewApplyButton")
                .help("Preview exact changes for all ready photos and confirm before writing to Photos.")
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
        let uncertain = store.items.filter { if case .uncertain = $0.outcome { return true }; return false }.count
        if uncertain > 0 { parts.append("\(uncertain) need verification") }
        return parts.joined(separator: " · ")
    }

    private func reviewName(for assetID: String) -> String {
        let number = store.items.firstIndex(where: { $0.assetID == assetID }).map { "Photo \($0 + 1)" } ?? "Photo"
        let filename = model.items.first(where: { $0.id == assetID })?.filename
        return "\(number) · \(filename ?? assetID)"
    }

    // MARK: Inline confirmation panel

    private var confirmationPanel: some View {
        let changes = confirmationChanges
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

            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(changes, id: \.assetID) { change in
                        Text("\(reviewName(for: change.assetID)): +\(change.added.joined(separator: ", "))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 140)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { showingConfirm = false }
                    .keyboardShortcut(.cancelAction)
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
            GeometryReader { geometry in
                Group {
                    if geometry.size.width >= 760 {
                        HStack(alignment: .top, spacing: 16) {
                            queueList.frame(width: 210)
                            Divider()
                            detailPanel
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            queueStrip
                            Divider()
                            detailPanel
                        }
                    }
                }
                .disabled(showingConfirm || isApplying)
            }
        }
    }

    private var queueList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Review queue").font(FrameWorkTypography.sectionTitle)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(store.items.enumerated()), id: \.element.assetID) { index, item in
                        queueButton(item, index: index)
                    }
                }
            }
        }
    }

    private var queueStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Review queue").font(FrameWorkTypography.sectionTitle)
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(Array(store.items.enumerated()), id: \.element.assetID) { index, item in
                        queueButton(item, index: index)
                    }
                }
            }
        }
    }

    private func queueSubtitle(for item: ReviewItem) -> String {
        if case .pending = item.outcome {
            if item.hasPendingChange {
                let count = item.keywordsToAdd.count
                return "+\(count) to apply"
            }
            if item.proposedKeywords.isEmpty {
                return "No matches"
            }
            let existing = Set(item.currentKeywords)
            if item.proposedKeywords.allSatisfy({ existing.contains($0.keyword) }) {
                return "Already tagged"
            }
        }
        return item.outcome.label
    }

    private func queueButton(_ item: ReviewItem, index: Int) -> some View {
        Button {
            selectedAssetID = item.assetID
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text("Photo \(index + 1)").font(.callout.weight(.medium))
                Text(queueSubtitle(for: item))
                    .font(.caption)
                    .foregroundStyle(item.hasPendingChange ? .green : .secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(item.assetID == selectedItem?.assetID ? Color.accentColor.opacity(0.17) : Color.secondary.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        }
        .buttonStyle(.plain)
        .accessibilityValue(item.assetID == selectedItem?.assetID ? "Selected" : "Not selected")
    }

    private var detailPanel: some View {
        ScrollView {
            if let item = selectedItem {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Captured photo").font(FrameWorkTypography.sectionTitle)
                    let loupeBg = colorScheme == .dark
                        ? Color(red: 12.0 / 255, green: 14.0 / 255, blue: 18.0 / 255)
                        : Color(red: 25.0 / 255, green: 29.0 / 255, blue: 36.0 / 255)
                    Group {
                        if let image = model.selectionThumbnails.first(where: { $0.id == item.assetID })?.image
                            ?? model.thumbnail(for: item.assetID) {
                            Image(nsImage: image)
                                .resizable()
                                .scaledToFit()
                                .accessibilityLabel("Captured photo for this review")
                        } else {
                            Image(systemName: "photo")
                                .font(.largeTitle)
                                .foregroundStyle(Color.white.opacity(0.45))
                                .accessibilityLabel("Captured photo preview unavailable")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .background(loupeBg, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
                    .overlay {
                        RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                            .strokeBorder(palette.border, lineWidth: 1)
                    }
                    ReviewItemCard(
                        item: item,
                        store: store,
                        isDisabled: isApplying || item.needsVerification,
                        onApplyItem: {
                            let singleChange = ReviewKeywordChange(
                                assetID: item.assetID,
                                before: item.currentKeywords,
                                after: item.resultingKeywords,
                                added: item.keywordsToAdd
                            )
                            guard !singleChange.added.isEmpty else { return }
                            confirmationNotice = nil
                            confirmationChanges = [singleChange]
                            showingConfirm = true
                        }
                    )
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Apply

    @MainActor
    private func applyPending(_ changes: [ReviewKeywordChange]) async {
        let currentPending = store.buildPendingApplyChanges()
        let stillValid = !changes.isEmpty && changes.allSatisfy { currentPending.contains($0) }
        guard stillValid else {
            showingConfirm = false
            confirmationNotice = "The review changed. Check the updated changes before applying."
            return
        }
        isApplying = true
        showingConfirm = false
        let outcomes = await model.applyReviewKeywords(changes)
        for change in changes {
            store.recordOutcome(assetID: change.assetID, outcome: outcomes[change.assetID] ?? .failed("No response"))
        }
        personalization?.recordReviewOutcomes(for: store.items, outcomes: outcomes)
        isApplying = false
    }
}

// MARK: - Per-photo review card --------------------------------------------------

private struct ReviewItemCard: View {
    let item: ReviewItem
    let store: ReviewBatchStore
    let isDisabled: Bool
    var onApplyItem: (() -> Void)? = nil
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(shortID(item.assetID))
                        .font(.caption.monospaced())
                        .foregroundStyle(palette.textSecondary)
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

                Text(item.currentKeywords.isEmpty
                     ? "On photo now: None"
                     : "On photo now: \(item.currentKeywords.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }.joined(separator: ", "))")
                    .font(.caption2)
                    .foregroundStyle(palette.textSecondary)
                    .textSelection(.enabled)

                if item.proposedKeywords.isEmpty {
                    Text("No keyword proposals for this photo.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                } else {
                    let existingKeywords = Set(item.currentKeywords)
                    ForEach(item.proposedKeywords) { kw in
                        let isAlreadyOnPhoto = existingKeywords.contains(kw.keyword)
                        let barColor = kw.confidence >= 0.8 ? palette.success : (kw.confidence >= 0.6 ? palette.accent : palette.warning)
                        HStack(spacing: 8) {
                            Text(kw.keyword)
                                .font(.callout.weight(kw.decision == .accepted ? .medium : .regular))
                                .strikethrough(kw.decision == .rejected, color: palette.textTertiary)
                                .foregroundStyle(kw.decision == .rejected ? palette.textTertiary : palette.textPrimary)

                            if isAlreadyOnPhoto {
                                Text("Already on photo")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textSecondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1)
                                    .background(palette.insetSurface, in: Capsule())
                            }

                            Spacer(minLength: 8)

                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(palette.insetSurface)
                                    .frame(width: 56, height: 6)
                                Capsule()
                                    .fill(barColor)
                                    .frame(width: max(4, 56 * min(1, CGFloat(kw.confidence))), height: 6)
                            }

                            Text("\(Int((kw.confidence * 100).rounded()))%")
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .foregroundStyle(barColor)
                                .frame(minWidth: 30, alignment: .trailing)

                            Button {
                                store.setKeywordDecision(
                                    assetID: item.assetID,
                                    keyword: kw.keyword,
                                    decision: kw.decision == .accepted ? .pending : .accepted
                                )
                            } label: {
                                if kw.decision == .accepted {
                                    Label("Approved", systemImage: "checkmark")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(palette.success)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(palette.successSurface, in: RoundedRectangle(cornerRadius: 5))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 5)
                                                .strokeBorder(palette.success.opacity(0.45), lineWidth: 1)
                                        }
                                } else {
                                    Text("Approve")
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(palette.textPrimary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(palette.control, in: RoundedRectangle(cornerRadius: 5))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 5)
                                                .strokeBorder(palette.border, lineWidth: 1)
                                        }
                                }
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
                                Image(systemName: kw.decision == .rejected ? "xmark.circle.fill" : "xmark")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(kw.decision == .rejected ? palette.destructive : palette.textTertiary)
                                    .frame(width: 20, height: 20)
                            }
                            .buttonStyle(.plain)
                            .disabled(isDisabled)
                            .accessibilityLabel("Reject \(kw.keyword)")
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(palette.insetSurface.opacity(0.55), in: RoundedRectangle(cornerRadius: 6))
                    }
                }

                if !item.keywordsToAdd.isEmpty {
                    HStack {
                        Text("Adds: \(item.keywordsToAdd.joined(separator: ", "))")
                            .font(.caption2)
                            .foregroundStyle(palette.textSecondary)
                        Spacer()
                        if let onApplyItem, item.hasPendingChange {
                            Button("Apply This Photo") {
                                onApplyItem()
                            }
                            .buttonStyle(FrameWorkButtonStyle(role: .primary))
                            .disabled(isDisabled)
                            .accessibilityIdentifier("reviewApplySelectedPhotoButton")
                        }
                    }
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
        .padding(12)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    @ViewBuilder
    private func outcomeBadge(_ outcome: ReviewOutcome) -> some View {
        switch outcome {
        case .pending:
            Text("Pending")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.warning)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(palette.warningSurface, in: Capsule())
        case .applied:
            Label(outcome.label, systemImage: "checkmark.circle.fill")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.success)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(palette.successSurface, in: Capsule())
        case .skipped:
            Text("Skipped")
                .font(.caption2.weight(.medium))
                .foregroundStyle(palette.textTertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(palette.insetSurface, in: Capsule())
        case .uncertain(let why):
            Label("Needs verification: \(why)", systemImage: "exclamationmark.triangle")
                .font(.caption2)
                .foregroundStyle(palette.warning)
        case .failed(let why):
            Label {
                Text("Failed: \(why)").foregroundStyle(palette.textPrimary)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(palette.warning)
            }
            .font(.caption2)
        }
    }
}

private func shortID(_ id: String) -> String {
    let uuid = ThumbnailLoader.assetUUID(from: id)
    return uuid.count > 12 ? String(uuid.prefix(8)) + "…" : uuid
}
