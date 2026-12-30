import SwiftUI

// MARK: - Phase 6: Processing Dashboard -------------------------------------------
//
// Derives every count straight from the live Photos selection and `ReviewBatchStore`
// so totals always reconcile with the underlying work set.

nonisolated enum FailureCategory: String, Equatable, Sendable {
    case unavailableMedia = "Media unavailable"
    case processingError = "Analysis / apply error"

    static func classify(_ message: String) -> FailureCategory {
        let lower = message.lowercased()
        if lower.contains("no readable image")
            || lower.contains("unavailable")
            || lower.contains("missing image")
            || lower.contains("not found") {
            return .unavailableMedia
        }
        return .processingError
    }
}

nonisolated struct DashboardFailure: Identifiable, Equatable, Sendable {
    var assetID: String
    var message: String
    var category: FailureCategory
    var id: String { assetID }
}

nonisolated struct DashboardSnapshot: Equatable, Sendable {
    var inScope: Int
    var notProcessed: Int
    var pendingReview: Int
    var applied: Int
    var skipped: Int
    var failed: Int
    var failures: [DashboardFailure]
    var selectedCount: Int
    var reviewCount: Int
    var needsVerification: Int
    var auditIDs: [String]

    enum NextAction: Equatable {
        case review, analyze, complete, empty
    }

    var nextAction: NextAction {
        if pendingReview > 0 || failed > 0 { return .review }
        if notProcessed > 0 { return .analyze }
        return inScope > 0 ? .complete : .empty
    }

    static func topKeywords(_ counts: [String: Int], limit: Int = 6) -> [(keyword: String, count: Int)] {
        Array(counts.filter { $0.value > 0 }.map { (keyword: $0.key, count: $0.value) }
            .sorted {
                if $0.count != $1.count { return $0.count > $1.count }
                return $0.keyword.localizedCaseInsensitiveCompare($1.keyword) == .orderedAscending
            }.prefix(max(0, limit)))
    }

    static func make(selectedIDs: [String], reviewItems: [ReviewItem]) -> DashboardSnapshot {
        var seen = Set<String>()
        let uniqueSelected = selectedIDs.filter { seen.insert($0).inserted }
        seen.removeAll()
        let uniqueReview = reviewItems.filter { seen.insert($0.assetID).inserted }
        let reviewedSet = Set(uniqueReview.map(\.assetID))
        let notProcessed = uniqueSelected.filter { !reviewedSet.contains($0) }.count
        let auditIDs = uniqueReview.map(\.assetID) + uniqueSelected.filter { !reviewedSet.contains($0) }

        var pending = 0
        var applied = 0
        var skipped = 0
        var failures: [DashboardFailure] = []
        var needsVerification = 0

        for item in uniqueReview {
            switch item.outcome {
            case .pending: pending += 1
            case .uncertain: pending += 1; needsVerification += 1
            case .applied: applied += 1
            case .skipped: skipped += 1
            case .failed(let message):
                failures.append(DashboardFailure(
                    assetID: item.assetID,
                    message: message,
                    category: FailureCategory.classify(message)
                ))
            }
        }

        let inScope = uniqueReview.count + notProcessed
        return DashboardSnapshot(
            inScope: inScope,
            notProcessed: notProcessed,
            pendingReview: pending,
            applied: applied,
            skipped: skipped,
            failed: failures.count,
            failures: failures,
            selectedCount: uniqueSelected.count,
            reviewCount: uniqueReview.count,
            needsVerification: needsVerification,
            auditIDs: auditIDs
        )
    }
}

struct DashboardView: View {
    @EnvironmentObject private var model: TaggerModel
    @Environment(\.frameWorkPalette) private var palette
    let store: ReviewBatchStore
    var onOpenIntelligence: (() -> Void)? = nil
    var onOpenReview: (() -> Void)? = nil
    @State private var confirmingClear = false
    @State private var availableWidth: CGFloat = 1100

    private var snapshot: DashboardSnapshot {
        DashboardSnapshot.make(
            selectedIDs: model.items.map(\.id),
            reviewItems: store.items
        )
    }

    private var isWide: Bool { availableWidth >= 880 }

