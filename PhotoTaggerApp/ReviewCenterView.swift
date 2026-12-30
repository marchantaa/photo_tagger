import SwiftUI
import AppKit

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
            safeguardFooter
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: model.lastRecoveryFeedback?.id, initial: true) { _, _ in
            for recovery in model.keywordRecoveryHistory { store.recordRecovery(recovery.result) }
        }
    }

    // MARK: Header & Footer

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("Review Center").font(.title2.bold())
                    if store.items.count > 0 {
                        Text("\(store.totalCount) \(store.totalCount == 1 ? "photo" : "photos") · \(store.readyToApplyCount) ready")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(store.readyToApplyCount > 0 ? palette.warning : palette.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(store.readyToApplyCount > 0 ? palette.warningSurface : palette.insetSurface, in: Capsule())
                    }
                }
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

    private var safeguardFooter: some View {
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
            Spacer(minLength: 8)
            if !store.items.isEmpty {
                Text("Batch: \(store.readyToApplyCount) ready to apply")
                    .font(.caption2.weight(.medium).monospacedDigit())
                    .foregroundStyle(palette.textTertiary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private var summaryLine: String {
        if store.items.isEmpty {
            return "Approve, reject, or edit proposals before anything touches Photos."
        }
        var parts = ["Inspect every keyword proposal before anything touches your Photos library."]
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
                        .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            GeometryReader { geometry in
                Group {
                    if geometry.size.width >= 760 {
                        HStack(alignment: .top, spacing: 16) {
                            queueList.frame(width: 224)
                            Divider()
                            detailPanel(availableWidth: geometry.size.width - 256)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            queueStrip
                            Divider()
                            detailPanel(availableWidth: geometry.size.width)
                        }
                    }
                }
                .disabled(showingConfirm || isApplying)
            }
        }
    }

    private var queueList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("ACTIVE REVIEW BATCH")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                Spacer()
                FrameWorkCountBadge(count: store.items.count, isEmphasized: !store.items.isEmpty)
            }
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
            Text("ACTIVE REVIEW BATCH")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(store.items.enumerated()), id: \.element.assetID) { index, item in
                        queueButton(item, index: index)
                            .frame(width: 200)
                    }
                }
            }
        }
    }

    private func queueSubtitle(for item: ReviewItem) -> String {
        let countLabel = "\(item.proposedKeywords.count) \(item.proposedKeywords.count == 1 ? "proposal" : "proposals")"
        if case .pending = item.outcome {
            if item.hasPendingChange {
                return "\(countLabel) · +\(item.keywordsToAdd.count) to apply"
            }
            if item.proposedKeywords.isEmpty {
                return "No matches"
            }
            let existing = Set(item.currentKeywords)
            if item.proposedKeywords.allSatisfy({ existing.contains($0.keyword) }) {
                return "\(countLabel) · Already tagged"
            }
            return countLabel
        }
        return item.outcome.label
    }

    private func queueThumbnail(for assetID: String) -> NSImage? {
        model.selectionThumbnails.first(where: { $0.id == assetID })?.image
            ?? model.thumbnail(for: assetID)
    }

    private func queueButton(_ item: ReviewItem, index: Int) -> some View {
        let isSelected = item.assetID == selectedItem?.assetID
        return Button {
            selectedAssetID = item.assetID
        } label: {
            HStack(spacing: 10) {
                Group {
                    if let image = queueThumbnail(for: item.assetID) {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "photo")
                            .foregroundStyle(palette.textTertiary)
                    }
                }
                .frame(width: 44, height: 44)
                .clipped()
                .background(palette.insetSurface)
                .clipShape(RoundedRectangle(cornerRadius: 6))

                VStack(alignment: .leading, spacing: 3) {
                    Text(shortID(item.assetID))
                        .font(.caption.monospaced().weight(.semibold))
                        .foregroundStyle(isSelected ? palette.accentText : palette.textPrimary)
                        .lineLimit(1)
                    miniOutcomeBadge(item.outcome)
                    Text(queueSubtitle(for: item))
                        .font(.caption2)
                        .foregroundStyle(item.hasPendingChange ? palette.success : palette.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(
                isSelected ? palette.selected : palette.surface,
                in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
            )
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(isSelected ? palette.accent.opacity(0.45) : palette.border, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Photo \(index + 1), \(shortID(item.assetID)), \(queueSubtitle(for: item))")
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
    }

    @ViewBuilder
    private func miniOutcomeBadge(_ outcome: ReviewOutcome) -> some View {
        switch outcome {
        case .pending:
            Text("Pending")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.warning)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(palette.warningSurface, in: Capsule())
        case .applied:
            Text("Applied")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.success)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(palette.successSurface, in: Capsule())
        case .skipped:
            Text("Skipped")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(palette.textTertiary)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(palette.insetSurface, in: Capsule())
        case .uncertain:
            Text("Verify")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.warning)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(palette.warningSurface, in: Capsule())
        case .failed:
            Text("Failed")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.destructive)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(palette.destructiveSurface, in: Capsule())
        }
    }

    private func detailPanel(availableWidth: CGFloat) -> some View {
        let sideBySide = availableWidth >= 680
        return ScrollView {
            if let item = selectedItem {
                if sideBySide {
                    HStack(alignment: .top, spacing: 16) {
                        photoLoupeCard(item)
                            .frame(width: min(340, max(260, availableWidth * 0.34)))
                        decisionTableCard(item)
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        photoLoupeCard(item)
                        decisionTableCard(item)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func photoLoupeCard(_ item: ReviewItem) -> some View {
        let isDisabled = isApplying || item.needsVerification
        let loupeBg = colorScheme == .dark
            ? Color(red: 12.0 / 255, green: 14.0 / 255, blue: 18.0 / 255)
            : Color(red: 25.0 / 255, green: 29.0 / 255, blue: 36.0 / 255)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(shortID(item.assetID))
                    .font(.caption.monospaced().weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                outcomeBadge(item.outcome)
            }

            Group {
                if let image = queueThumbnail(for: item.assetID) {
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
            .frame(height: 290)
            .background(loupeBg, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(palette.border, lineWidth: 1)
            }

            let isApplied: Bool = { if case .applied = item.outcome { return true }; return false }()
            HStack {
                Text("Apple Vision + OCR")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                Spacer()
                Text(isApplied ? "Applied to Photos" : "No Photos changes yet")
                    .font(.caption2)
                    .foregroundStyle(isApplied ? palette.success : palette.textSecondary)
            }

            HStack(spacing: 8) {
                Button("Approve All") { store.acceptAll(assetID: item.assetID) }
                    .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                Button("Reject All") { store.rejectAll(assetID: item.assetID) }
                    .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                Button("Skip Photo") { store.skip(assetID: item.assetID) }
                    .buttonStyle(FrameWorkButtonStyle(role: .secondary))
            }
            .controlSize(.small)
            .disabled(isDisabled)
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func decisionTableCard(_ item: ReviewItem) -> some View {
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

@ViewBuilder
private func outcomeBadge(_ outcome: ReviewOutcome) -> some View {
    OutcomeBadgeView(outcome: outcome)
}

private struct OutcomeBadgeView: View {
    let outcome: ReviewOutcome
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        switch outcome {
        case .pending:
            Text("Pending Review")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.warning)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(palette.warningSurface, in: Capsule())
        case .applied:
            Label(outcome.label, systemImage: "checkmark.circle.fill")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.success)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(palette.successSurface, in: Capsule())
        case .skipped:
            Text("Skipped")
                .font(.caption2.weight(.medium))
                .foregroundStyle(palette.textTertiary)
                .padding(.horizontal, 7)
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

// MARK: - Tabular Decision Table card ---------------------------------------------

private struct ReviewItemCard: View {
    let item: ReviewItem
    let store: ReviewBatchStore
    let isDisabled: Bool
    var onApplyItem: (() -> Void)? = nil
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card header
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("Keyword Proposals Decision Table")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text("\(item.proposedKeywords.count) \(item.proposedKeywords.count == 1 ? "proposal" : "proposals")")
                            .font(.caption2.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(palette.insetSurface, in: Capsule())
                    }
                    Text(item.currentKeywords.isEmpty
                         ? "On photo now: None"
                         : "On photo now: \(item.currentKeywords.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }.joined(separator: ", "))")
                        .font(.caption2)
                        .foregroundStyle(palette.textSecondary)
                        .textSelection(.enabled)
                }
                Spacer(minLength: 8)
                if let onApplyItem, item.hasPendingChange {
                    Button("Apply \(item.keywordsToAdd.count) Approved…") {
                        onApplyItem()
                    }
                    .buttonStyle(FrameWorkButtonStyle(role: .primary))
                    .disabled(isDisabled)
                    .accessibilityIdentifier("reviewApplySelectedPhotoButton")
                }
            }
            .padding(14)

            if item.proposedKeywords.isEmpty {
                Divider()
                Text("No keyword proposals for this photo. Return to Intelligence to map unmapped detections into aliases, or skip this photo.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .padding(14)
            } else {
                Divider()
                // Column header row
                HStack(spacing: 10) {
                    Text("PROPOSED KEYWORD")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("CONFIDENCE")
                        .frame(width: 112, alignment: .trailing)
                    Text("DECISION")
                        .frame(width: 116, alignment: .trailing)
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(palette.insetSurface.opacity(0.65))

                Divider()

                let existingKeywords = Set(item.currentKeywords)
                VStack(spacing: 0) {
                    ForEach(Array(item.proposedKeywords.enumerated()), id: \.element.id) { index, kw in
                        let isAlreadyOnPhoto = existingKeywords.contains(kw.keyword)
                        let barColor = kw.confidence >= 0.8 ? palette.success : (kw.confidence >= 0.6 ? palette.accent : palette.warning)
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kw.keyword)
                                    .font(.callout.weight(kw.decision == .accepted ? .medium : .regular))
                                    .strikethrough(kw.decision == .rejected, color: palette.textTertiary)
                                    .foregroundStyle(kw.decision == .rejected ? palette.textTertiary : palette.textPrimary)
                                if isAlreadyOnPhoto {
                                    Text("Already on photo")
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            HStack(spacing: 6) {
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(palette.insetSurface)
                                        .frame(width: 64, height: 6)
                                    Capsule()
                                        .fill(barColor)
                                        .frame(width: max(4, 64 * min(1, CGFloat(kw.confidence))), height: 6)
                                }
                                Text("\(Int((kw.confidence * 100).rounded()))%")
                                    .font(.caption2.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(barColor)
                                    .frame(minWidth: 32, alignment: .trailing)
                            }
                            .frame(width: 112, alignment: .trailing)

                            HStack(spacing: 6) {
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
                            .frame(width: 116, alignment: .trailing)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)

                        if index < item.proposedKeywords.count - 1 {
                            Divider()
                                .opacity(0.6)
                        }
                    }
                }
            }

            if !item.proposedTitle.isEmpty || !item.proposedCaption.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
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
                .padding(14)
            }
        }
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
    }
}

private func shortID(_ id: String) -> String {
    let uuid = ThumbnailLoader.assetUUID(from: id)
    return uuid.count > 12 ? String(uuid.prefix(8)) + "…" : uuid
}
