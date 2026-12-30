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

/// Keeps the Tag selection header stable as operation feedback appears and disappears.
struct TagOperationStatus: View {
    @ObservedObject var model: TaggerModel
    var compact = false
    @State private var showingDetails = false

    private var message: String {
        if model.hasKeywordRecovery { return "Keyword changes need verification" }
        if let feedback = model.keywordFeedback { return feedback.summary }
        return model.status
    }

    private var symbol: String {
        if model.hasKeywordRecovery || model.keywordFeedback?.needsAttention == true {
            return "exclamationmark.triangle"
        }
        return model.keywordFeedback == nil ? "info.circle" : "checkmark.circle"
    }

    private var color: Color {
        if model.hasKeywordRecovery || model.keywordFeedback?.needsAttention == true { return .orange }
        return model.keywordFeedback == nil ? .secondary : .green
    }

    var body: some View {
        // Reserve the same space even when there is no message.
        Group {
            if !message.isEmpty {
                Button { showingDetails = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: symbol).foregroundStyle(color)
                        if !compact {
                            Text(message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(message)
                .accessibilityLabel(message)
                .accessibilityHint("Show operation details")
                .popover(isPresented: $showingDetails, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        if model.keywordFeedback == nil || model.status != model.keywordFeedbackStatus {
                            if !model.status.isEmpty {
                                Text(model.status).font(.callout).textSelection(.enabled)
                            }
                        }
                        KeywordFeedbackView(model: model)
                        Button("Close") { showingDetails = false }
                            .keyboardShortcut(.cancelAction)
                    }
                    .padding(12)
                    .frame(width: 320, alignment: .leading)
                }
            } else {
                Color.clear.accessibilityHidden(true)
            }
        }
        .frame(width: compact ? 24 : 210, height: 24)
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
