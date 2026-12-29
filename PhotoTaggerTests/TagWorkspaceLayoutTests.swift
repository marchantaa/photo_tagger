import Testing
import Foundation
@testable import Photo_Tagger

@Suite("Tag workspace responsive layout")
struct TagWorkspaceLayoutTests {
    private let defaultPreferences = TagWorkspacePreferences()

    @Test(arguments: [600.0, 699, 700])
    func minimumTierUsesDrawers(_ width: Double) {
        let layout = TagWorkspaceEffectiveLayout.resolve(availableWidth: width, preferences: defaultPreferences)
        #expect(!layout.railInline)
        #expect(!layout.inspectorInline)
        #expect(layout.drawerTier)
    }

    @Test(arguments: [701.0, 809, 859])
    func compactTierKeepsInspectorAndCollapsesRail(_ width: Double) {
        let layout = TagWorkspaceEffectiveLayout.resolve(availableWidth: width, preferences: defaultPreferences)
        #expect(!layout.railInline)
        #expect(layout.inspectorInline)
        #expect(!layout.drawerTier)
        #expect(layout.centerWidth >= 360)
    }

    @Test(arguments: [860.0, 861, 960, 961, 962, 1139, 1140, 1141, 1280, 1440])
    func defaultPanesFitAtDualInlineFloor(_ width: Double) {
        let layout = TagWorkspaceEffectiveLayout.resolve(availableWidth: width, preferences: defaultPreferences)
        #expect(layout.railInline)
        #expect(layout.inspectorInline)
        #expect(layout.centerWidth >= 360)
    }

    @Test(arguments: [600.0, 699, 700, 701, 740, 741, 809, 859, 860, 861, 960, 961, 962, 1041, 1042, 1139, 1140, 1141, 1280, 1440])
    func customizedWidthsUseIndependentFeasibility(_ width: Double) {
        var preferences = defaultPreferences
        preferences.railWidth = 300
        preferences.inspectorWidth = 380
        let layout = TagWorkspaceEffectiveLayout.resolve(availableWidth: width, preferences: preferences)

        if width <= 700 {
            #expect(!layout.railInline && !layout.inspectorInline)
        } else if width < 741 {
            #expect(layout.railInline && !layout.inspectorInline)
        } else if width < 1042 {
            #expect(!layout.railInline && layout.inspectorInline)
        } else {
            #expect(layout.railInline && layout.inspectorInline)
        }
        #expect(layout.centerWidth >= 360)
    }

    @Test func manuallyHiddenPaneDoesNotBlockOtherPane() {
        var preferences = defaultPreferences
        preferences.inspectorVisible = false
        let railOnly = TagWorkspaceEffectiveLayout.resolve(availableWidth: 600, preferences: preferences)
        #expect(!railOnly.railInline && !railOnly.inspectorInline)

        let railAt701 = TagWorkspaceEffectiveLayout.resolve(availableWidth: 701, preferences: preferences)
        #expect(railAt701.railInline && !railAt701.inspectorInline)

        preferences.railVisible = false
        preferences.inspectorVisible = true
        let inspectorAt701 = TagWorkspaceEffectiveLayout.resolve(availableWidth: 701, preferences: preferences)
        #expect(!inspectorAt701.railInline && inspectorAt701.inspectorInline)
    }

    @Test func bothManuallyHiddenPanesStayHiddenAtWideWidths() {
        var preferences = defaultPreferences
        preferences.railVisible = false
        preferences.inspectorVisible = false

        let layout = TagWorkspaceEffectiveLayout.resolve(availableWidth: 1280, preferences: preferences)
        #expect(!layout.railInline && !layout.inspectorInline)
        #expect(!layout.drawerTier)
        #expect(layout.centerWidth == 1280)
    }

    @Test func openingOneDrawerReplacesTheOtherAndTappingItClosesIt() {
        let categoryOpen = TagWorkspaceEffectiveLayout.toggledDrawer(current: nil, requested: .categoryRail)
        #expect(categoryOpen == .categoryRail)

        let inspectorReplacesCategory = TagWorkspaceEffectiveLayout.toggledDrawer(
            current: categoryOpen,
            requested: .inspector
        )
        #expect(inspectorReplacesCategory == .inspector)

        let closed = TagWorkspaceEffectiveLayout.toggledDrawer(current: inspectorReplacesCategory, requested: .inspector)
        #expect(closed == nil)
    }

