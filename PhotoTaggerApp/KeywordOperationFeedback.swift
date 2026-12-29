import SwiftUI

nonisolated enum KeywordOperation: String, Sendable {
    case tag = "Keyword operation"
    case review = "Review"
    case undo = "Undo"
    case recovery = "Recovery"
}

nonisolated struct KeywordOperationFeedback: Identifiable, Sendable {
    let id = UUID()
    let operation: KeywordOperation
    let result: KeywordWriteResult

    func count(_ outcome: KeywordAssetOutcome) -> Int {
        result.assets.values.filter { $0 == outcome }.count
    }

    var needsAttention: Bool {
        result.error != nil || !result.diagnostics.isEmpty ||
        result.assets.values.contains { !$0.satisfied }
    }

    var summary: String {
        let changed = count(.changed)
        let already = count(.alreadyDesired)
        let unchanged = count(.unchanged)
        let conflict = count(.conflict)
        let uncertain = count(.uncertain)
        let blocked = count(.blocked)
        var parts = ["\(changed) verified changed"]
        if already > 0 { parts.append("\(already) already at requested state") }
        if unchanged > 0 { parts.append("\(unchanged) unchanged") }
        if conflict > 0 { parts.append("\(conflict) conflicting") }
        if uncertain > 0 { parts.append("\(uncertain) uncertain") }
        if blocked > 0 { parts.append("\(blocked) blocked") }
        if result.assets.isEmpty { parts = ["No photos verified"] }
        return "\(operation.rawValue) · " + parts.joined(separator: " · ")
    }
}

struct KeywordFeedbackView: View {
    @ObservedObject var model: TaggerModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let feedback = model.keywordFeedback {
                HStack(alignment: .top) {
                    Image(systemName: feedback.needsAttention ? "exclamationmark.triangle" : "checkmark.circle")
                        .foregroundStyle(feedback.needsAttention ? Color.orange : Color.green)
                    Text(feedback.summary)
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("keywordOperationSummary")
                    Button {
                        model.dismissKeywordFeedback()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Dismiss operation feedback")
                }
                if feedback.needsAttention {
                    DisclosureGroup("Operation details") {
                        ScrollView {
                          VStack(alignment: .leading, spacing: 4) {
                            if let error = feedback.result.error { Text(error) }
                            ForEach(Array(feedback.result.diagnostics.enumerated()), id: \.offset) { _, diagnostic in
                                Text(diagnostic)
                            }
                            ForEach(feedback.result.assets.keys.sorted(), id: \.self) { id in
                                if let outcome = feedback.result.assets[id], !outcome.satisfied {
                                    Text("\(id) · \(outcome.description)")
                                }
                            }
                        }
                        }
                        .frame(maxHeight: 180)
                        .font(.caption)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.caption)
                }
            }
            KeywordRecoveryControl(model: model)
        }
    }
}

extension KeywordAssetOutcome {
    var description: String {
        switch self {
        case .changed: "Verified changed"
        case .alreadyDesired: "Already at requested state"
        case .unchanged: "Verified unchanged"
        case .conflict: "Metadata changed elsewhere"
        case .uncertain: "Uncertain"
        case .blocked: "Blocked or unreadable"
        }
    }
}

struct KeywordRecoveryControl: View {
    @ObservedObject var model: TaggerModel
    @State private var confirming = false

    var body: some View {
        if model.hasKeywordRecovery {
            VStack(alignment: .leading, spacing: 5) {
                if let error = model.keywordJournalError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.orange)
                } else {
                    Text("\(model.unresolvedKeywordWriteCount) photo(s) need verification. Further writes to these photos are blocked.")
                        .font(.caption)
                    Button("Verify pending changes…") { confirming = true }
                        .disabled(model.busy)
                }
            }
            .alert("Verify pending changes?", isPresented: $confirming) {
                Button("Cancel", role: .cancel) {}
                Button("Verify") {
                    Task { await model.reconcilePendingKeywordWrites() }
                }
            } message: {
                Text("Wait until the previous Photos operation has finished. Verification reads the affected photos and does not write any keywords.")
            }
        }
    }
}

struct KeywordUndoControl: View {
    @ObservedObject var model: TaggerModel
    var compact = false

    var body: some View {
        Button {
            Task { await model.undo() }
        } label: {
            if compact {
                Image(systemName: "arrow.uturn.backward")
            } else {
                Label("Undo", systemImage: "arrow.uturn.backward")
            }
        }
        .accessibilityLabel("Undo keyword operation")
        .accessibilityIdentifier("keywordUndoControl")
        .disabled(!model.canUndoKeywordOperation)
        .help(model.undoStack.last.map { "Undo: \($0.label)" } ?? "Nothing to undo")
    }
}
