import Foundation
import Observation

// MARK: - Phase 7: Personalization store ------------------------------------------
//
// Stores app-owned feedback learned from accepted/rejected Review Center suggestions
// in `Application Support/<bundle id>/Personalization.json`.
// Strictly separate from Apple Photos originals and database internals.

nonisolated struct LearnedSignal: Identifiable, Codable, Equatable, Sendable {
    var rawLabel: String
    var keyword: String
    var acceptedCount: Int
    var rejectedCount: Int
    var lastUpdated: Date

    var id: String { "\(Self.key(rawLabel: rawLabel, keyword: keyword))" }
    var netScore: Int { acceptedCount - rejectedCount }

    /// Conservative confidence adjustment, clamped to [-0.25, +0.20].
    var confidenceDelta: Double {
        let raw = Double(netScore) * 0.08
        return min(0.20, max(-0.25, raw))
    }

    var explanation: String {
        let pct = Int((confidenceDelta * 100).rounded())
        let deltaText = pct == 0 ? "no change" : (pct > 0 ? "+\(pct)% boost" : "\(pct)% penalty")
        return "Accepted \(acceptedCount)×, rejected \(rejectedCount)× → \(deltaText)"
    }

    nonisolated static func key(rawLabel: String, keyword: String) -> String {
        "\(VocabularyMatcher.normalize(rawLabel))=>\(keyword)"
    }
}

nonisolated struct PersonalizationData: Codable, Equatable, Sendable {
    var isEnabled: Bool
    var signals: [LearnedSignal]

    init(isEnabled: Bool = true, signals: [LearnedSignal] = []) {
        self.isEnabled = isEnabled
        self.signals = signals
    }
}

@Observable
final class PersonalizationStore {
    static let fileName = "Personalization.json"

    private(set) var isEnabled: Bool = true
    private(set) var signals: [LearnedSignal] = []
    private(set) var hasLoaded = false
    private(set) var lastError: String?

    let fileURL: URL?

    init(fileURL: URL?) {
        self.fileURL = fileURL
    }

    static func makeDefault() -> PersonalizationStore {
        do {
            let support = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let folder = Bundle.main.bundleIdentifier ?? "Photo Tagger"
            let url = support
                .appendingPathComponent(folder, isDirectory: true)
                .appendingPathComponent(fileName, isDirectory: false)
            return PersonalizationStore(fileURL: url)
        } catch {
            let store = PersonalizationStore(fileURL: nil)
            store.lastError = "Personalization folder unavailable: \(error.localizedDescription)"
            return store
        }
    }

    var storageDescription: String {
        fileURL?.lastPathComponent ?? "In-memory only"
    }

    func loadIfNeeded() {
        guard !hasLoaded else { return }
        hasLoaded = true
        guard let fileURL, FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoded = try JSONDecoder().decode(PersonalizationData.self, from: data)
            isEnabled = decoded.isEnabled
            signals = decoded.signals
            lastError = nil
        } catch {
            lastError = "Couldn't read personalization data: \(error.localizedDescription)"
        }
    }

    func setEnabled(_ enabled: Bool) {
        loadIfNeeded()
        guard isEnabled != enabled else { return }
        isEnabled = enabled
        persist()
    }

    func recordDecision(rawLabel: String, keyword: String, accepted: Bool, now: Date = Date()) {
        loadIfNeeded()
        guard isEnabled else { return }
        let normLabel = VocabularyMatcher.normalize(rawLabel)
        guard !normLabel.isEmpty, !keyword.isEmpty else { return }

        let targetKey = LearnedSignal.key(rawLabel: normLabel, keyword: keyword)
        if let idx = signals.firstIndex(where: { $0.id == targetKey }) {
            if accepted { signals[idx].acceptedCount += 1 } else { signals[idx].rejectedCount += 1 }
            signals[idx].lastUpdated = now
        } else {
            signals.append(LearnedSignal(
                rawLabel: normLabel,
                keyword: keyword,
                acceptedCount: accepted ? 1 : 0,
                rejectedCount: accepted ? 0 : 1,
                lastUpdated: now
            ))
        }
        sortSignals()
        persist()
    }

    /// Learns from accepted/rejected keyword decisions on applied review items only.
    func recordReviewOutcomes(for items: [ReviewItem], outcomes: [String: ReviewOutcome], now: Date = Date()) {
        loadIfNeeded()
        guard isEnabled else { return }
        for item in items {
            guard case .applied = outcomes[item.assetID] else { continue }
            for kw in item.proposedKeywords {
                guard kw.decision == .accepted || kw.decision == .rejected else { continue }
                guard let rawLabel = kw.provenance.first?.rawLabel else { continue }
                recordDecision(
                    rawLabel: rawLabel,
                    keyword: kw.keyword,
                    accepted: kw.decision == .accepted,
                    now: now
                )
            }
        }
    }

    /// Returns the adjusted confidence score and an optional explanation note when learned state
    /// modified the score. When disabled, always returns the original score untouched.
    func adjustedConfidence(_ score: Double, rawLabel: String, keyword: String) -> (score: Double, note: String?) {
        loadIfNeeded()
        guard isEnabled else { return (score, nil) }
        let key = LearnedSignal.key(rawLabel: rawLabel, keyword: keyword)
        guard let signal = signals.first(where: { $0.id == key }), signal.confidenceDelta != 0 else {
            return (score, nil)
        }
        let adjusted = min(1.0, max(0.0, score + signal.confidenceDelta))
        return (adjusted, "Personalized: \(signal.explanation)")
    }

    /// Applies learned boosts/penalties to a fresh `PhotoAnalysisProposal`.
    func apply(to proposal: PhotoAnalysisProposal) -> PhotoAnalysisProposal {
        loadIfNeeded()
        guard isEnabled, !signals.isEmpty else { return proposal }
        var updated = proposal
        updated.keywordProposals = proposal.keywordProposals.map { kw in
            guard let top = kw.provenance.first else { return kw }
            let adj = adjustedConfidence(kw.confidence, rawLabel: top.rawLabel, keyword: kw.keyword)
            guard let note = adj.note else { return kw }
            var nextProv = kw.provenance
            nextProv[0].note = [nextProv[0].note, note].compactMap { $0 }.joined(separator: " · ")
            return KeywordProposal(
                keyword: kw.keyword,
                confidence: adj.score,
                level: ConfidenceLevel.classify(adj.score),
                provenance: nextProv
            )
        }
        .sorted { a, b in
            if a.confidence != b.confidence { return a.confidence > b.confidence }
            return a.keyword.localizedCaseInsensitiveCompare(b.keyword) == .orderedAscending
        }
        return updated
    }

    func removeSignal(id: String) {
        loadIfNeeded()
        signals.removeAll { $0.id == id }
        persist()
    }

    func reset() {
        loadIfNeeded()
        signals = []
        lastError = nil
        persist()
    }

    private func sortSignals() {
        signals.sort { a, b in
            if abs(a.netScore) != abs(b.netScore) { return abs(a.netScore) > abs(b.netScore) }
            return a.keyword.localizedCaseInsensitiveCompare(b.keyword) == .orderedAscending
        }
    }

    private func persist() {
        guard let fileURL else { return }
        do {
            let folder = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(PersonalizationData(isEnabled: isEnabled, signals: signals))
            try data.write(to: fileURL, options: .atomic)
            lastError = nil
        } catch {
            lastError = "Couldn't save personalization data: \(error.localizedDescription)"
        }
    }
}