    var body: some View {
        let snap = snapshot
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header(snap)

                    if isWide {
                        HStack(alignment: .top, spacing: 14) {
                            librarySnapshotCard(snap)
                                .frame(maxWidth: .infinity)
                            activeBatchCard(snap)
                                .frame(width: min(440, max(320, proxy.size.width * 0.36)))
                        }
                    } else {
                        librarySnapshotCard(snap)
                        activeBatchCard(snap)
                    }

                    pipelineSection(snap)

                    if isWide {
                        HStack(alignment: .top, spacing: 14) {
                            if let library = model.library {
                                keywordCountsCard(library.counts)
                                    .frame(maxWidth: .infinity)
                            }
                            quickActionsCard(snap)
                                .frame(width: min(440, max(320, proxy.size.width * 0.36)))
                        }
                    } else {
                        if let library = model.library {
                            keywordCountsCard(library.counts)
                        }
                        quickActionsCard(snap)
                    }

                    if !snap.failures.isEmpty {
                        failureSection(snap.failures)
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .onChange(of: proxy.size.width, initial: true) { _, newWidth in
                availableWidth = newWidth
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .confirmationDialog("Clear the active review batch?", isPresented: $confirmingClear) {
            Button("Clear Batch", role: .destructive) { store.clear() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the current review decisions. Changes already applied to Photos remain in place.")
        }
    }

    private func header(_ snap: DashboardSnapshot) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Dashboard")
                    .font(.title2.bold())
                    .foregroundStyle(palette.textPrimary)
                Text(snap.inScope == 0
                     ? "Select photos in Photos and analyze them in Intelligence to start a batch."
                     : "Live workflow totals across your current Photos selection and active review batch.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }
            Spacer(minLength: 12)
            Text("On-Device · Read-Only until Apply")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.success)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(palette.successSurface, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(palette.success.opacity(0.35), lineWidth: 1)
                }
        }
    }

    private func librarySnapshotCard(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("PHOTOS LIBRARY SNAPSHOT")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                Spacer(minLength: 8)
                Text("Observed Library")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.accentText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(palette.selected, in: Capsule())
            }

            if let error = model.libraryReadError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(palette.warning)
            } else if let library = model.library {
                Text("\(library.counts.count.formatted()) Keywords")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
            } else {
                Text(model.hasAttemptedLibraryRead ? "Library counts unavailable" : "Loading library counts…")
                    .font(.headline)
                    .foregroundStyle(palette.textSecondary)
            }

