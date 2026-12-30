import Foundation

/// What the Filters mode can do with the current library, derived from the model's library
/// read state. Pure so the empty and loading states can be unit-tested without a library.
nonisolated enum FiltersLibraryState: Equatable, Sendable {
    /// The first library read hasn't finished yet.
    case loading
    /// The library couldn't be read and nothing was read earlier. `reason` is the reader's text.
    case unavailable(reason: String)
    /// The library was read but has no keywords, so no condition can be filled in.
    case noKeywords
    /// Keywords are available; previews can run.
    case ready

    /// - Parameters:
    ///   - keywordCount: number of keywords in the last good library read, or `nil` if none succeeded.
    ///   - hasAttemptedRead: whether at least one library read has finished (successfully or not).
    ///   - lastError: the reader's error from the most recent failed read, if any.
    /// A good earlier read wins over a later failure, matching how the model keeps the old snapshot.
    static func make(keywordCount: Int?, hasAttemptedRead: Bool, lastError: String?) -> Self {
        if let keywordCount { return keywordCount == 0 ? .noKeywords : .ready }
        guard hasAttemptedRead else { return .loading }
        return .unavailable(reason: lastError ?? "unknown error")
    }

    /// Previews run only when the library has keywords.
    var canPreview: Bool { self == .ready }

    var title: String {
        switch self {
        case .loading: "Reading the Photos library…"
        case .unavailable: "Can't read the Photos library"
        case .noKeywords: "No keywords in this library"
        case .ready: "Ready to preview"
        }
    }

    var systemImage: String {
        switch self {
        case .loading: "hourglass"
        case .unavailable: "photo.badge.exclamationmark"
        case .noKeywords: "tag.slash"
        case .ready: "line.3.horizontal.decrease.circle"
        }
    }

    var message: String {
        switch self {
        case .loading:
            "Keywords appear once the library has been read."
        case .unavailable(let reason):
            "The library couldn't be opened (\(reason)). Choose your Photos library to build filters."
        case .noKeywords:
            "Filters match photos by keyword. Add keywords in Tag mode or in Photos, or choose another library."
        case .ready:
            "Choose a keyword for each condition, then select Preview."
        }
    }

    /// Whether the empty state should offer "Choose Library…".
    var offersChooseLibrary: Bool {
        switch self {
        case .unavailable, .noKeywords: true
        case .loading, .ready: false
        }
    }
}

/// Filters-only contact sheet sizing. Unknown saved values fall back to the original tile size.
nonisolated enum FilterThumbnailSize: String, CaseIterable, Sendable {
    case small, medium, large

    static let preferenceKey = "filters.resultThumbnailSize"

    static func resolve(_ rawValue: String) -> Self {
        Self(rawValue: rawValue) ?? .small
    }

    var title: String { rawValue.capitalized }

    var tileSize: CGFloat {
        switch self {
        case .small: 72
        case .medium: 112
        case .large: 160
        }
    }
}
