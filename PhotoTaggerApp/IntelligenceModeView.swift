import SwiftUI
import AppKit

// MARK: - Intelligence mode (read-only preview) -----------------------------------
//
// Runs on-device Apple Vision classification + OCR on the currently selected Photos items
// and maps detections onto the user's existing Photos keyword vocabulary.
// Strictly read-only: never writes keywords, titles, or captions to Photos, and
// never uploads media off the Mac.

struct IntelligenceModeView: View {
    @EnvironmentObject private var model: TaggerModel
    @Environment(\.frameWorkPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    var personalization: PersonalizationStore? = nil
    var onSendToReview: (([PhotoAnalysisProposal]) -> Void)? = nil
    @State private var proposals: [PhotoAnalysisProposal] = []
    @State private var failures: [String: String] = [:]
    @State private var isAnalyzing = false
    @State private var analyzedSelectionIDs: [String] = []
    @State private var analysisTask: Task<Void, Never>?
    @State private var previewAssetID: String?

    private var engine: IntelligenceEngine {
        #if DEBUG
        if model.nativeQAReady && ProcessInfo.processInfo.arguments.contains("-intelligenceEvidenceFixture") {
            return IntelligenceEngine(provider: IntelligenceEvidenceFixtureProvider())
        }
        #endif
        return IntelligenceEngine(provider: CompositeRecognitionProvider(providers: [AppleVisionProvider(), VisionOCRProvider()]))
    }

    private var selectionIDs: [String] { model.items.map(\.id) }
    private var previewIDs: [String] {
        analyzedSelectionIDs.isEmpty ? selectionIDs : analyzedSelectionIDs
    }
    private var displayedID: String? {
        if let previewAssetID, previewIDs.contains(previewAssetID) { return previewAssetID }
        return previewIDs.first
    }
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
            isAnalyzing = false
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("Intelligence").font(.title2.bold())
                    Text("On-Device")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(palette.insetSurface, in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(palette.border, lineWidth: 1)
                        }
                    Text("Read-Only")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.success)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(palette.successSurface, in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(palette.success.opacity(0.35), lineWidth: 1)
                        }
                }
                Text("Matches Apple Vision + OCR detections to your existing Photos keywords. Nothing is written to Photos.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }

            Spacer()

            if !proposals.isEmpty {
                Button {
                    copyAnalysisLog()
                } label: {
                    Label("Copy Analysis Log", systemImage: "doc.on.clipboard")
                }
                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                .disabled(isAnalyzing)
                .accessibilityIdentifier("intelligenceCopyLogButton")
                .help("Copy raw detections, matched proposals, and unmapped signals as JSON for offline evaluation.")
            }

            if let onSendToReview, !proposals.isEmpty {
                Button {
                    onSendToReview(proposals)
                } label: {
                    Label("Send All to Review", systemImage: "checklist")
                }
                .buttonStyle(FrameWorkButtonStyle(role: .secondary))
                .disabled(isAnalyzing || hasStaleResults)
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
            .buttonStyle(FrameWorkButtonStyle(role: .primary))
            .disabled(isAnalyzing || model.items.isEmpty || model.selectionReadState != .valid)
            .accessibilityIdentifier("intelligenceAnalyzeButton")
            .help("Run on-device Vision classification on the photos currently selected in Photos.")
        }
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if previewIDs.isEmpty {
            emptyState(
                icon: "photo.on.rectangle.angled",
                title: "Select photos in Photos to analyze",
                message: "Select photos in Apple Photos, then click Analyze Selection. Analysis stays on this Mac."
            )
        } else {
            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: FrameWorkSpacing.large) {
                        if hasStaleResults {
                            Label("Photos selection changed. Analyze again to update these results.", systemImage: "info.circle")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        if geometry.size.width >= 760 {
                            HStack(alignment: .top, spacing: 20) {
                                previewPanel.frame(width: min(380, geometry.size.width * 0.43))
                                evidencePanel.frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                        } else {
                            VStack(alignment: .leading, spacing: 16) {
                                previewPanel
                                evidencePanel
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func previewImage(for id: String) -> NSImage? {
        model.selectionThumbnails.first(where: { $0.id == id })?.image ?? model.thumbnail(for: id)
    }

    private var previewPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(analyzedSelectionIDs.isEmpty ? "ANALYZED PHOTO" : "ANALYZED PHOTO")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                Spacer()
                if let id = displayedID {
                    Text(shortID(id))
                        .font(.caption.monospaced())
                        .foregroundStyle(palette.textTertiary)
                }
            }
            let loupeBg = colorScheme == .dark
                ? Color(red: 12.0 / 255, green: 14.0 / 255, blue: 18.0 / 255)
                : Color(red: 25.0 / 255, green: 29.0 / 255, blue: 36.0 / 255)
            VStack(spacing: 0) {
                Group {
                    if let id = displayedID, let image = previewImage(for: id) {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFit()
                            .accessibilityLabel("Preview of selected photo")
                    } else {
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundStyle(Color.white.opacity(0.45))
                            .accessibilityLabel("Photo preview unavailable")
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 260)
                .background(loupeBg)

                HStack(spacing: 8) {
                    Text("Apple Vision + OCR")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text("100% Local")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.success)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(palette.successSurface, in: Capsule())
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(palette.surface)
            }
            .clipShape(RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(palette.border, lineWidth: 1)
            }

            if previewIDs.count > 1 {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(previewIDs, id: \.self) { id in
                            Button {
                                previewAssetID = id
                            } label: {
                                Text("\(previewIDs.firstIndex(of: id)! + 1)")
                                    .font(.caption.monospacedDigit())
                                    .frame(width: 30, height: 26)
                                    .background(id == displayedID ? palette.selected : palette.insetSurface, in: RoundedRectangle(cornerRadius: 5))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 5)
                                            .strokeBorder(id == displayedID ? palette.accent.opacity(0.55) : palette.border, lineWidth: 1)
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Photo \(previewIDs.firstIndex(of: id)! + 1)")
                            .accessibilityValue(id == displayedID ? "Selected" : "Not selected")
                        }
                    }
                }
                Text("\(previewIDs.count) photos · Preview selection only")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }

            analysisProvenanceCard
        }
    }

    private var analysisProvenanceCard: some View {
        let activeProposal = displayedID.flatMap { id in proposals.first(where: { $0.assetID == id }) }
        let activeFailure = displayedID.flatMap { failures[$0] }
        let statusText: String = {
            if isAnalyzing { return "Analyzing…" }
            if activeFailure != nil { return "Error" }
            if activeProposal != nil { return "Observed" }
            return "Ready"
        }()
        let statusColor: Color = {
            if isAnalyzing { return palette.accentText }
            if activeFailure != nil { return palette.destructive }
            if activeProposal != nil { return palette.accentText }
            return palette.textSecondary
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Analysis Provenance")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text(statusText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(statusColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(palette.insetSurface, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(palette.border, lineWidth: 1)
                    }
            }
            Divider()
            VStack(spacing: 5) {
                provenanceRow("Asset", value: displayedID.map(shortID) ?? "—", monospaced: true)
                provenanceRow(
                    "Matched Tags",
                    value: activeProposal.map { "\($0.keywordProposals.count) of \(model.allKeywords.count)" } ?? "— of \(model.allKeywords.count)"
                )
                provenanceRow(
                    "Unmapped",
                    value: activeProposal.map { "\($0.unmappedDetections.count) detections" } ?? "—",
                    valueColor: (activeProposal?.unmappedDetections.count ?? 0) > 0 ? palette.warning : palette.textSecondary
                )
                provenanceRow("Photos Write", value: "None (Read-Only)", valueColor: palette.success)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func provenanceRow(_ label: String, value: String, monospaced: Bool = false, valueColor: Color? = nil) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(palette.textTertiary)
            Spacer(minLength: 4)
            Text(value)
                .font(monospaced ? .caption.monospaced() : .caption.weight(.medium))
                .foregroundStyle(valueColor ?? palette.textPrimary)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var evidencePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Evidence and proposals").font(FrameWorkTypography.sectionTitle)
            if isAnalyzing {
                ProgressView("Analyzing on-device…")
            } else if let id = displayedID, let proposal = proposals.first(where: { $0.assetID == id }) {
                ProposalCard(
                    proposal: proposal,
                    thumbnail: nil,
                    vocabulary: model.allKeywords,
                    onMapAlias: personalization == nil ? nil : { rawLabel, keyword in
                        teachAlias(rawLabel: rawLabel, keyword: keyword)
                    }
                )
            } else if let id = displayedID, let error = failures[id] {
                FailureCard(assetID: id, message: error, thumbnail: nil)
            } else {
                Text("Analyze Selection to see matched keywords, their evidence and unmatched detections.")
                    .foregroundStyle(.secondary)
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

    // MARK: Actions

    @MainActor
    private func copyAnalysisLog() {
        struct EvalPayload: Encodable {
            let exportedAt: Date
            let vocabularyCount: Int
            let proposals: [PhotoAnalysisProposal]
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let payload = EvalPayload(
            exportedAt: Date(),
            vocabularyCount: model.allKeywords.count,
            proposals: proposals
        )
        guard let data = try? encoder.encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(json, forType: .string)
    }

    @MainActor
    private func teachAlias(rawLabel: String, keyword: String) {
        guard let personalization else { return }
        personalization.setAlias(rawLabel: rawLabel, keyword: keyword)
        let normLabel = VocabularyMatcher.normalize(rawLabel)

        // Immediately promote matching unmapped detections in the current view.
        proposals = proposals.map { proposal in
            let matching = proposal.unmappedDetections.filter { VocabularyMatcher.normalize($0.label) == normLabel }
            guard !matching.isEmpty else { return proposal }

            var updated = proposal
            updated.unmappedDetections.removeAll { VocabularyMatcher.normalize($0.label) == normLabel }
            for det in matching {
                let prov = SignalProvenance(
                    providerID: det.providerID ?? proposal.providerID,
                    providerName: det.providerName ?? "Custom Alias",
                    rawLabel: det.label,
                    confidence: det.confidence,
                    note: "Mapped via custom alias “\(det.label)” → “\(keyword)”"
                )
                if let idx = updated.keywordProposals.firstIndex(where: { $0.keyword == keyword }) {
                    updated.keywordProposals[idx].confidence = max(updated.keywordProposals[idx].confidence, det.confidence)
                    updated.keywordProposals[idx].level = ConfidenceLevel.classify(updated.keywordProposals[idx].confidence)
                    updated.keywordProposals[idx].provenance.append(prov)
                } else {
                    updated.keywordProposals.append(KeywordProposal(
                        keyword: keyword,
                        confidence: det.confidence,
                        level: ConfidenceLevel.classify(det.confidence),
                        provenance: [prov]
                    ))
                }
            }
            updated.keywordProposals.sort { a, b in
                if a.confidence != b.confidence { return a.confidence > b.confidence }
                return a.keyword.localizedCaseInsensitiveCompare(b.keyword) == .orderedAscending
            }
            return personalization.apply(to: updated)
        }
    }

    @MainActor
    private func analyzeSelection() {
        analysisTask?.cancel()
        let snapshotIDs = selectionIDs
        let vocabulary = model.allKeywords
        let aliases = personalization?.aliasMap ?? [:]
        let inputs = snapshotIDs.map { id in
            AnalysisInput(assetID: id, image: model.cgImage(for: id))
        }
        isAnalyzing = true
        proposals = []
        failures = [:]
        analyzedSelectionIDs = snapshotIDs
        previewAssetID = snapshotIDs.first

        analysisTask = Task { @MainActor in
            var newProposals: [PhotoAnalysisProposal] = []
            var newFailures: [String: String] = [:]

            for input in inputs {
                if Task.isCancelled { return }
                do {
                    let rawProposal = try await engine.analyze(input, vocabulary: vocabulary, aliases: aliases)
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

#if DEBUG
/// Deterministic evidence for isolated layout testing. Never used with the live library.
private struct IntelligenceEvidenceFixtureProvider: RecognitionProvider {
    let id = "qa.intelligence.evidence"
    let displayName = "Synthetic evidence"
    let runsOnDevice = true

    func analyze(_ input: AnalysisInput, vocabulary: [String]) async throws -> RawRecognitionResult {
        guard let keyword = vocabulary.max(by: { $0.count < $1.count }) else {
            return RawRecognitionResult()
        }
        return RawRecognitionResult(detections: [
            RawDetection(label: keyword, confidence: 0.82, note: "Synthetic classification",
                         providerID: "qa.vision", providerName: "Synthetic Vision"),
            RawDetection(label: keyword, confidence: 0.61, note: "Synthetic recognized text",
                         providerID: "qa.ocr", providerName: "Synthetic OCR"),
            RawDetection(label: "Long unmatched synthetic text for evidence layout", confidence: 0.67,
                         providerID: "qa.ocr", providerName: "Synthetic OCR")
        ])
    }
}
#endif

// MARK: - Result cards ------------------------------------------------------------

private enum UnmappedFilter: String, CaseIterable, Identifiable {
    case all
    case ocrText
    case handlesOrURLs

    var id: Self { self }

    func matches(_ det: RawDetection) -> Bool {
        switch self {
        case .all:
            return true
        case .ocrText:
            let lower = det.label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let isHandleOrURL = lower.hasPrefix("@") || lower.contains("http") || lower.contains(".com") || lower.contains(".org") || lower.contains(".net") || lower.contains("www.")
            let isOCR = (det.providerName ?? "").localizedCaseInsensitiveContains("ocr") || (det.providerID ?? "").localizedCaseInsensitiveContains("ocr")
            return isOCR && !isHandleOrURL
        case .handlesOrURLs:
            let lower = det.label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return lower.hasPrefix("@") || lower.contains("http") || lower.contains(".com") || lower.contains(".org") || lower.contains(".net") || lower.contains("www.")
        }
    }

    func sourceTag(for det: RawDetection) -> String {
        let lower = det.label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower.hasPrefix("@") { return "Handle / OCR" }
        if lower.contains("http") || lower.contains(".com") || lower.contains(".org") || lower.contains(".net") || lower.contains("www.") {
            return "URL / OCR"
        }
        if (det.providerName ?? "").localizedCaseInsensitiveContains("ocr") || (det.providerID ?? "").localizedCaseInsensitiveContains("ocr") {
            return "OCR Text"
        }
        return det.providerName ?? "Vision"
    }
}

private struct ProposalCard: View {
    let proposal: PhotoAnalysisProposal
    let thumbnail: NSImage?
    let vocabulary: [String]
    var onMapAlias: ((String, String) -> Void)? = nil
    @Environment(\.frameWorkPalette) private var palette
    @State private var unmappedFilter: UnmappedFilter = .all

    private var filteredDetections: [RawDetection] {
        proposal.unmappedDetections.filter { unmappedFilter.matches($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Card 1: Matched Photos Keywords
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("Matched Photos Keywords")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("\(proposal.keywordProposals.count) on \(shortID(proposal.assetID))")
                        .font(.caption2.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(palette.insetSurface, in: Capsule())
                    Spacer()
                    Text("Read-only analysis")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.success)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(palette.successSurface, in: Capsule())
                }

                if proposal.keywordProposals.isEmpty {
                    Text("Observed for \(shortID(proposal.assetID)): No existing Photos keywords matched. Map any detection below to an existing keyword or alias so future photos match automatically.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.insetSurface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                        .overlay {
                            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                                .strokeBorder(palette.border, lineWidth: 1)
                        }
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(proposal.keywordProposals) { item in
                            KeywordProposalRow(proposal: item)
                        }
                    }
                }
            }
            .padding(14)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(palette.border, lineWidth: 1)
            }

            // Card 2: Not in your Photos keywords (Tabular)
            if !proposal.unmappedDetections.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Text("Not in your Photos keywords")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text("\(proposal.unmappedDetections.count) detections")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.warning)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(palette.warningSurface, in: Capsule())
                        Spacer(minLength: 8)
                        HStack(spacing: 4) {
                            filterPill(.all, title: "All (\(proposal.unmappedDetections.count))")
                            filterPill(.ocrText, title: "OCR Text")
                            filterPill(.handlesOrURLs, title: "Handles / URLs")
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)

                    Divider()

                    // Column header row
                    HStack(spacing: 10) {
                        Text("RAW VISION / OCR DETECTION")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("SOURCE")
                            .frame(width: 110, alignment: .trailing)
                        Text("CONF.")
                            .frame(width: 48, alignment: .trailing)
                        Text("ACTION")
                            .frame(width: 72, alignment: .trailing)
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.textTertiary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(palette.insetSurface.opacity(0.65))

                    Divider()

                    let shown = filteredDetections
                    if shown.isEmpty {
                        Text("No detections match this filter.")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .padding(14)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(shown.prefix(40).enumerated()), id: \.offset) { index, det in
                                HStack(spacing: 10) {
                                    Text(det.label)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(2)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(UnmappedFilter.all.sourceTag(for: det))
                                        .font(.caption2)
                                        .foregroundStyle(palette.textTertiary)
                                        .lineLimit(1)
                                        .frame(width: 110, alignment: .trailing)
                                    Text(percent(det.confidence))
                                        .font(.caption2.monospacedDigit().weight(.semibold))
                                        .foregroundStyle(palette.success)
                                        .frame(width: 48, alignment: .trailing)
                                    Group {
                                        if let onMapAlias, !vocabulary.isEmpty {
                                            Menu("Map…") {
                                                ForEach(vocabulary, id: \.self) { kw in
                                                    Button(kw) {
                                                        onMapAlias(det.label, kw)
                                                    }
                                                }
                                            }
                                            .menuStyle(.borderlessButton)
                                            .font(.caption2.weight(.semibold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(palette.control, in: RoundedRectangle(cornerRadius: 5))
                                            .overlay {
                                                RoundedRectangle(cornerRadius: 5)
                                                    .strokeBorder(palette.border, lineWidth: 1)
                                            }
                                            .help("Teach Intelligence to map “\(det.label)” to an existing Photos keyword.")
                                        } else {
                                            Text("—")
                                                .font(.caption2)
                                                .foregroundStyle(palette.textTertiary)
                                        }
                                    }
                                    .frame(width: 72, alignment: .trailing)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)

                                if index < min(shown.count, 40) - 1 {
                                    Divider()
                                        .opacity(0.6)
                                }
                            }
                        }
                        if shown.count > 40 {
                            Divider()
                            Text("Showing first 40 of \(shown.count) detections.")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                        }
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
    }

    private func filterPill(_ option: UnmappedFilter, title: String) -> some View {
        let isSelected = unmappedFilter == option
        return Button {
            unmappedFilter = option
        } label: {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(isSelected ? Color.white : palette.textSecondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(isSelected ? palette.accent : palette.insetSurface, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(isSelected ? .clear : palette.border, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }
}

private struct KeywordProposalRow: View {
    let proposal: KeywordProposal
    @Environment(\.frameWorkPalette) private var palette

    private var barColor: Color {
        if proposal.confidence >= 0.8 { return palette.success }
        if proposal.confidence >= 0.6 { return palette.accent }
        return palette.warning
    }

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(proposal.provenance.enumerated()), id: \.offset) { _, signal in
                    Text("\(signal.providerName) · \(percent(signal.confidence)) detection confidence")
                        .font(.caption)
                        .foregroundStyle(palette.textPrimary)
                    Text(signal.rawLabel)
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                    if let note = signal.note {
                        Text(note).font(.caption).foregroundStyle(palette.textTertiary)
                    }
                }
            }
            .padding(.leading, 8)
            .padding(.top, 4)
        } label: {
            HStack(spacing: 10) {
                Text(proposal.keyword)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: 8)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.insetSurface)
                        .frame(width: 68, height: 6)
                    Capsule()
                        .fill(barColor)
                        .frame(width: max(4, 68 * min(1, CGFloat(proposal.confidence))), height: 6)
                }
                Text(percent(proposal.confidence))
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(barColor)
                    .frame(minWidth: 34, alignment: .trailing)
                Text(proposal.needsReview ? "Review" : "High")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(proposal.needsReview ? palette.warning : palette.success)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(proposal.needsReview ? palette.warningSurface : palette.successSurface, in: Capsule())
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(palette.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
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