            if !snap.auditIDs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(snap.auditIDs.prefix(12).enumerated()), id: \.element) { index, id in
                            Group {
                                if let image = model.selectionThumbnails.first(where: { $0.id == id })?.image
                                    ?? model.thumbnail(for: id) {
                                    Image(nsImage: image)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Image(systemName: "photo")
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            .frame(width: 96, height: 64)
                            .clipped()
                            .background(palette.insetSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                            .overlay {
                                RoundedRectangle(cornerRadius: 7)
                                    .strokeBorder(palette.border, lineWidth: 1)
                            }
                            .accessibilityLabel("Photo \(index + 1)")
                        }
                        if snap.auditIDs.count > 12 {
                            Text("+\(snap.auditIDs.count - 12)")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                                .padding(.horizontal, 10)
                        }
                    }
                }
            }

            HStack(spacing: 12) {
                Label(URL(fileURLWithPath: model.libraryPath).lastPathComponent, systemImage: "photo.stack")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .textSelection(.enabled)
                    .lineLimit(1)
                Text("·")
                    .foregroundStyle(palette.textTertiary)
                Text("\(snap.selectedCount) selected in Photos · \(snap.reviewCount) in Review")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func activeBatchCard(_ snap: DashboardSnapshot) -> some View {
        let badgeText: String = {
            if snap.pendingReview > 0 { return "\(snap.pendingReview) Pending Review" }
            if snap.failed > 0 { return "\(snap.failed) Failed" }
            if snap.notProcessed > 0 { return "\(snap.notProcessed) Ready to Analyze" }
            return "Queue Clear"
        }()
        let badgeColor: Color = {
            if snap.pendingReview > 0 { return palette.warning }
            if snap.failed > 0 { return palette.destructive }
            if snap.notProcessed > 0 { return palette.accentText }
            return palette.textSecondary
        }()
        let badgeSurface: Color = {
            if snap.pendingReview > 0 { return palette.warningSurface }
            if snap.failed > 0 { return palette.destructiveSurface }
            if snap.notProcessed > 0 { return palette.selected }
            return palette.insetSurface
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("ACTIVE REVIEW BATCH")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                Spacer(minLength: 8)
                Text(badgeText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(badgeSurface, in: Capsule())
            }

            HStack(alignment: .top, spacing: 12) {
                if let firstID = snap.auditIDs.first,
                   let thumb = model.selectionThumbnails.first(where: { $0.id == firstID })?.image
                    ?? model.thumbnail(for: firstID) {
                    Image(nsImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 64, height: 64)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                        .overlay {
                            RoundedRectangle(cornerRadius: 7)
                                .strokeBorder(palette.border, lineWidth: 1)
                        }
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(palette.insetSurface)
                        Image(systemName: "sparkles.rectangle.stack")
                            .foregroundStyle(palette.textTertiary)
                    }
                    .frame(width: 64, height: 64)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(snap.inScope == 0 ? "No active batch" : (snap.nextAction == .review ? "Awaiting Review decision" : "Ready for Intelligence"))
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)

                    switch snap.nextAction {
                    case .review:
                        Text(snap.needsVerification > 0
                             ? "\(snap.needsVerification) photos need verification in Review."
                             : "Review pending decisions and any failed changes.")
                            .font(.caption).foregroundStyle(palette.textSecondary)
                    case .analyze:
                        Text("\(snap.notProcessed) selected \(snap.notProcessed == 1 ? "photo has" : "photos have") no review item yet.")
                            .font(.caption).foregroundStyle(palette.textSecondary)
                    case .complete:
                        Text("No pending review or unprocessed photos in this work set.")
                            .font(.caption).foregroundStyle(palette.textSecondary)
                    case .empty:
                        Text("Select photos in Photos to start a work set.")
                            .font(.caption).foregroundStyle(palette.textSecondary)
                    }

                    HStack(spacing: 8) {
                        switch snap.nextAction {
                        case .review:
                            if let onOpenReview {
                                Button(action: onOpenReview) {
                                    Text("Open Review")
                                }
                                .buttonStyle(FrameWorkButtonStyle(role: .primary))
                            }
                            if let onOpenIntelligence {
                                Button(action: onOpenIntelligence) {
                                    Text("Open Intelligence")
                                }
                                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                            }
                        case .analyze, .empty:
                            if let onOpenIntelligence {
                                Button(action: onOpenIntelligence) {
                                    Label("Open Intelligence", systemImage: "sparkles")
                                }
                                .buttonStyle(FrameWorkButtonStyle(role: .primary))
                            }
                            if let onOpenReview, !store.items.isEmpty {
                                Button(action: onOpenReview) {
                                    Text("Open Review")
                                }
                                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                            }
                        case .complete:
                            if let onOpenReview {
                                Button(action: onOpenReview) {
                                    Text("Open Review")
                                }
                                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }

            if snap.failed > 0 {
                Button {
                    store.retryFailed()
                    onOpenReview?()
                } label: {
                    Label("Review failed items (\(snap.failed))", systemImage: "arrow.clockwise")
                }
                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                .accessibilityIdentifier("dashboardRetryFailedButton")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func pipelineSection(_ snap: DashboardSnapshot) -> some View {
        let analyzedCount = snap.inScope - snap.notProcessed
        let columns = Array(
            repeating: GridItem(.flexible(minimum: 110), spacing: 10),
            count: availableWidth >= 820 ? 6 : (availableWidth >= 520 ? 3 : 2)
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("Batch Workflow Pipeline")
                    .font(FrameWorkTypography.sectionTitle)
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: 8)
                Text(snap.inScope == 0
                     ? "No photos in scope"
                     : "\(analyzedCount) of \(snap.inScope) analyzed · \(snap.pendingReview > 0 ? "Awaiting Review decision" : (snap.notProcessed > 0 ? "\(snap.notProcessed) needs analysis" : "Up to date"))")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }

            LazyVGrid(columns: columns, spacing: 10) {
                pipelineTile(
                    "In Scope",
                    value: snap.inScope,
                    subtitle: snap.selectedCount > 0 ? "Current selection" : "None selected",
                    dotColor: snap.inScope > 0 ? palette.accent : palette.textTertiary,
                    surface: snap.inScope > 0 ? palette.selected.opacity(0.45) : palette.insetSurface,
                    borderColor: snap.inScope > 0 ? palette.accent.opacity(0.35) : palette.border
                )
                pipelineTile(
                    "Not Processed",
                    value: snap.notProcessed,
                    subtitle: snap.notProcessed > 0 ? "Needs analysis" : "Queue clear",
                    dotColor: snap.notProcessed > 0 ? palette.textSecondary : palette.textTertiary,
                    surface: palette.insetSurface,
                    borderColor: palette.border
                )
                pipelineTile(
                    "Pending Review",
                    value: snap.pendingReview,
                    subtitle: snap.pendingReview > 0 ? "Needs decision" : "None pending",
                    dotColor: snap.pendingReview > 0 ? palette.warning : palette.textTertiary,
                    surface: snap.pendingReview > 0 ? palette.warningSurface : palette.insetSurface,
                    borderColor: snap.pendingReview > 0 ? palette.warning.opacity(0.4) : palette.border
                )
                pipelineTile(
                    "Applied",
                    value: snap.applied,
                    subtitle: snap.applied > 0 ? "Written to Photos" : "None applied",
                    dotColor: snap.applied > 0 ? palette.success : palette.textTertiary,
                    surface: snap.applied > 0 ? palette.successSurface : palette.insetSurface,
                    borderColor: snap.applied > 0 ? palette.success.opacity(0.35) : palette.border
                )
                pipelineTile(
                    "Skipped",
                    value: snap.skipped,
                    subtitle: snap.skipped > 0 ? "Left untouched" : "None skipped",
                    dotColor: palette.textTertiary,
                    surface: palette.insetSurface,
                    borderColor: palette.border
                )
                pipelineTile(
                    "Failed",
                    value: snap.failed,
                    subtitle: snap.failed > 0 ? "Needs retry" : "No errors",
                    dotColor: snap.failed > 0 ? palette.destructive : palette.textTertiary,
                    surface: snap.failed > 0 ? palette.destructiveSurface : palette.insetSurface,
                    borderColor: snap.failed > 0 ? palette.destructive.opacity(0.4) : palette.border
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func pipelineTile(
        _ title: String,
        value: Int,
        subtitle: String,
        dotColor: Color,
        surface: Color,
        borderColor: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Circle()
                    .fill(dotColor)
                    .frame(width: 6, height: 6)
            }
            Text(value.formatted())
                .font(.title2.weight(.bold).monospacedDigit())
                .foregroundStyle(value > 0 && dotColor == palette.warning ? palette.warning : palette.textPrimary)
                .accessibilityIdentifier("dashboardMetric.\(title)")
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(palette.textTertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(borderColor, lineWidth: 1)
        }
    }

    private func keywordCountsCard(_ counts: [String: Int]) -> some View {
        let top = DashboardSnapshot.topKeywords(counts)
        let maxCount = max(top.map(\.count).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text("Top Keywords in Library")
                    .font(FrameWorkTypography.sectionTitle)
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: 8)
                Text(model.libraryReadError == nil ? "Observed Photos counts" : "Last successful read")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
            }
            if top.isEmpty {
                Text("No observed keyword counts.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            } else {
                VStack(alignment: .leading, spacing: 9) {
                    ForEach(top, id: \.keyword) { entry in
                        let fraction = max(0.03, CGFloat(entry.count) / CGFloat(maxCount))
                        HStack(spacing: 12) {
                            Text(entry.keyword)
                                .font(.callout)
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                                .frame(width: 190, alignment: .leading)
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(palette.insetSurface)
                                        .frame(height: 8)
                                    Capsule()
                                        .fill(palette.accent)
                                        .frame(width: geometry.size.width * fraction, height: 8)
                                }
                                .frame(maxHeight: .infinity)
                            }
                            .frame(minHeight: 12, maxHeight: 12)
                            Text(entry.count.formatted())
                                .font(.callout.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func quickActionsCard(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Quick Actions & Batch Reset")
                    .font(FrameWorkTypography.sectionTitle)
                    .foregroundStyle(palette.textPrimary)
                Text("Jump directly into analysis or review, or clear the current review batch.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }

            HStack(spacing: 8) {
                if let onOpenIntelligence {
                    Button(action: onOpenIntelligence) {
                        Label("Intelligence", systemImage: "sparkles")
                    }
                    .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                }
                if let onOpenReview {
                    Button(action: onOpenReview) {
                        Label("Review Center", systemImage: "checklist")
                    }
                    .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                }
                Spacer(minLength: 0)
            }

            Divider()

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Clear Active Batch")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(store.items.isEmpty ? palette.textTertiary : palette.destructive)
                    Text(store.items.isEmpty
                         ? "No active review items to clear."
                         : "Removes \(store.items.count) review \(store.items.count == 1 ? "item" : "items") without modifying Photos.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer(minLength: 8)
                Button("Clear Batch", role: .destructive) { confirmingClear = true }
                    .buttonStyle(FrameWorkButtonStyle(role: .destructive))
                    .disabled(store.items.isEmpty)
            }
            .padding(10)
            .background(
                store.items.isEmpty ? palette.insetSurface : palette.destructiveSurface.opacity(0.65),
                in: RoundedRectangle(cornerRadius: FrameWorkRadius.control)
            )
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(
                        store.items.isEmpty ? palette.border : palette.destructive.opacity(0.32),
                        lineWidth: 1
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(16)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func failureSection(_ failures: [DashboardFailure]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Needs Attention (\(failures.count))")
                .font(.callout.weight(.semibold))
                .foregroundStyle(palette.textPrimary)
            ForEach(failures) { failure in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(palette.warning)
                        .font(.caption)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(shortID(failure.assetID))
                                .font(.caption.monospaced())
                                .foregroundStyle(palette.textSecondary)
                            Text(failure.category.rawValue)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(palette.insetSurface, in: Capsule())
                        }
                        Text(failure.message)
                            .font(.caption)
                            .foregroundStyle(palette.textPrimary)
                    }
                    Spacer()
                }
                .padding(8)
                .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: 6))
            }
        }
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.destructive.opacity(0.35), lineWidth: 1)
        }
    }
}

private func shortID(_ id: String) -> String {
    let uuid = ThumbnailLoader.assetUUID(from: id)
    return uuid.count > 12 ? String(uuid.prefix(8)) + "…" : uuid
}
