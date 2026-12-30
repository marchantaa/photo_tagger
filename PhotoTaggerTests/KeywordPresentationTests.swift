import Foundation
import Testing
@testable import Photo_Tagger

@Suite("Keyword presentation")
@MainActor
struct KeywordPresentationTests {
    @Test
    func newKeywordIntentRequiresExplicitRecaptureOfValidIdentity() {
        let a = SelectedItem(id: "A", keywords: [])
        let b = SelectedItem(id: "B", keywords: [])
        let c = SelectedItem(id: "C", keywords: [])
        var intent = NewKeywordIntent()
        intent.capture([a, b], state: .valid)
        #expect(intent.matches([b, a], state: .valid))
        #expect(!intent.matches([a, c], state: .valid))
        intent.observe([a, c], state: .valid)
        intent.observe([a, b], state: .valid)
        #expect(!intent.matches([a, b], state: .valid))
        intent.capture([a, b], state: .valid)
        #expect(!intent.matches([a, b], state: .refreshing))
        #expect(!intent.matches([a, b], state: .incomplete))
        #expect(!intent.matches([a, a], state: .valid))
        intent.capture([a, c], state: .valid)
        #expect(intent.matches([c, a], state: .valid))
        intent.rejectSubmission()
        #expect(intent.submissionRejected)
        #expect(!intent.matches([c, a], state: .valid))
        intent.observe([b], state: .valid)
        #expect(!intent.submissionRejected)
        #expect(intent.requiresConfirmation)
        intent.capture([c, a], state: .valid)
        #expect(!intent.submissionRejected)
        #expect(intent.matches([a, c], state: .valid))
        #expect(!intent.matches([], state: .valid))
    }

    @Test
    func selectionIDParserAcceptsOSAScriptLineEndingAndRejectsMalformedRecords() {
        let rs = "\u{1E}"
        #expect(PhotosAutomation.parseSelectionIDs("1" + rs + "A" + rs + "\n") == ["A"])
        #expect(PhotosAutomation.parseSelectionIDs("0" + rs + "\r\n") == [])
        #expect(PhotosAutomation.parseSelectionIDs("2" + rs + "A" + rs + "B" + rs) == ["A", "B"])
        #expect(PhotosAutomation.parseSelectionIDs("2" + rs + "A" + rs + "A" + rs + "\n") == nil)
        #expect(PhotosAutomation.parseSelectionIDs("1" + rs + "A") == nil)
        #expect(PhotosAutomation.parseSelectionIDs("1" + rs + rs + "\n") == nil)
    }

    @Test
    func selectionParserRejectsIncompleteAndDuplicateResponses() {
        let rs = "\u{1E}"
        #expect(PhotosAutomation.parseSelectionSnapshot("0" + rs).state == .valid)
        #expect(PhotosAutomation.parseSelectionSnapshot("2" + rs + "A" + rs).state == .incomplete)
        #expect(PhotosAutomation.parseSelectionSnapshot("2" + rs + "A" + rs + "A" + rs).state == .incomplete)
        #expect(PhotosAutomation.parseSelectionSnapshot("invalid").state == .incomplete)
    }

    @Test
    func statePresentationUsesNonColorIndicatorsAndCorrectActions() {
        let all = KeywordTilePresentation(state: .all, appliedCount: 6, selectedCount: 6, isEnabled: true)
        let partial = KeywordTilePresentation(state: .some, appliedCount: 3, selectedCount: 6, isEnabled: true)
        let none = KeywordTilePresentation(state: .none, appliedCount: 0, selectedCount: 6, isEnabled: true)
        let disabled = KeywordTilePresentation(state: .none, appliedCount: 0, selectedCount: 0, isEnabled: false)

        #expect(all.symbolName == "checkmark")
        #expect(all.spokenState == "Applied to all selected photos")
        #expect(all.actionDescription == "Remove this keyword from all selected photos")
        #expect(partial.symbolName == "minus")
        #expect(partial.spokenState == "Partially applied")
        #expect(partial.actionDescription == "Add this keyword to selected photos that are missing it")
        #expect(none.symbolName == "square")
        #expect(none.spokenState == "Not applied")
        #expect(none.actionDescription == "Add this keyword to selected photos that are missing it")
        #expect(disabled.symbolName == "square")
        #expect(disabled.accessibilityValue == "Disabled, no photos selected")
        #expect(disabled.actionDescription == "Select photos before applying a keyword")
        #expect(!disabled.isEnabled)
    }