    @Test func lifecycleRestoresSavedPreferencesAfterResponsiveCollapse() {
        var preferences = defaultPreferences
        preferences.railWidth = 246
        preferences.inspectorWidth = 332
        let widths = [1280.0, 809, 600, 1280]
        let layouts = widths.map { TagWorkspaceEffectiveLayout.resolve(availableWidth: $0, preferences: preferences) }

        #expect(layouts[0].railInline && layouts[0].inspectorInline)
        #expect(!layouts[1].railInline && layouts[1].inspectorInline)
        #expect(!layouts[2].railInline && !layouts[2].inspectorInline)
        #expect(layouts[3].railInline && layouts[3].inspectorInline)
        #expect(preferences.railWidth == 246)
        #expect(preferences.inspectorWidth == 332)
    }

    @Test func preferencesPersistAcrossStoreRecreationAndResetPreservesUnrelatedValues() {
        let suiteName = "TagWorkspaceLayoutTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set("preserve me", forKey: "recent")
        defaults.set("other workspace preference", forKey: "filters.layout")

        let customized = TagWorkspacePreferences(
            railWidth: 276,
            railVisible: false,
            inspectorWidth: 346,
            inspectorVisible: true,
            density: .spacious,
            previewHeight: 222
        )
        customized.save(to: defaults)
        #expect(TagWorkspacePreferences(defaults: defaults) == customized)

        var reset = TagWorkspacePreferences(defaults: defaults)
        reset.reset()
        reset.save(to: defaults)
        #expect(TagWorkspacePreferences(defaults: defaults) == TagWorkspacePreferences())
        #expect(defaults.string(forKey: "recent") == "preserve me")
        #expect(defaults.string(forKey: "filters.layout") == "other workspace preference")
    }

    @Test func drawerBackgroundTapOnlyDismissesAndNeverActivatesKeyword() {
        #expect(DrawerInteractionPolicy.backgroundTap(drawerIsOpen: true) == .dismissDrawer)
        #expect(!DrawerInteractionPolicy.allowsBackgroundActivation(drawerIsOpen: true))
        #expect(DrawerInteractionPolicy.backgroundTap(drawerIsOpen: false) == .keywordActivation)
        #expect(DrawerInteractionPolicy.allowsBackgroundActivation(drawerIsOpen: false))
    }

