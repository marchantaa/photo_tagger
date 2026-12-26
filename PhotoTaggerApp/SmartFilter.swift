import Foundation

// MARK: - Smart filter expression ------------------------------------------------
//
// A typed, read-only predicate over a photo's keyword set.
//
// Semantics (the contract the UI and tests rely on):
// - `.has(k)` is true when the photo carries exactly keyword `k` (case-sensitive, so the
//   Photos vocabulary spelling is preserved). A photo with no keywords matches nothing here.
// - `.missing(k)` is shorthand for `.not(.has(k))`; it matches photos without `k`,
//   including photos that have no keywords at all.
// - `.and` is true when every child matches; `.or` when at least one child matches.
// - `.not` negates its single child.
// - Groups nest to any depth up to `maxDepth`.
// - Empty groups are NOT given a logical default. An empty AND/OR, or a blank keyword name,
//   makes the filter invalid, and invalid filters are never evaluated. This avoids the
//   surprising "empty AND matches every photo" / "empty OR matches none" results.
// - A single-child group is valid and equals its child.
// Filters only describe a query; nothing here reads or writes Photos.

indirect enum FilterExpression: Equatable, Codable, Sendable {
    case has(String)
    case and([FilterExpression])
    case or([FilterExpression])
    case not(FilterExpression)

    static func missing(_ keyword: String) -> FilterExpression { .not(.has(keyword)) }

    static let maxDepth = 8

    // MARK: Evaluation

    /// Evaluates against a photo's keywords. Call only on filters where `validate()` is empty.
    func matches(_ keywords: Set<String>) -> Bool {
        switch self {
        case .has(let k): return keywords.contains(k)
        case .and(let children): return children.allSatisfy { $0.matches(keywords) }
        case .or(let children): return children.contains { $0.matches(keywords) }
        case .not(let child): return !child.matches(keywords)
        }
    }

    // MARK: Validation

    enum Issue: Equatable, Sendable {
        case blankKeyword
        case emptyGroup(String)       // "AND" or "OR"
        case tooDeep

        var message: String {
            switch self {
            case .blankKeyword: return "A condition has no keyword chosen."
            case .emptyGroup(let kind): return "An \(kind) group has no conditions."
            case .tooDeep: return "Groups are nested too deeply (limit \(FilterExpression.maxDepth))."
            }
        }
    }

    /// Returns every problem found (deduplicated, in first-seen order). Empty means evaluable.
    func validate() -> [Issue] {
        var found: [Issue] = []
        func add(_ i: Issue) { if !found.contains(i) { found.append(i) } }
        func walk(_ e: FilterExpression, depth: Int) {
            if depth > FilterExpression.maxDepth { add(.tooDeep); return }
            switch e {
            case .has(let k):
                if k.trimmingCharacters(in: .whitespaces).isEmpty { add(.blankKeyword) }
            case .and(let c):
                if c.isEmpty { add(.emptyGroup("AND")) }
                c.forEach { walk($0, depth: depth + 1) }
            case .or(let c):
                if c.isEmpty { add(.emptyGroup("OR")) }
                c.forEach { walk($0, depth: depth + 1) }
            case .not(let c):
                walk(c, depth: depth + 1)
            }
        }
        walk(self, depth: 0)
        return found
    }

    // MARK: Description

    /// Plain-English form so a saved filter is understandable at a glance.
    var summary: String {
        switch self {
        case .has(let k): return "has “\(k)”"
        case .not(.has(let k)): return "doesn't have “\(k)”"
        case .not(let c): return "not (\(c.summary))"
        case .and(let c): return c.isEmpty ? "(empty AND)" : c.map(\.groupedSummary).joined(separator: " AND ")
        case .or(let c): return c.isEmpty ? "(empty OR)" : c.map(\.groupedSummary).joined(separator: " OR ")
        }
    }

    /// Wraps multi-part groups in parentheses when nested, so precedence is never ambiguous.
    private var groupedSummary: String {
        switch self {
        case .and(let c) where c.count > 1, .or(let c) where c.count > 1: return "(\(summary))"
        default: return summary
        }
    }
}

// MARK: - Preview result ---------------------------------------------------------

/// Result of running a filter against the library. Read-only; safe to show before any action.
struct FilterPreview: Equatable, Sendable {
    var matchCount: Int
    var totalCount: Int
    var sampleIDs: [String]       // Photos item UUIDs, oldest first, capped
}
