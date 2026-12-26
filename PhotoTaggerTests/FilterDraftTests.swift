import Testing
import Foundation
@testable import Photo_Tagger

private let universe: [Set<String>] = (0..<8).map { mask in
    Set(["a", "b", "c"].enumerated().compactMap { mask & (1 << $0.offset) != 0 ? $0.element : nil })
}

/// Same photos matched for every keyword subset.
private func equivalent(_ x: F, _ y: F) -> Bool {
    universe.allSatisfy { x.matches($0) == y.matches($0) }
}

private func nested(_ levels: Int) -> F {
    var e = F.has("a")
    for _ in 0..<levels { e = .and([e]) }
    return e
}

@Suite("FilterDraft conversion")
struct FilterDraftConversionTests {
    /// Shapes the draft represents directly must come back identical.
    static let exactShapes: [F] = [
        .and([.has("a"), .has("b")]),
        .or([.has("a"), .missing("b")]),
        .not(.or([.has("a"), .has("b")])),
        .not(.and([.has("a"), .has("b")])),
        .and([.or([.has("a"), .has("b")]), .not(.and([.missing("c"), .has("a")]))]),
        .and([.has("a")]),
        .and([]),
        .or([.has("")]),
    ]

    @Test(arguments: exactShapes)
    func exactRoundTrip(_ expression: F) {
        #expect(FilterDraft(expression).expression == expression)
    }

    /// Shapes with no direct draft form keep their meaning even though they are rewritten.
    static let fallbackShapes: [F] = [
        .has("a"),
        .missing("a"),
        .not(.not(.has("a"))),
        .and([.not(.not(.has("a"))), .has("b")]),
        .not(.not(.and([.has("a"), .has("b")]))),
    ]

    @Test(arguments: fallbackShapes)
    func fallbackKeepsMeaning(_ expression: F) {
        #expect(equivalent(FilterDraft(expression).expression, expression))
    }

    @Test func bareConditionIsWrappedInAnAllGroup() {
        let draft = FilterDraft(.has("a"))
        #expect(draft.root.op == .all)
        #expect(draft.expression == .and([.has("a")]))
    }

    @Test func operatorsMapToExpressionShapes() {
        func expr(_ op: FilterDraft.GroupOperator) -> F {
            let draft = FilterDraft(root: .init(op: op, children: [.condition(.init(keyword: "a"))]))
            return draft.expression
        }
        #expect(expr(.all) == .and([.has("a")]))
        #expect(expr(.any) == .or([.has("a")]))
        #expect(expr(.none) == .not(.or([.has("a")])))
        #expect(expr(.notAll) == .not(.and([.has("a")])))
    }

    @Test func newDraftIsInvalidUntilAKeywordIsChosen() {
        var draft = FilterDraft()
        #expect(!draft.isValid)
        let id = draft.root.children[0].id
        draft.updateCondition(id) { $0.keyword = "a" }
        #expect(draft.isValid)
        #expect(draft.expression == .and([.has("a")]))
    }
}

@Suite("FilterDraft validation")
struct FilterDraftValidationTests {
    static let expressions: [F] = [
        .and([.has("a")]),
        .and([.has(""), .has("   ")]),
        .and([]),
        .or([]),
        .not(.or([])),
        .not(.and([])),
        .and([.or([.has("a"), .has("")]), .and([])]),
        .missing(""),
        nested(F.maxDepth - 1),
        nested(F.maxDepth),
        nested(F.maxDepth + 3),
        .not(nested(F.maxDepth - 1)),
        .and([.missing("a"), .not(.or([.has("a"), .not(.and([.missing("b")]))]))]),
    ]

    /// The plan's rule: the draft is clean exactly when `validate()` is clean.
    @Test(arguments: expressions)
    func cleanExactlyWhenExpressionIsValid(_ expression: F) {
        let draft = FilterDraft(expression)
        #expect(draft.issues().isEmpty == draft.expression.validate().isEmpty)
    }

    @Test func eachOffendingRowIsFlaggedSeparately() {
        let draft = FilterDraft(.and([.has(""), .or([.has("a"), .has("")])]))
        let flagged = draft.issues()
        #expect(flagged.count == 2)
        #expect(flagged.values.allSatisfy { $0 == [.blankKeyword] })
    }

    @Test func emptyGroupIsFlaggedOnTheGroupWithItsKind() {
        let draft = FilterDraft(.and([.has("a"), .not(.or([]))]))
        let flagged = draft.issues()
        #expect(flagged.count == 1)
        #expect(flagged.values.first == [.emptyGroup("OR")])
    }

    @Test func tooDeepIsFlaggedOnTheDeepNode() {
        let draft = FilterDraft(nested(F.maxDepth + 2))
        #expect(draft.issues().values.contains { $0.contains(.tooDeep) })
    }
}

@Suite("FilterDraft editing")
struct FilterDraftEditingTests {
    @Test func addConditionAndGroup() {
        var draft = FilterDraft()
        draft.addCondition(to: draft.root.id)
        draft.addGroup(to: draft.root.id)
        #expect(draft.root.children.count == 3)
        guard case .group(let g) = draft.root.children[2] else { Issue.record("expected a group"); return }
        #expect(g.children.count == 1)
    }

    @Test func updateReachesNestedNodes() {
        var draft = FilterDraft(.and([.or([.has("a")])]))
        guard case .group(let inner) = draft.root.children[0],
              case .condition(let c) = inner.children[0] else { Issue.record("shape"); return }
        draft.updateCondition(c.id) { $0.keyword = "z"; $0.match = .missing }
        draft.updateGroup(inner.id) { $0.op = .none }
        #expect(draft.expression == .and([.not(.or([.missing("z")]))]))
    }

    @Test func removeDeletesNestedNodeAndIgnoresUnknownIDs() {
        var draft = FilterDraft(.and([.has("a"), .or([.has("b"), .has("c")])]))
        guard case .group(let inner) = draft.root.children[1] else { Issue.record("shape"); return }
        draft.remove(inner.children[0].id)
        #expect(draft.expression == .and([.has("a"), .or([.has("c")])]))
        let before = draft
        draft.remove(UUID())
        draft.updateCondition(UUID()) { $0.keyword = "x" }
        #expect(draft == before)
    }

    @Test func rootCannotBeRemoved() {
        var draft = FilterDraft()
        draft.remove(draft.root.id)
        #expect(draft.root.children.count == 1)
    }

    @Test func wrapPutsANodeInsideANewAllGroup() {
        var draft = FilterDraft(.or([.has("a"), .has("b")]))
        draft.wrap(draft.root.children[0].id)
        #expect(draft.expression == .or([.and([.has("a")]), .has("b")]))
    }
}