    @Test func drawerFocusMovesIntoModalAndReturnsToItsAccessControl() {
        #expect(DrawerFocusPolicy.focusWhenOpened == .drawerClose)
        #expect(DrawerFocusPolicy.focusWhenClosed(
            previousDrawer: .categoryRail,
            railInline: false,
            inspectorInline: false
        ) == .categoryAccess)
        #expect(DrawerFocusPolicy.focusWhenClosed(
            previousDrawer: .inspector,
            railInline: true,
            inspectorInline: false
        ) == .inspectorAccess)
        #expect(DrawerFocusPolicy.focusWhenClosed(
            previousDrawer: .inspector,
            railInline: true,
            inspectorInline: true
        ) == nil)
    }

    @Test func overflowBadgeFormattingSupportsSingleAndMultipleDigits() {
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: 0) == nil)
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: 1) == "+1")
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: 2) == "+2")
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: 10) == "+10")
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: 139) == "+139")
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: -1) == nil)
    }

    @Test(arguments: [0, 1, 5, 14, 139])
    func overflowPresentationTracksSelectionTransitions(_ selectedCount: Int) {
        let availableSlots = Array(repeating: true, count: min(selectedCount, SelectionThumbnailAccounting.visibleLimit))
        let accounting = SelectionThumbnailAccounting(selectedCount: selectedCount, slotAvailability: availableSlots)
        let expectedOverflow = max(0, selectedCount - SelectionThumbnailAccounting.visibleLimit)

        #expect(accounting.overflowCount == expectedOverflow)
        #expect(accounting.representedCount + accounting.overflowCount == accounting.selectedCount)
        #expect(SelectionThumbnailAccounting.overflowBadgeText(for: accounting.overflowCount) == (expectedOverflow > 0 ? "+\(expectedOverflow)" : nil))
    }

    @Test func dividerDisplacementIsSignedAndMeasuredFromTheDragStart() {
        #expect(TagWorkspaceEffectiveLayout.resizedWidth(
            pane: .categoryRail,
            startWidth: 210,
            signedDisplacement: 60,
            availableWidth: 1280,
            otherInlineWidth: 288
        ) == 270)
        #expect(TagWorkspaceEffectiveLayout.resizedWidth(
            pane: .inspector,
            startWidth: 288,
            signedDisplacement: -60,
            availableWidth: 1280,
            otherInlineWidth: 210
        ) == 348)
        #expect(TagWorkspaceEffectiveLayout.resizedWidth(
            pane: .categoryRail,
            startWidth: 210,
            signedDisplacement: -40,
            availableWidth: 1280,
            otherInlineWidth: 288
        ) == 170)
    }

    @Test func activeRailDragStopsAtTheAvailableWidthLimit() {
        let width = TagWorkspaceEffectiveLayout.resizedWidth(
            pane: .categoryRail,
            startWidth: 210,
            signedDisplacement: 200,
            availableWidth: 900,
            otherInlineWidth: 240
        )
        #expect(width == 298)
        #expect(width >= 168)
    }

    @Test func paneAccessRestoresInlineWhenFeasibleWithoutChangingSavedWidths() {
        var preferences = TagWorkspacePreferences(railWidth: 270, railVisible: false, inspectorWidth: 340)
        let compact = TagWorkspaceEffectiveLayout.resolve(availableWidth: 701, preferences: preferences)
        #expect(!compact.railInline)
        #expect(compact.inspectorInline)

        preferences.railVisible = true
        let wide = TagWorkspaceEffectiveLayout.resolve(availableWidth: 980, preferences: preferences)
        #expect(wide.railInline && wide.inspectorInline)
        #expect(preferences.railWidth == 270)
        #expect(preferences.inspectorWidth == 340)
    }

    @Test func measuredInsetsAreRemovedBeforeResponsiveFeasibility() {
        let layout = TagWorkspaceEffectiveLayout.resolve(
            availableWidth: 900,
            preferences: TagWorkspacePreferences(),
            outerInsets: 40
        )
        #expect(layout.centerWidth >= 360)
    }

    @Test(arguments: [0, 1, 3, 4, 5, 6, 139])
    func thumbnailAccountingRepresentsEverySelectedAsset(_ count: Int) {
        let allAvailable = SelectionThumbnailAccounting(selectedCount: count, slotAvailability: Array(repeating: true, count: min(count, 8)))
        let noneAvailable = SelectionThumbnailAccounting(selectedCount: count, slotAvailability: Array(repeating: false, count: min(count, 8)))
        for accounting in [allAvailable, noneAvailable] {
            #expect(accounting.representedCount + accounting.overflowCount == count)
            #expect(accounting.representedCount == min(count, SelectionThumbnailAccounting.visibleLimit))
        }
        #expect(allAvailable.placeholderCount == 0)
        #expect(noneAvailable.placeholderCount == noneAvailable.representedCount)
    }

    @Test func mixedAvailabilityKeepsPlaceholdersInTheCount() {
        // The sixMixed fixture: thumbnails exist for items 1, 3, 5 only.
        let accounting = SelectionThumbnailAccounting(
            selectedCount: 6,
            slotAvailability: [false, true, false, true, false, true]
        )
        #expect(accounting.representedCount == 4)
        #expect(accounting.placeholderCount == 2)
        #expect(accounting.overflowCount == 2)
        #expect(accounting.representedCount + accounting.overflowCount == 6)
    }

    @Test func negativeOrMissingSlotsNeverBreakTheInvariant() {
        let accounting = SelectionThumbnailAccounting(selectedCount: 6, slotAvailability: [])
        #expect(accounting.representedCount + accounting.overflowCount == 6)
        #expect(SelectionThumbnailAccounting(selectedCount: -3, slotAvailability: []).selectedCount == 0)
    }

    @Test func drawerControlsUseConsistentAccessibleNames() {
        #expect(TagWorkspacePane.categoryRail.title == "Categories")
        #expect(TagWorkspacePane.categoryRail.accessibilityID == "tagDrawer.categoryRail")
        #expect(TagWorkspacePane.inspector.title == "Selection")
        #expect(TagWorkspacePane.inspector.accessibilityID == "tagDrawer.inspector")
        #expect(TagWorkspacePane.inspector.openingHelp == "Open the Selection drawer")
    }

}
