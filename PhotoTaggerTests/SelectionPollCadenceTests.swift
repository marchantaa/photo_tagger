import Foundation
import Testing
@testable import Photo_Tagger

struct SelectionPollCadenceTests {
    @Test func idlePollingBacksOffAndRemainsBounded() {
        var cadence = SelectionPollCadence()
        let delays = (0..<40).map { _ in cadence.delay(live: true, activity: false, retrySoon: false, fallback: 2) }
        #expect(delays.first == 0.05)
        #expect(delays.last == 1.0)
        #expect(delays.allSatisfy { $0 <= 1.0 })
        #expect(delays == delays.sorted())
    }

    @Test func activityAndUnstableSelectionRestoreFastPolling() {
        var cadence = SelectionPollCadence()
        for _ in 0..<20 { _ = cadence.delay(live: true, activity: false, retrySoon: false, fallback: 2) }
        #expect(cadence.delay(live: true, activity: true, retrySoon: false, fallback: 2) == 0.05)
        #expect(cadence.delay(live: true, activity: false, retrySoon: true, fallback: 2) == 0.15)
        #expect(cadence.delay(live: true, activity: false, retrySoon: false, fallback: 2) == 0.05)
        #expect(cadence.delay(live: false, activity: false, retrySoon: false, fallback: 2) == 2)
        #expect(cadence.delay(live: false, activity: false, retrySoon: true, fallback: 2) == 0.15)
    }

    @Test func readSelectionScriptSkipsCachedFilenamesAndKeepsFallback() {
        let script = PhotosAutomation.makeReadSelectionScript(skipFilenamesForIDs: ["ID-B", "ID-A"])
        #expect(script.contains("set skipNames to {\"ID-A\", \"ID-B\"}"))
        #expect(script.contains("if skipNames does not contain theId then"))
        #expect(script.contains("set kws to keywords of itemRef"))
        #expect(script.contains("set kws to keywords of media item id theId"))
    }

    @Test func idleFullReadIntervalIsSlowerThanIdentityPoll() {
        #expect(idleFullReadSeconds > pollSeconds)
    }
}
