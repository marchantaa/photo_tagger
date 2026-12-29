import Foundation

nonisolated struct KeywordWriteRequest: Codable, Equatable, Sendable {
    let id: String
    let before: [String]
    let after: [String]
}

nonisolated enum KeywordAssetOutcome: Equatable, Sendable {
    case changed
    case alreadyDesired
    case unchanged
    case conflict
    case uncertain
    case blocked

    var satisfied: Bool { self == .changed || self == .alreadyDesired }
}

nonisolated struct KeywordWriteResult: Sendable {
    var assets: [String: KeywordAssetOutcome] = [:]
    var error: String?
    var diagnostics: [String] = []
    var requests: [String: KeywordWriteRequest] = [:]
    var allSatisfied: Bool { !assets.isEmpty && assets.values.allSatisfy(\.satisfied) }
}

/// Photos keywords are unordered. Preserve the original arrays for restoration.
nonisolated enum KeywordReconciliation {
    static func same(_ a: [String], _ b: [String]) -> Bool { Set(a) == Set(b) }

    static func preflight(_ request: KeywordWriteRequest, observed: [String]?) -> KeywordAssetOutcome? {
        guard let observed else { return .blocked }
        if same(observed, request.after) { return .alreadyDesired }
        if !same(observed, request.before) { return .conflict }
        return nil
    }

    static func verify(_ request: KeywordWriteRequest, observed: [String]?, interrupted: Bool) -> KeywordAssetOutcome {
        guard !interrupted, let observed else { return .uncertain }
        if same(observed, request.after) { return .changed }
        if same(observed, request.before) { return .unchanged }
        return .uncertain
    }
}

/// Optional hosted-test seam. Production always uses the guarded Photos transport.
nonisolated protocol KeywordMetadataTestTransport: Sendable {
    func read(_ ids: [String]) async -> [String: [String]]
    func write(_ requests: [KeywordWriteRequest]) async -> String?
}

nonisolated struct KeywordMetadataRead: Sendable {
    var values: [String: [String]] = [:]
    var diagnostics: [String] = []
}

nonisolated enum PhotosKeywordMetadata {
    static func read(_ ids: [String]) async -> KeywordMetadataRead {
        var result = KeywordMetadataRead()
        for start in stride(from: 0, to: ids.count, by: 100) {
            let batch = Array(ids[start..<min(start + 100, ids.count)])
            let script = readScript(batch)
            let (out, err) = await PhotosAutomation.runOSA(script, timeout: 30)
            let parsed = parseBatch(out: out, error: err, ids: batch, index: start / 100 + 1)
            result.diagnostics.append(contentsOf: parsed.diagnostics)
            result.values.merge(parsed.values) { first, _ in first }
        }
        return result
    }

    static func parseBatch(out: String, error: String, ids: [String], index: Int) -> KeywordMetadataRead {
        if !error.isEmpty {
            return KeywordMetadataRead(diagnostics: ["Photos read batch \(index): \(String(error.prefix(400)))"])
        }
        let values = parseRead(out, requested: Set(ids))
        let missing = ids.filter { values[$0] == nil }.count
        let diagnostics = missing > 0 ? ["Photos read batch \(index): \(missing) photo(s) could not be read."] : []
        return KeywordMetadataRead(values: values, diagnostics: diagnostics)
    }

    static func readScript(_ batch: [String]) -> String {
        let literals = batch.map(PhotosAutomation.asQuote).joined(separator: ", ")
        return """
            set rs to character id 30
            set us to character id 31
            set output to ""
            tell application "Photos"
                repeat with assetID in {\(literals)}
                    set theID to assetID as text
                    try
                        set kws to keywords of media item id theID
                        if kws is missing value then set kws to {}
                        set rowText to theID
                        repeat with kw in kws
                            set rowText to rowText & us & (kw as text)
                        end repeat
                        set output to output & rowText & rs
                    end try
                end repeat
            end tell
            return "READ_FINISHED" & rs & output
            """
    }

    static func parseRead(_ raw: String, requested: Set<String>) -> [String: [String]] {
        var text = raw
        while text.hasSuffix("\n") { text.removeLast() }
        let rows = text.components(separatedBy: "\u{1E}")
        guard rows.count >= 2, rows.first == "READ_FINISHED", rows.last == "" else { return [:] }
        var result: [String: [String]] = [:]
        var duplicates = Set<String>()
        for row in rows.dropFirst().dropLast() {
            let fields = row.components(separatedBy: "\u{1F}")
            guard let id = fields.first, requested.contains(id) else { continue }
            if result[id] != nil || duplicates.contains(id) {
                result.removeValue(forKey: id)
                duplicates.insert(id)
            } else {
                result[id] = Array(fields.dropFirst())
            }
        }
        return result
    }

    static func write(_ requests: [KeywordWriteRequest]) async -> String? {
        for start in stride(from: 0, to: requests.count, by: 50) {
            let batch = requests[start..<min(start + 50, requests.count)]
            var script = "tell application \"Photos\"\n"
            for request in batch {
                let keywords = request.after.map(PhotosAutomation.asQuote).joined(separator: ", ")
                script += "try\nset keywords of media item id \(PhotosAutomation.asQuote(request.id)) to {\(keywords)}\nend try\n"
            }
            script += "end tell\nreturn \"WRITE_FINISHED\"\n"
            let (out, err) = await PhotosAutomation.runOSA(script, timeout: 60)
            guard err.isEmpty, out.trimmingCharacters(in: .whitespacesAndNewlines) == "WRITE_FINISHED" else {
                return err.isEmpty ? "Photos did not confirm completion of the write script." : err
            }
        }
        return nil
    }
}

nonisolated struct PendingKeywordWrite: Codable, Sendable {
    let request: KeywordWriteRequest
    let label: String
    let undoID: UUID?
}