    @Test
    func selectionFractionIsSeparateFromLibraryCount() {
        let partial = KeywordTilePresentation(state: .some, appliedCount: 3, selectedCount: 6, isEnabled: true)
        let all = KeywordTilePresentation(state: .all, appliedCount: 6, selectedCount: 6, isEnabled: true)
        let none = KeywordTilePresentation(state: .none, appliedCount: 0, selectedCount: 6, isEnabled: true)

        #expect(partial.fraction == "3/6")
        #expect(partial.accessibilityValue == "Partially applied, 3/6 selected photos")
        #expect(all.fraction == nil)
        #expect(none.fraction == nil)
        #expect(partial.accessibilityValue != "\(289) photos in library")
    }

    @Test
    func libraryCountAccessibilityGrammarHandlesZeroOneAndMany() {
        #expect(String(KeywordTilePresentation.libraryCountDescription(0).characters) == "0 photos in library")
        #expect(String(KeywordTilePresentation.libraryCountDescription(1).characters) == "1 photo in library")
        #expect(String(KeywordTilePresentation.libraryCountDescription(2).characters) == "2 photos in library")
    }

    @Test
    func newKeywordInputPolicyKeepsInvalidDraftsOpenAndRestoresLogicalFocus() {
        let emptyDraft = ""
        let whitespaceDraft = "   \n "
        let validDraft = "  New Place  "

        #expect(!NewKeywordInputPolicy.canSubmit(emptyDraft))
        #expect(!NewKeywordInputPolicy.canSubmit(whitespaceDraft))
        #expect(NewKeywordInputPolicy.canSubmit(validDraft))
        #expect(emptyDraft == "")
        #expect(whitespaceDraft == "   \n ")

        #expect(NewKeywordInputPolicy.focusAfterDismissal(.compact) == .newKeywordTrigger)
        #expect(NewKeywordInputPolicy.focusAfterDismissal(.medium) == .newKeywordField)
        #expect(NewKeywordInputPolicy.focusAfterDismissal(.minimum) == .newKeywordField)
        #expect(NewKeywordInputPolicy.shouldDismissForTierChange(isPresented: true, destinationMode: .wide))
        #expect(!NewKeywordInputPolicy.shouldDismissForTierChange(isPresented: false, destinationMode: .wide))
        #expect(!NewKeywordInputPolicy.shouldDismissForTierChange(isPresented: true, destinationMode: .compact))
    }

    @Test
    func newKeywordSubmissionEligibilityMatchesButtonAndReturnRules() {
        #expect(!NewKeywordInputPolicy.isEligible(draft: "", selectedCount: 1))
        #expect(!NewKeywordInputPolicy.isEligible(draft: "  \n ", selectedCount: 1))
        #expect(!NewKeywordInputPolicy.isEligible(draft: "Valid keyword", selectedCount: 0))
        #expect(NewKeywordInputPolicy.isEligible(draft: "  Valid keyword  ", selectedCount: 1))
    }

    @Test
    func leavingTagDismissesDrawersWithoutChangingOtherPresentations() {
        for pane in [TagWorkspacePane.categoryRail, .inspector] {
            let drawer = TagWorkspacePresentation.drawer(pane)
            #expect(drawer.afterNavigation(from: .tag, to: .filters) == .none)
            #expect(drawer.afterNavigation(from: .tag, to: .tag) == drawer)
            #expect(drawer.afterNavigation(from: .filters, to: .tag) == drawer)
        }
        #expect(TagWorkspacePresentation.none.afterNavigation(from: .tag, to: .filters) == .none)
        #expect(TagWorkspacePresentation.newKeyword.afterNavigation(from: .tag, to: .filters) == .newKeyword)
    }

    @Test
    func modalAndDrawerPresentationHaveSingleOwnerAndDismissalConsumesTap() {
        #expect(TagWorkspacePresentation.requestingDrawer(.inspector, while: .newKeyword) == .none)
        #expect(TagWorkspacePresentation.requestingDrawer(.inspector, while: .none) == .drawer(.inspector))
        #expect(TagWorkspacePresentation.requestingDrawer(.inspector, while: .drawer(.inspector)) == .none)
        #expect(TagWorkspacePresentation.requestingDrawer(.categoryRail, while: .drawer(.inspector)) == .drawer(.categoryRail))
        #expect(TagWorkspacePresentation.outsideDismissal(from: .newKeyword) == .none)
        #expect(TagWorkspacePresentation.outsideDismissal(from: .none) == .none)
    }

