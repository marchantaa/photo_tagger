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

    static func make(selectedIDs: [String], reviewItems: [ReviewItem]) -> DashboardSnapshot {
        let reviewedSet = Set(reviewItems.map(\.assetID))
        let notProcessed = selectedIDs.filter { !reviewedSet.contains($0) }.count

        var pending = 0
        var applied = 0
        var skipped = 0
        var failures: [DashboardFailure] = []

        for item in reviewItems {
            switch item.outcome {
            case .pending, .uncertain: pending += 1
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

        let inScope = reviewItems.count + notProcessed
        return DashboardSnapshot(
            inScope: inScope,
            notProcessed: notProcessed,
            pendingReview: pending,
            applied: applied,
            skipped: skipped,
            failed: failures.count,
            failures: failures
        )
    }
}

struct DashboardView: View {
    @EnvironmentObject private var model: TaggerModel
    let store: ReviewBatchStore
    var onOpenIntelligence: (() -> Void)? = nil
    var onOpenReview: (() -> Void)? = nil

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
                Divider()
                metricsGrid(snap)
                actionRow(snap)
                if !snap.failures.isEmpty {
                    failureSection(snap.failures)
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func header(_ snap: DashboardSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Dashboard").font(.title2.bold())
            Text(snap.inScope == 0
                 ? "Select photos in Photos and analyze them in Intelligence to start a batch."
                 : "Live totals across your current Photos selection and active review batch.")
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

    private func actionRow(_ snap: DashboardSnapshot) -> some View {
        HStack(spacing: 8) {
            if let onOpenIntelligence {
                Button { onOpenIntelligence() } label: {
                    Label("Open Intelligence", systemImage: "sparkles")
                }
            }
            if let onOpenReview, !store.items.isEmpty {
                Button { onOpenReview() } label: {
                    Label("Open Review", systemImage: "checklist")
                }
            }
            if snap.failed > 0 {
                Button {
                    store.retryFailed()
                    onOpenReview?()
                } label: {
                    Label("Retry Failed (\(snap.failed))", systemImage: "arrow.clockwise")
                }
                .accessibilityIdentifier("dashboardRetryFailedButton")
            }
            Spacer()
            if !store.items.isEmpty {
                Button("Clear Batch") {
                    store.clear()
                }
                .controlSize(.small)
            }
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
