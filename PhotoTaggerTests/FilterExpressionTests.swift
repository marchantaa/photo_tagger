import Testing
import Foundation
@testable import Photo_Tagger

// Permanent version of the throwaway checks used during Phase 3 QA.
// Contract under test: the header comment of SmartFilter.swift.

private typealias F = FilterExpression

/// Every subset of a small keyword universe, so truth tables are exhaustive.
private let keywordSets: [Set<String>] = {
    let universe = ["a", "b", "c"]
    return (0..<(1 << universe.count)).map { mask in
        Set(universe.enumerated().compactMap { mask & (1 << $0.offset) != 0 ? $0.element : nil })
    }
}()

// MARK: - Evaluation

@Suite("FilterExpression evaluation")
struct FilterEvaluationTests {
    @Test func hasMatchesExactKeyword() {
        #expect(F.has("dog").matches(["dog"]))
        #expect(!F.has("dog").matches(["cat"]))
    }

    @Test func hasNeverMatchesAPhotoWithNoKeywords() {
        #expect(!F.has("dog").matches([]))
    }

    @Test func hasIsCaseSensitive() {
        #expect(!F.has("dog").matches(["Dog"]))
        #expect(!F.has("Dog").matches(["dog"]))
    }

    @Test func hasPreservesUnicodeAndGroupSeparators() {
        #expect(F.has("café 🐶").matches(["café 🐶"]))
        #expect(F.has("Family - Mom").matches(["Family - Mom"]))
        // The umbrella name does not match its " - " children.
        #expect(!F.has("Family").matches(["Family - Mom"]))
    }

    @Test func missingMatchesPhotosWithoutTheKeywordIncludingUntagged() {
        #expect(F.missing("dog").matches([]))
        #expect(F.missing("dog").matches(["cat"]))
        #expect(!F.missing("dog").matches(["dog"]))
    }

    @Test(arguments: keywordSets)
    func andOrMatchTheirDefinitions(_ set: Set<String>) {
        let a = set.contains("a"), b = set.contains("b")
        #expect(F.and([.has("a"), .has("b")]).matches(set) == (a && b))
        #expect(F.or([.has("a"), .has("b")]).matches(set) == (a || b))
    }

    @Test(arguments: keywordSets)
    func singleChildGroupEqualsItsChild(_ set: Set<String>) {
        let child = F.has("a")
        #expect(F.and([child]).matches(set) == child.matches(set))
        #expect(F.or([child]).matches(set) == child.matches(set))
    }

    @Test(arguments: keywordSets)
    func doubleNegationIsIdentity(_ set: Set<String>) {
        #expect(F.not(.not(.has("a"))).matches(set) == F.has("a").matches(set))
    }

    @Test(arguments: keywordSets)
    func deMorganEquivalences(_ set: Set<String>) {
        let notAnd = F.not(.and([.has("a"), .has("b")]))
        let orMissing = F.or([.missing("a"), .missing("b")])
        #expect(notAnd.matches(set) == orMissing.matches(set))

        let notOr = F.not(.or([.has("a"), .has("b")]))
        let andMissing = F.and([.missing("a"), .missing("b")])
        #expect(notOr.matches(set) == andMissing.matches(set))
    }

    @Test func nestedGroupsEvaluateCorrectly() {
        // (a OR (b AND NOT c)) AND NOT d
        let f = F.and([.or([.has("a"), .and([.has("b"), .not(.has("c"))])]), .missing("d")])
        #expect(f.validate().isEmpty)
        #expect(f.matches(["a"]))
        #expect(f.matches(["b"]))
        #expect(!f.matches(["b", "c"]))
        #expect(!f.matches(["a", "d"]))
        #expect(!f.matches([]))
    }
}

// MARK: - Validation

@Suite("FilterExpression validation")
struct FilterValidationTests {
    private func nested(_ depth: Int) -> F {
        var e = F.has("x")
        for _ in 0..<depth { e = .not(e) }
        return e
    }

