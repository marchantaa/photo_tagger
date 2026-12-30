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

    private var snapshot: DashboardSnapshot {
        DashboardSnapshot.make(
            selectedIDs: model.items.map(\.id),
            reviewItems: store.items
        )
    }

    var body: some View {
        let snap = snapshot
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header(snap)
                libraryContext
                Divider()
                Text("Work set metrics").font(FrameWorkTypography.sectionTitle)
                metricsGrid(snap)
                nextAction(snap)
                if !snap.auditIDs.isEmpty { auditStrip(snap) }
                if let library = model.library {
                    keywordCounts(library.counts)
                }
                if !snap.failures.isEmpty {
                    failureSection(snap.failures)
                }
            }
            .padding(16)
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
        VStack(alignment: .leading, spacing: 2) {
            Text("Dashboard").font(.title2.bold())
            Text(snap.inScope == 0
                 ? "Select photos in Photos and analyze them in Intelligence to start a batch."
                 : "Counts cover the current Photos selection and active review batch, counting each photo once.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func metricsGrid(_ snap: DashboardSnapshot) -> some View {
        let columns = [GridItem(.adaptive(minimum: 120, maximum: 180), spacing: 10)]
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            metricTile("In Scope", value: snap.inScope, systemImage: "square.stack", tint: .primary)
            metricTile("Not Processed", value: snap.notProcessed, systemImage: "clock", tint: .secondary)
            metricTile("Pending Review", value: snap.pendingReview, systemImage: "checklist", tint: snap.pendingReview > 0 ? .orange : .secondary)
            metricTile("Applied", value: snap.applied, systemImage: "checkmark.circle", tint: snap.applied > 0 ? .green : .secondary)
            metricTile("Skipped", value: snap.skipped, systemImage: "forward", tint: .secondary)
            metricTile("Failed", value: snap.failed, systemImage: "exclamationmark.triangle", tint: snap.failed > 0 ? .orange : .secondary)
        }
    }

    private func metricTile(_ title: String, value: Int, systemImage: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } icon: {
                Image(systemName: systemImage)
                    .foregroundStyle(tint)
            }
            Text(value.formatted())
                .font(.title2.weight(.semibold).monospacedDigit())
                .accessibilityIdentifier("dashboardMetric.\(title)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }

    private var libraryContext: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label("Library context", systemImage: "photo.stack")
                .font(FrameWorkTypography.sectionTitle)
            Text(URL(fileURLWithPath: model.libraryPath).lastPathComponent)
                .font(.callout.weight(.medium))
                .textSelection(.enabled)
            if let error = model.libraryReadError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.secondary)
            } else if let library = model.library {
                Text("\(library.counts.count.formatted()) observed keywords")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text(model.hasAttemptedLibraryRead ? "Library counts unavailable" : "Loading library counts…")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
    }

    private func nextAction(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Next action").font(FrameWorkTypography.sectionTitle)
            switch snap.nextAction {
            case .review:
                Text(snap.needsVerification > 0
                     ? "\(snap.needsVerification) photos need verification in Review."
                     : "Review pending decisions and any failed changes.")
                    .font(.callout).foregroundStyle(.secondary)
            case .analyze:
                Text("\(snap.notProcessed) selected photos have no review item yet.")
                    .font(.callout).foregroundStyle(.secondary)
            case .complete:
                Text("No pending review or unprocessed photos in this work set.")
                    .font(.callout).foregroundStyle(.secondary)
            case .empty:
                Text("Select photos in Photos to start a work set.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                switch snap.nextAction {
                case .review:
                    if let onOpenReview {
                        Button(action: onOpenReview) { Label("Open Review", systemImage: "checklist") }
                            .buttonStyle(FrameWorkButtonStyle(role: .primary))
                    }
                case .analyze, .empty:
                    if let onOpenIntelligence {
                        Button(action: onOpenIntelligence) { Label("Open Intelligence", systemImage: "sparkles") }
                            .buttonStyle(FrameWorkButtonStyle(role: .primary))
                    }
                case .complete:
                    EmptyView()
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
                Spacer(minLength: 0)
                if !store.items.isEmpty {
                    Button("Clear Batch", role: .destructive) { confirmingClear = true }
                        .buttonStyle(FrameWorkButtonStyle(role: .destructive))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func auditStrip(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Work set photos").font(FrameWorkTypography.sectionTitle)
            Text("\(snap.selectedCount) selected in Photos · \(snap.reviewCount) in Review")
                .font(.caption).foregroundStyle(.secondary)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Array(snap.auditIDs.prefix(12).enumerated()), id: \.element) { index, id in
                        VStack(spacing: 4) {
                            Group {
                                if let image = model.selectionThumbnails.first(where: { $0.id == id })?.image
                                    ?? model.thumbnail(for: id) {
                                    Image(nsImage: image).resizable().scaledToFill()
                                } else {
                                    Image(systemName: "photo").foregroundStyle(.secondary)
                                }
                            }
                            .frame(width: 76, height: 54)
                            .clipped()
                            .background(.quaternary.opacity(0.3))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            Text("Photo \(index + 1)").font(.caption2)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if snap.auditIDs.count > 12 {
                        Text("+\(snap.auditIDs.count - 12) more").font(.caption)
                    }
                }
            }
        }
    }

    private func keywordCounts(_ counts: [String: Int]) -> some View {
        let top = DashboardSnapshot.topKeywords(counts)
        let maxCount = max(top.map(\.count).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Top library keywords").font(FrameWorkTypography.sectionTitle)
            if top.isEmpty {
                Text("No observed keyword counts.").font(.caption).foregroundStyle(.secondary)
            } else {
                Text(model.libraryReadError == nil
                     ? "Photo counts from the latest library read."
                     : "Showing counts from the last successful library read.")
                    .font(.caption).foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(top, id: \.keyword) { entry in
                        let fraction = max(0.03, CGFloat(entry.count) / CGFloat(maxCount))
                        HStack(spacing: 12) {
                            Text(entry.keyword)
                                .font(.callout)
                                .lineLimit(1)
                                .frame(width: 210, alignment: .leading)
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
                            .frame(maxWidth: 420, minHeight: 12, maxHeight: 12)
                            Text(entry.count.formatted())
                                .font(.callout.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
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
            ForEach(failures) { failure in
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                        .font(.caption)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(shortID(failure.assetID))
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                            Text(failure.category.rawValue)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(.quaternary.opacity(0.6), in: Capsule())
                        }
                        Text(failure.message)
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                    Spacer()
                }
                .padding(8)
                .background(.quaternary.opacity(0.2), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }
}

private func shortID(_ id: String) -> String {
    let uuid = ThumbnailLoader.assetUUID(from: id)
    return uuid.count > 12 ? String(uuid.prefix(8)) + "…" : uuid
}
