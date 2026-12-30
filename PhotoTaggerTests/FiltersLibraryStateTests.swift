import CoreFoundation
import Testing
@testable import Photo_Tagger

@Suite("FiltersLibraryState")
struct FiltersLibraryStateTests {
    @Test func loadingBeforeTheFirstReadFinishes() {
        let state = FiltersLibraryState.make(keywordCount: nil, hasAttemptedRead: false, lastError: nil)
        #expect(state == .loading)
        #expect(!state.canPreview)
        #expect(!state.offersChooseLibrary)
    }

    @Test func unavailableWhenTheFirstReadFails() {
        let state = FiltersLibraryState.make(keywordCount: nil, hasAttemptedRead: true,
                                             lastError: "can't open database")
        #expect(state == .unavailable(reason: "can't open database"))
        #expect(!state.canPreview)
        #expect(state.offersChooseLibrary)
        #expect(state.message.contains("can't open database"))
    }

    @Test func unavailableWithoutAReasonStillExplains() {
        let state = FiltersLibraryState.make(keywordCount: nil, hasAttemptedRead: true, lastError: nil)
        #expect(state == .unavailable(reason: "unknown error"))
    }

    @Test func noKeywordsWhenTheLibraryIsEmpty() {
        let state = FiltersLibraryState.make(keywordCount: 0, hasAttemptedRead: true, lastError: nil)
        #expect(state == .noKeywords)
        #expect(!state.canPreview)
        #expect(state.offersChooseLibrary)
    }

    @Test func readyWithKeywords() {
        let state = FiltersLibraryState.make(keywordCount: 12, hasAttemptedRead: true, lastError: nil)
        #expect(state == .ready)
        #expect(state.canPreview)
        #expect(!state.offersChooseLibrary)
    }

    /// The model keeps the last good snapshot when a later refresh fails, so Filters stays usable.
    @Test func anEarlierGoodReadWinsOverALaterFailure() {
        let state = FiltersLibraryState.make(keywordCount: 5, hasAttemptedRead: true,
                                             lastError: "unrecognized database layout")
        #expect(state == .ready)
    }

    @Test func everyStateHasTextAndASymbol() {
        let all: [FiltersLibraryState] = [.loading, .unavailable(reason: "x"), .noKeywords, .ready]
        for state in all {
            #expect(!state.title.isEmpty)
            #expect(!state.message.isEmpty)
            #expect(!state.systemImage.isEmpty)
        }
    }
}


@Suite("Filters layout tiers")
struct FiltersLayoutTierTests {
    @Test func boundaries() {
        #expect(FiltersLayoutTier.forWidth(639) == .stacked)
        #expect(FiltersLayoutTier.forWidth(640) == .twoPane)
        #expect(FiltersLayoutTier.forWidth(899) == .twoPane)
        #expect(FiltersLayoutTier.forWidth(900) == .threePane)
    }
}

@Suite("Filters thumbnail sizes")
struct FilterThumbnailSizeTests {
    @Test func sizesIncreaseFromTheOriginalDefault() {
        #expect(FilterThumbnailSize.small.tileSize == 72)
        #expect(FilterThumbnailSize.medium.tileSize > FilterThumbnailSize.small.tileSize)
        #expect(FilterThumbnailSize.large.tileSize > FilterThumbnailSize.medium.tileSize)
    }

    @Test func savedValuesRoundTripAndUnknownValuesUseDefault() {
        for size in FilterThumbnailSize.allCases {
            #expect(FilterThumbnailSize.resolve(size.rawValue) == size)
        }
        #expect(FilterThumbnailSize.resolve("unknown") == .small)
    }

    @Test func preferenceIsSeparateFromTagLayout() {
        #expect(FilterThumbnailSize.preferenceKey.hasPrefix("filters."))
        #expect(FilterThumbnailSize.preferenceKey != TagWorkspacePreferences.previewHeightKey)
    }
}
