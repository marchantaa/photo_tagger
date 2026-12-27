import SwiftUI

// MARK: - Intelligence mode (read-only preview) -----------------------------------
//
// Runs on-device Apple Vision classification on the currently selected Photos items
// and maps detections onto the user's existing Photos keyword vocabulary.
// Strictly read-only: never writes keywords, titles, or captions to Photos, and
// never uploads media off the Mac.

struct IntelligenceModeView: View {
    @EnvironmentObject private var model: TaggerModel
    var personalization: PersonalizationStore? = nil
    var onSendToReview: (([PhotoAnalysisProposal]) -> Void)? = nil
    @State private var proposals: [PhotoAnalysisProposal] = []
    @State private var failures: [String: String] = [:]
    @State private var isAnalyzing = false
    @State private var analyzedSelectionIDs: [String] = []
    @State private var analysisTask: Task<Void, Never>?

    private let engine = IntelligenceEngine(
        provider: CompositeRecognitionProvider(providers: [AppleVisionProvider(), VisionOCRProvider()])
    )

    private var selectionIDs: [String] { model.items.map(\.id) }
    private var hasStaleResults: Bool {
        (!proposals.isEmpty || !failures.isEmpty) && analyzedSelectionIDs != selectionIDs
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onDisappear {
            analysisTask?.cancel()
            analysisTask = nil
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("Intelligence").font(.title2.bold())
                    Text("On-Device · Read-Only")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(.quaternary.opacity(0.6), in: Capsule())
                }
                Text("Matches Apple Vision + OCR detections to your existing Photos keywords. Nothing is written to Photos.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let onSendToReview, !proposals.isEmpty {
                Button {
                    onSendToReview(proposals)
                } label: {
                    Label("Send to Review", systemImage: "checklist")
                }
                .disabled(isAnalyzing)
                .accessibilityIdentifier("intelligenceSendToReviewButton")
                .help("Open these proposals in Review Center to accept, reject, edit, and apply.")
            }

            Button {
                analyzeSelection()
            } label: {
                if isAnalyzing {
                    ProgressView().controlSize(.small)
                } else {
                    Label("Analyze Selection", systemImage: "sparkles")
                }
            }
            .disabled(isAnalyzing || model.items.isEmpty)
            .accessibilityIdentifier("intelligenceAnalyzeButton")
            .help("Run on-device Vision classification on the photos currently selected in Photos.")
        }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if model.items.isEmpty {
            emptyState(
                icon: "photo.on.rectangle.angled",
                title: "Select photos in Photos to analyze",
                message: "Select one or more photos in Apple Photos, then click Analyze Selection. Proposals stay read-only until Review Center is added."
            )
        } else if isAnalyzing {
            VStack(spacing: 10) {
                ProgressView("Analyzing \(model.items.count) selected \(model.items.count == 1 ? "photo" : "photos") on-device…")
                Text("Running Apple Vision classification against \(model.allKeywords.count) existing keywords.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if proposals.isEmpty && failures.isEmpty {
            emptyState(
                icon: "sparkles",
                title: "\(model.items.count) \(model.items.count == 1 ? "photo" : "photos") ready to analyze",
                message: "Click Analyze Selection to see matched existing keywords (with confidence and provenance) plus any unmapped detections."
            )
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if hasStaleResults {
                        Label {
                            Text("Photos selection changed. Click Analyze Selection to refresh.")
                                .foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: "info.circle").foregroundStyle(.secondary)
                        }
                        .font(.caption)
                    }

                    ForEach(analyzedSelectionIDs, id: \.self) { assetID in
                        if let proposal = proposals.first(where: { $0.assetID == assetID }) {
                            ProposalCard(proposal: proposal, thumbnail: model.thumbnail(for: assetID))
                        } else if let error = failures[assetID] {
                            FailureCard(assetID: assetID, message: error, thumbnail: model.thumbnail(for: assetID))
                        }
                    }
                }
            }
        }
    }

    private func emptyState(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(title)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("intelligenceEmptyStateTitle")
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
                .accessibilityIdentifier("intelligenceEmptyStateMessage")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Action

    @MainActor
    private func analyzeSelection() {
        analysisTask?.cancel()
        let snapshotIDs = selectionIDs
        let vocabulary = model.allKeywords
        let inputs = snapshotIDs.map { id in
            AnalysisInput(assetID: id, image: model.cgImage(for: id))
        }
        isAnalyzing = true
        proposals = []
        failures = [:]
        analyzedSelectionIDs = snapshotIDs

        analysisTask = Task { @MainActor in
            var newProposals: [PhotoAnalysisProposal] = []
            var newFailures: [String: String] = [:]

            for input in inputs {
                if Task.isCancelled { return }
                do {
                    let rawProposal = try await engine.analyze(input, vocabulary: vocabulary)
                    let proposal = personalization?.apply(to: rawProposal) ?? rawProposal
                    newProposals.append(proposal)
                } catch let error as RecognitionError {
                    newFailures[input.assetID] = error.message
                } catch {
                    newFailures[input.assetID] = error.localizedDescription
                }
            }

            guard !Task.isCancelled else { return }
            proposals = newProposals
            failures = newFailures
            isAnalyzing = false
            analysisTask = nil
        }
    }
}

// MARK: - Result cards ------------------------------------------------------------

private struct ProposalCard: View {
    let proposal: PhotoAnalysisProposal
    let thumbnail: NSImage?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            thumbnailView(thumbnail)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(shortID(proposal.assetID))
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Apple Vision")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                if proposal.keywordProposals.isEmpty {
                    Text("No existing Photos keywords matched.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(proposal.keywordProposals) { item in
                            KeywordProposalRow(proposal: item)
                        }
                    }
                }

                if !proposal.unmappedDetections.isEmpty {
                    DisclosureGroup("Not in your Photos keywords (\(proposal.unmappedDetections.count))") {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(proposal.unmappedDetections.prefix(12).enumerated()), id: \.offset) { _, det in
                                HStack {
                                    Text(det.label)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text(percent(det.confidence))
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                        .padding(.top, 2)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct KeywordProposalRow: View {
    let proposal: KeywordProposal

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: proposal.needsReview ? "exclamationmark.triangle" : "checkmark.circle")
                .foregroundStyle(proposal.needsReview ? .orange : .green)
                .font(.caption)
                .accessibilityHidden(true)

            Text(proposal.keyword)
                .font(.callout.weight(.medium))

            if let topProv = proposal.provenance.first {
                Text("(\(topProv.rawLabel))")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }

            Spacer()

            Text(proposal.needsReview ? "Review" : "High")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)

            Text(percent(proposal.confidence))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .help(proposal.provenance.map { "\($0.providerName): \($0.rawLabel) (\(percent($0.confidence)))" }.joined(separator: "\n"))
    }
}

private struct FailureCard: View {
    let assetID: String
    let message: String
    let thumbnail: NSImage?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            thumbnailView(thumbnail)
            VStack(alignment: .leading, spacing: 4) {
                Text(shortID(assetID))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                Label {
                    Text(message).foregroundStyle(.primary)
                } icon: {
                    Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
                }
                .font(.callout)
            }
            Spacer()
        }
        .padding(10)
        .background(.quaternary.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }
}

private func thumbnailView(_ image: NSImage?) -> some View {
    Group {
        if let image {
            Image(nsImage: image)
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
}

private func shortID(_ id: String) -> String {
    let uuid = ThumbnailLoader.assetUUID(from: id)
    return uuid.count > 12 ? String(uuid.prefix(8)) + "…" : uuid
}

private func percent(_ score: Double) -> String {
    "\(Int((score * 100).rounded()))%"
}
