import Foundation
import Darwin

// AppleScript process execution and selection record parsing for Photos.
enum PhotosAutomation {
    // MARK: AppleScript plumbing (runs /usr/bin/osascript off the main thread)

    /// Runs an AppleScript. If Photos doesn't answer within `timeout` seconds the request is
    /// cancelled and err = "TIMEOUT", so one slow answer can never freeze the app.
    nonisolated static func runOSA(_ source: String, timeout: Double = 6) async -> (String, String) {
        guard PhotosBoundaryAudit.permit(.automation) else { return ("", "ISOLATED") }
        return await Task.detached {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            let inPipe = Pipe(), outPipe = Pipe(), errPipe = Pipe()
            p.standardInput = inPipe
            p.standardOutput = outPipe
            p.standardError = errPipe
            do { try p.run() } catch { return ("", error.localizedDescription) }

            // Use the plain Unix kill() rather than Process.terminate(), which can throw an
            // Objective-C exception (a crash) if the process finishes at the same moment.
            let pid = p.processIdentifier
            let killer = DispatchWorkItem { _ = kill(pid, SIGTERM) }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)

            inPipe.fileHandleForWriting.write(Data(source.utf8))
            try? inPipe.fileHandleForWriting.close()
            let out = outPipe.fileHandleForReading.readDataToEndOfFile()
            let err = errPipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            killer.cancel()

            if p.terminationReason == .uncaughtSignal { return ("", "TIMEOUT") }
            return (String(decoding: out, as: UTF8.self),
                    String(decoding: err, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
        }.value
    }

    nonisolated static func asQuote(_ s: String) -> String {
        "\"" + s.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    static func parseSelection(_ raw: String) -> [SelectedItem] {
        var s = raw
        while s.hasSuffix("\n") { s.removeLast() }
        return s.split(separator: "\u{1E}").compactMap { rec in
            let parts = rec.split(separator: "\u{1F}", omittingEmptySubsequences: false).map(String.init)
            guard let header = parts.first, !header.isEmpty else { return nil }
            let identity = header.split(separator: "\u{1D}", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            guard let id = identity.first, !id.isEmpty else { return nil }
            let filename = identity.count > 1 && !identity[1].isEmpty ? identity[1] : nil
            return SelectedItem(id: id, keywords: Array(parts.dropFirst()).filter { !$0.isEmpty }, filename: filename)
        }
    }

    /// The first record contains the number of selected Photos items. A missing
    /// record or duplicate ID makes the response incomplete.
    static func parseSelectionSnapshot(_ raw: String) -> (items: [SelectedItem], state: SelectionReadState) {
        guard let separator = raw.firstIndex(of: "\u{1E}"),
              let expected = Int(raw[..<separator]), expected >= 0 else { return ([], .incomplete) }
        let items = parseSelection(String(raw[raw.index(after: separator)...]))
        guard items.count == expected, Set(items.map(\.id)).count == items.count else {
            return ([], .incomplete)
        }
        return (items, .valid)
    }

    nonisolated static func friendlyError(_ err: String) -> String {
        if err == "TIMEOUT" {
            return "Photos isn't responding (it may be busy syncing or analyzing). Retrying…"
        }
        if err.contains("-1743") || err.localizedCaseInsensitiveContains("not authorized") {
            return "Not allowed to control Photos. Turn it on in System Settings › Privacy & Security › Automation."
        }
        return "Photos error: " + err
    }

    /// Lightweight identity read for preview only. Keyword writes still require
    /// the complete, freshly checked selection and metadata.
    static let readSelectionIDsScript = #"""
    if application "Photos" is not running then return "PHOTOS_NOT_RUNNING"
    tell application "Photos" to set sel to selection
    set out to ((count of sel) as text) & (character id 30)
    repeat with mi in sel
        try
            tell application "Photos" to set theId to id of (contents of mi)
            set out to out & theId & (character id 30)
        on error
            return ""
        end try
    end repeat
    return out
    """#

    static func parseSelectionIDs(_ raw: String) -> [String]? {
        // osascript appends a newline after the final record separator.
        var output = raw
        while output.hasSuffix("\r\n") || output.hasSuffix("\n") || output.hasSuffix("\r") { output.removeLast() }
        let parts = output.split(separator: "\u{1E}", omittingEmptySubsequences: false)
        guard let count = parts.first.flatMap({ Int($0) }), count >= 0,
              parts.count == count + 2, parts.last?.isEmpty == true else { return nil }
        let ids = parts.dropFirst().dropLast().map(String.init)
        guard ids.allSatisfy({ !$0.isEmpty }), Set(ids).count == count else { return nil }
        return ids
    }

    /// Returns each selected item as: id <GS> filename <US> kw <US> kw ... <RS>
    /// Reads directly from the selection item reference and falls back to media item id
    /// only when Photos triggers the album-selection error.
    static let readSelectionScript = makeReadSelectionScript()

    static func makeReadSelectionScript(skipFilenamesForIDs: Set<String> = []) -> String {
        let skipLiteral = "{" + skipFilenamesForIDs.sorted().map(asQuote).joined(separator: ", ") + "}"
        return #"""
        on idOf(mi)
            try
                tell application "Photos" to return id of mi
            end try
            try
                set s to mi as text
            on error errMsg
                set s to errMsg
            end try
            set o to offset of "id \"" in s
            if o is 0 then return ""
            set r to text (o + 4) thru -1 of s
            return text 1 thru ((offset of "\"" in r) - 1) of r
        end idOf

        set RS to character id 30
        set US to character id 31
        set skipNames to \#(skipLiteral)
        if application "Photos" is not running then return "PHOTOS_NOT_RUNNING"
        tell application "Photos"
            set sel to selection
            set out to ""
            repeat with mi in sel
                set itemRef to contents of mi
                set theId to ""
                set kws to missing value
                set sourceName to ""
                try
                    set theId to id of itemRef
                    set kws to keywords of itemRef
                    if skipNames does not contain theId then
                        set sourceName to filename of itemRef
                    end if
                on error
                    set theId to my idOf(itemRef)
                    if theId is not "" then
                        set kws to keywords of media item id theId
                        if skipNames does not contain theId then
                            try
                                set sourceName to filename of media item id theId
                            end try
                        end if
                    end if
                end try
                if theId is not "" then
                    if kws is missing value then set kws to {}
                    if sourceName is missing value then set sourceName to ""
                    set out to out & theId & (character id 29) & (sourceName as text)
                    repeat with k in kws
                        set out to out & US & (k as text)
                    end repeat
                    set out to out & RS
                end if
            end repeat
            return ((count of sel) as text) & RS & out
        end tell
        """#
    }
}