    @Test func validFiltersReportNothing() {
        #expect(F.has("a").validate().isEmpty)
        #expect(F.and([.has("a"), .or([.has("b")])]).validate().isEmpty)
    }

    @Test func emptyGroupsAreInvalid() {
        #expect(F.and([]).validate() == [.emptyGroup("AND")])
        #expect(F.or([]).validate() == [.emptyGroup("OR")])
        #expect(F.and([.has("a"), .or([])]).validate() == [.emptyGroup("OR")])
    }

    @Test(arguments: ["", "   ", "\t", "\n", " \t\n "])
    func blankKeywordsAreInvalid(_ keyword: String) {
        #expect(F.has(keyword).validate() == [.blankKeyword])
    }

    @Test func depthLimitIsInclusive() {
        #expect(nested(F.maxDepth).validate().isEmpty)
        #expect(nested(F.maxDepth + 1).validate() == [.tooDeep])
    }

    @Test func issuesAreDeduplicatedInFirstSeenOrder() {
        let f = F.and([.has(""), .or([]), .and([]), .has(" ")])
        #expect(f.validate() == [.blankKeyword, .emptyGroup("OR"), .emptyGroup("AND")])
    }

    @Test func manyIdenticalProblemsReportOnce() {
        let f = F.and((0..<2_000).map { _ in F.has("") })
        #expect(f.validate() == [.blankKeyword])
    }

    @Test func everyIssueHasAUserFacingMessage() {
        let issues: [F.Issue] = [.blankKeyword, .emptyGroup("AND"), .emptyGroup("OR"), .tooDeep]
        for issue in issues { #expect(!issue.message.isEmpty) }
    }

    @Test func largeFilterValidatesAndEvaluates() {
        let big = F.or((0..<5_000).map { F.has("k\($0)") })
        #expect(big.validate().isEmpty)
        #expect(big.matches(["k4999"]))
        #expect(!big.matches(["zzz"]))
    }
}

// MARK: - Codable

@Suite("FilterExpression Codable")
struct FilterCodableTests {
    private static let samples: [F] = [
        .has("a"),
        .missing("z"),
        .and([.has("a"), .has("b")]),
        .or([.has("a")]),
        .not(.has("é")),
        .and([]),
        .and([.or([.has("a"), .and([.has("b"), .not(.has("c"))])]), .missing("d")]),
    ]

    @Test(arguments: samples)
    func roundTripsEveryShape(_ filter: F) throws {
        let data = try JSONEncoder().encode(filter)
        #expect(try JSONDecoder().decode(F.self, from: data) == filter)
    }
}

// MARK: - Summary

@Suite("FilterExpression summary")
struct FilterSummaryTests {
    @Test func simpleForms() {
        #expect(F.has("A").summary == "has “A”")
        #expect(F.missing("A").summary == "doesn't have “A”")
    }

    @Test func nestedGroupsAreParenthesisedSoPrecedenceIsUnambiguous() {
        let andOverOr = F.and([.has("A"), .or([.has("B"), .has("C")])])
        let orOverAnd = F.or([.and([.has("A"), .has("B")]), .has("C")])
        #expect(andOverOr.summary == "has “A” AND (has “B” OR has “C”)")
        #expect(orOverAnd.summary == "(has “A” AND has “B”) OR has “C”")
        #expect(andOverOr.summary != orOverAnd.summary)
    }

    @Test func negatedGroupsAndSingleChildGroups() {
        #expect(F.not(.and([.has("A"), .has("B")])).summary == "not (has “A” AND has “B”)")
        #expect(F.and([.or([.has("A")]), .has("B")]).summary == "has “A” AND has “B”")
    }

    @Test func emptyGroupsAreLabelled() {
        #expect(F.and([]).summary == "(empty AND)")
        #expect(F.or([]).summary == "(empty OR)")
    }
}
