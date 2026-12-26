import Foundation

// MARK: - Filter draft ------------------------------------------------------------
//
// The editable, UI-side form of a `FilterExpression`. Every node has a stable `id` so the
// builder can edit, validate and animate individual rows. Nothing here reads or writes Photos.
//
// Group operators map onto the expression like this:
//   all    -> .and(children)            any    -> .or(children)
//   none   -> .not(.or(children))       notAll -> .not(.and(children))
// A condition is `.has(k)` or, when `match == .missing`, `.not(.has(k))`.
//
// Loading an expression that has no direct draft shape (for example `.not(.not(x))` or a `.not`
// around a single group child) uses a defined fallback: the odd `.not(x)` becomes a `notAll`
// group holding `x` alone. That is logically identical (a single-child group equals its child),
// so the filter still matches the same photos, but it will not convert back to the identical
// expression. A bare top-level condition is wrapped in an `all` group.

nonisolated struct FilterDraft: Equatable, Sendable {
    enum GroupOperator: String, CaseIterable, Identifiable, Sendable {
        case all, any, none, notAll

        var id: Self { self }

        var title: String {
            switch self {
            case .all: "All of"
            case .any: "Any of"
            case .none: "None of"
            case .notAll: "Not all of"
            }
        }

        /// "AND" or "OR": which kind of empty group an empty draft group becomes (see `validate()`).
        var isOr: Bool { self == .any || self == .none }
    }

    enum Match: String, CaseIterable, Identifiable, Sendable {
        case has, missing

        var id: Self { self }

        var title: String {
            switch self {
            case .has: "Has"
            case .missing: "Doesn't have"
            }
        }
    }

    struct Condition: Identifiable, Equatable, Sendable {
        var id = UUID()
        var match: Match = .has
        /// `nil` means no keyword has been chosen yet.
        var keyword: String?
    }

    struct Group: Identifiable, Equatable, Sendable {
        var id = UUID()
        var op: GroupOperator = .all
        var children: [Node] = []
    }

    enum Node: Identifiable, Equatable, Sendable {
        case condition(Condition)
        case group(Group)

        var id: UUID {
            switch self {
            case .condition(let c): c.id
            case .group(let g): g.id
            }
        }
    }

    var root: Group

    /// A new draft: one `all` group holding one empty condition.
    init() {
        root = Group(op: .all, children: [.condition(Condition())])
    }

    init(root: Group) {
        self.root = root
    }

    // MARK: Expression conversion

    var expression: FilterExpression { FilterDraft.expression(of: root) }

    /// Builds a draft from an expression. See the file header for the fallback rules.
    init(_ expression: FilterExpression) {
        switch FilterDraft.node(from: expression) {
        case .group(let g): root = g
        case .condition(let c): root = Group(op: .all, children: [.condition(c)])
        }
    }

    private static func expression(of node: Node) -> FilterExpression {
        switch node {
        case .condition(let c): return expression(of: c)
        case .group(let g): return expression(of: g)
        }
    }

    private static func expression(of c: Condition) -> FilterExpression {
        let has = FilterExpression.has(c.keyword ?? "")
        return c.match == .has ? has : .not(has)
    }

    private static func expression(of g: Group) -> FilterExpression {
        let children = g.children.map { expression(of: $0) }
        switch g.op {
        case .all: return .and(children)
        case .any: return .or(children)
        case .none: return .not(.or(children))
        case .notAll: return .not(.and(children))
        }
    }

    private static func node(from e: FilterExpression) -> Node {
        switch e {
        case .has(let k):
            return .condition(Condition(match: .has, keyword: k.isEmpty ? nil : k))
        case .not(.has(let k)):
            return .condition(Condition(match: .missing, keyword: k.isEmpty ? nil : k))
        case .and(let c):
            return .group(Group(op: .all, children: c.map(node(from:))))
        case .or(let c):
            return .group(Group(op: .any, children: c.map(node(from:))))
        case .not(.or(let c)):
            return .group(Group(op: .none, children: c.map(node(from:))))
        case .not(.and(let c)):
            return .group(Group(op: .notAll, children: c.map(node(from:))))
        case .not(let inner):
            // Fallback: `not` around something that is not a condition or a plain group.
            return .group(Group(op: .notAll, children: [node(from: inner)]))
        }
    }

    // MARK: Per-node validation

    /// Problems keyed by the node that causes them, so each offending row can be flagged.
    /// Empty exactly when `expression.validate()` is empty. `FilterExpression.validate()` stays the
    /// authority for whether a filter may run; this only locates the problems.
    func issues() -> [UUID: [FilterExpression.Issue]] {
        var found: [UUID: [FilterExpression.Issue]] = [:]

        func add(_ issue: FilterExpression.Issue, to id: UUID) {
            if !(found[id]?.contains(issue) ?? false) { found[id, default: []].append(issue) }
        }

        // `depth` is the depth of the node's outermost expression, mirroring `validate()`.
        func walk(_ node: Node, depth: Int) {
            let max = FilterExpression.maxDepth
            switch node {
            case .condition(let c):
                // A "missing" condition is `.not(.has)`, one level deeper.
                let leafDepth = c.match == .missing ? depth + 1 : depth
                if leafDepth > max { add(.tooDeep, to: c.id); return }
                if (c.keyword ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    add(.blankKeyword, to: c.id)
                }
            case .group(let g):
                // `none` and `notAll` wrap the group in a `.not`, one level deeper.
                let groupDepth = (g.op == .none || g.op == .notAll) ? depth + 1 : depth
                if groupDepth > max { add(.tooDeep, to: g.id); return }
                if g.children.isEmpty { add(.emptyGroup(g.op.isOr ? "OR" : "AND"), to: g.id) }
                for child in g.children { walk(child, depth: groupDepth + 1) }
            }
        }

        walk(.group(root), depth: 0)
        return found
    }

    var isValid: Bool { issues().isEmpty }

    // MARK: Editing helpers
    //
    // All helpers find nodes by id and do nothing if the id is absent, so a stale button press
    // can't crash the builder.

    private static func update(_ group: inout Group, id: UUID, _ change: (inout Group) -> Void) -> Bool {
        if group.id == id { change(&group); return true }
        for index in group.children.indices {
            if case .group(var inner) = group.children[index], update(&inner, id: id, change) {
                group.children[index] = .group(inner)
                return true
            }
        }
        return false
    }

    /// Applies `change` to the group with the given id.
    @discardableResult
    mutating func updateGroup(_ id: UUID, _ change: (inout Group) -> Void) -> Bool {
        FilterDraft.update(&root, id: id, change)
    }

    /// Applies `change` to the condition with the given id.
    @discardableResult
    mutating func updateCondition(_ id: UUID, _ change: (inout Condition) -> Void) -> Bool {
        func walk(_ group: inout Group) -> Bool {
            for index in group.children.indices {
                switch group.children[index] {
                case .condition(var c) where c.id == id:
                    change(&c)
                    group.children[index] = .condition(c)
                    return true
                case .group(var inner):
                    if walk(&inner) {
                        group.children[index] = .group(inner)
                        return true
                    }
                default: break
                }
            }
            return false
        }
        return walk(&root)
    }

    mutating func addCondition(to groupID: UUID) {
        updateGroup(groupID) { $0.children.append(.condition(Condition())) }
    }

    mutating func addGroup(to groupID: UUID) {
        updateGroup(groupID) { $0.children.append(.group(Group(op: .any, children: [.condition(Condition())]))) }
    }

    /// Removes a node. The root can't be removed; removing its last child leaves it empty (invalid),
    /// which the builder shows as an empty-group warning.
    mutating func remove(_ id: UUID) {
        func walk(_ group: inout Group) -> Bool {
            if let index = group.children.firstIndex(where: { $0.id == id }) {
                group.children.remove(at: index)
                return true
            }
            for index in group.children.indices {
                if case .group(var inner) = group.children[index], walk(&inner) {
                    group.children[index] = .group(inner)
                    return true
                }
            }
            return false
        }
        _ = walk(&root)
    }

    /// Replaces a non-root node with a new `all` group that contains it.
    mutating func wrap(_ id: UUID) {
        func walk(_ group: inout Group) -> Bool {
            if let index = group.children.firstIndex(where: { $0.id == id }) {
                group.children[index] = .group(Group(op: .all, children: [group.children[index]]))
                return true
            }
            for index in group.children.indices {
                if case .group(var inner) = group.children[index], walk(&inner) {
                    group.children[index] = .group(inner)
                    return true
                }
            }
            return false
        }
        _ = walk(&root)
    }
}