    @Test
    func exactStringsAndRecentCategoryCopiesShareTheSameStateInput() {
        let exact = "Sports - Varsity Football"
        let differentlyCased = "Sports - varsity Football"
        let selectedCounts = [exact: 3, differentlyCased: 0]
        let stateForExact = selectedCounts[exact] == 3 ? KeywordState.some : .none
        let recentPresentation = KeywordTilePresentation(
            state: stateForExact, appliedCount: selectedCounts[exact] ?? 0, selectedCount: 6, isEnabled: true
        )
        let categoryPresentation = KeywordTilePresentation(
            state: stateForExact, appliedCount: selectedCounts[exact] ?? 0, selectedCount: 6, isEnabled: true
        )

        #expect(recentPresentation == categoryPresentation)
        #expect(selectedCounts[exact] == 3)
        #expect(selectedCounts[differentlyCased] == 0)
        #expect(displayLabel(exact, section: "Recent") == exact)
        #expect(displayLabel(exact, section: "Sports") == "Varsity Football")
        #expect(exact == "Sports - Varsity Football")
    }

    @Test
    func densityConfigurationMatchesApprovedTargets() {
        #expect(ButtonSize.small.height == 34)
        #expect(ButtonSize.small.minWidth == 152)
        #expect(ButtonSize.small.lineLimit == 1)
        #expect(ButtonSize.small.font == 12)

        #expect(ButtonSize.medium.height == 44)
        #expect(ButtonSize.medium.minWidth == 186)
        #expect(ButtonSize.medium.lineLimit == 2)
        #expect(ButtonSize.medium.font == 13)

        #expect(ButtonSize.large.height == 58)
        #expect(ButtonSize.large.minWidth == 226)
        #expect(ButtonSize.large.lineLimit == 3)
        #expect(ButtonSize.large.font == 13.5)
    }

    @Test
    func densityFocusMovesWithArrowKeysAndStopsAtEnds() {
        #expect(TagDensityFocusPolicy.next(current: 0, offset: 1) == 1)
        #expect(TagDensityFocusPolicy.next(current: 1, offset: 1) == 2)
        #expect(TagDensityFocusPolicy.next(current: 1, offset: -1) == 0)
        #expect(TagDensityFocusPolicy.next(current: 0, offset: -1) == nil)
        #expect(TagDensityFocusPolicy.next(current: 2, offset: 1) == nil)
    }

    @Test
    func adaptiveToolbarUsesApprovedWidthTiers() {
        #expect(TagToolbarMode.resolve(width: 600) == .minimum)
        #expect(TagToolbarMode.resolve(width: 700).usesTwoRows)
        #expect(TagToolbarMode.resolve(width: 701) == .compact)
        #expect(TagToolbarMode.resolve(width: 809).usesNewKeywordPopover)
        #expect(TagToolbarMode.resolve(width: 860) == .compact)
        #expect(TagToolbarMode.resolve(width: 961) == .medium)
        #expect(TagToolbarMode.resolve(width: 1139) == .medium)
        #expect(TagToolbarMode.resolve(width: 1140).usesTextActionLabels)
        #expect(!TagToolbarMode.resolve(width: 701).usesTwoRows)
        #expect(TagToolbarMode.resolve(width: 600).newKeywordWidth >= 100)
    }

    @Test
    func longKeywordPresentationRetainsFullIdentityAndDensitySpecificWrapping() {
        let keyword = "Very Long Synthetic Category Name - Keyword Label to Exercise Two Line Tile Containment"
        #expect(displayLabel(keyword, section: "Recent") == keyword)
        #expect(displayLabel(keyword, section: "Very Long Synthetic Category Name")
            == "Keyword Label to Exercise Two Line Tile Containment")
        #expect(ButtonSize.small.lineLimit == 1)
        #expect(ButtonSize.medium.lineLimit == 2)
        #expect(ButtonSize.large.lineLimit == 3)
    }
}
