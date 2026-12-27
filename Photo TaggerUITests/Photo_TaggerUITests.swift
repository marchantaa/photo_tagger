import XCTest

/// UI tests run the app with `-uiTesting YES`: Photos, AppleScript and the library database are
/// replaced by in-memory fakes, settings go to a throwaway defaults suite and saved filters to a
/// temporary folder, so nothing launches or writes to Photos. `-uiScenario` picks the setup.
///
/// Tests are `async` and every wait polls with `Task.sleep`, so the main thread is never blocked
/// (no `waitForExistence` / run-loop spinning on the main thread).
@MainActor
final class Photo_TaggerUITests: XCTestCase {
    private var app: XCUIApplication!

    // MARK: Scenarios

    func testDefaultLaunchIsReadyToPreview() async throws {
        try await launch()
        try await openFilters()
        let title = element("filtersEmptyStateTitle")
        try await requireText(title, contains: "Ready to preview")
        XCTAssertTrue(element("savedFilterRow.Football").exists)
        XCTAssertFalse(element("savedFilterMissingKeywordWarning").exists)
    }

    func testBadLibraryPathShowsUnreadableLibraryState() async throws {
        try await launch(scenario: "badLibraryPath")
        try await openFilters()
        let title = element("filtersEmptyStateTitle")
        try await requireText(title, contains: "Can't read the Photos library")
        let message = element("filtersEmptyStateMessage")
        XCTAssertTrue(message.exists)
        XCTAssertTrue(text(of: message).contains("can't open database"), text(of: message))
        XCTAssertTrue(element("filtersChooseLibraryButton").exists)
        XCTAssertFalse(element("filtersPreviewButton").isEnabled)
    }

    func testNoKeywordsShowsEmptyKeywordState() async throws {
        try await launch(scenario: "noKeywords")
        try await openFilters()
        let title = element("filtersEmptyStateTitle")
        try await requireText(title, contains: "No keywords in this library")
        XCTAssertTrue(element("filtersChooseLibraryButton").exists)
        XCTAssertFalse(element("filtersPreviewButton").isEnabled)
    }

    /// Also walks the album confirmation sheet end to end against the fake scripting seam.
    func testPhotosNotRunningNoteAndAlbumConfirmation() async throws {
        try await launch(scenario: "photosNotRunning")
        try await require(staticText("Open Photos and select some photos."))

        try await openFilters()
        let row = element("savedFilterRow.Football")
        try await require(row)
        row.click()

        let preview = element("filtersPreviewButton")
        let previewEnabled = await waitUntil { preview.isEnabled }
        XCTAssertTrue(previewEnabled, "Preview button never became enabled")
        preview.click()

        let count = element("filtersPreviewCount")
        try await require(count)
        XCTAssertTrue(text(of: count).contains("2 of 5 photos match"), text(of: count))
        XCTAssertTrue(element("photosNotRunningNote").exists)

        element("createAlbumButton").click()
        let nameField = element("albumNameField")
        try await require(nameField)
        XCTAssertEqual(nameField.value as? String, "Football")
        XCTAssertTrue(text(of: element("albumMatchCount")).contains("2 photo(s)"))
        let warning = element("albumReplaceWarning")
        let newAlbum = await waitUntil { self.text(of: warning).contains("A new album will be created.") }
        XCTAssertTrue(newAlbum, text(of: warning))
        XCTAssertTrue(element("albumCancelButton").exists)

        let create = element("albumCreateButton")
        XCTAssertTrue(create.isEnabled)
        create.click()

        let status = element("statusLabel")
        try await require(status)
        let built = await waitUntil { self.text(of: status).contains("Album “Football” has 2 photo(s).") }
        XCTAssertTrue(built, text(of: status))
    }

    func testMissingKeywordWarningWithLightModeScreenshot() async throws {
        try await launch(scenario: "missingKeywordWarning")
        try await openFilters()

        let flagged = element("savedFilterRow.Retired keyword")
        try await require(flagged)
        let warned = await waitUntil { self.text(of: flagged).contains("no longer in the library") }
        XCTAssertTrue(warned, text(of: flagged))
        XCTAssertTrue(text(of: flagged).contains("Retired Keyword"), text(of: flagged))

        let fine = element("savedFilterRow.Football")
        XCTAssertTrue(fine.exists)
        XCTAssertFalse(text(of: fine).contains("no longer in the library"), text(of: fine))

        attachScreenshot(named: "PhotoTagger-MissingKeywordWarning-LightMode")
    }

    // MARK: Helpers

    private struct WaitFailure: Error, CustomStringConvertible {
        let description: String
    }

    private func launch(scenario: String? = nil) async throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        var args = ["-uiTesting", "YES", "-uiAppearance", "light"]
        if let scenario { args += ["-uiScenario", scenario] }
        app.launchArguments = args
        app.launch()
        app.activate()
        self.app = app
        // The panel is an NSPanel, which XCTest may report as a window, dialog or floating
        // window depending on its style, so wait for its content (the Filters nav button)
        // rather than for `app.windows`.
        let ready = await waitUntil(timeout: 15) { app.buttons["Filters"].firstMatch.exists }
        guard ready else {
            XCTFail("The Photo Tagger panel didn't appear. Hierarchy:\n\(app.debugDescription)")
            throw WaitFailure(description: "panel didn't appear")
        }
    }

    private func openFilters() async throws {
        let button = app.buttons["Filters"].firstMatch
        try await require(button)
        button.click()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func staticText(_ string: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@ OR value == %@", string, string)).firstMatch
    }

    /// Label and value together: macOS puts a text's string in either, depending on the element.
    private func text(of element: XCUIElement) -> String {
        [element.label, element.value as? String ?? ""].joined(separator: " ")
    }

    /// Best-effort screenshot of the panel (whichever accessibility type XCTest gives it, else the
    /// whole screen). The screenshot is evidence, not an assertion: XCTest can fail to create the
    /// image (no screen-recording permission, headless host), and that must not fail the test, so
    /// any issue recorded while capturing is expected and non-strict.
    private func attachScreenshot(named name: String) {
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        XCTExpectFailure("Screenshot capture is best-effort and may fail on this host", options: options) {
            let target = [app.windows.firstMatch, app.dialogs.firstMatch].first { $0.exists }
            let shot = target?.screenshot() ?? XCUIScreen.main.screenshot()
            guard !shot.pngRepresentation.isEmpty else { return }
            let attachment = XCTAttachment(screenshot: shot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    /// Waits for `element` to exist and its text to contain `expected`. The empty state shows the
    /// loading title first, so the final title can lag the element's appearance.
    private func requireText(_ element: XCUIElement, contains expected: String, timeout: TimeInterval = 10,
                             file: StaticString = #filePath, line: UInt = #line) async throws {
        try await require(element, timeout: timeout, file: file, line: line)
        let matched = await waitUntil(timeout: timeout) { self.text(of: element).contains(expected) }
        guard matched else {
            XCTFail("Expected \"\(expected)\" in \"\(text(of: element))\"", file: file, line: line)
            throw WaitFailure(description: "text never contained \(expected)")
        }
    }

    /// Fails the test (and stops it) if `element` doesn't exist within `timeout`.
    private func require(_ element: XCUIElement, timeout: TimeInterval = 5,
                         file: StaticString = #filePath, line: UInt = #line) async throws {
        let found = await waitUntil(timeout: timeout) { element.exists }
        guard found else {
            XCTFail("Timed out waiting for \(element)", file: file, line: line)
            throw WaitFailure(description: "timed out waiting for \(element)")
        }
    }

    /// Polls `condition` with `Task.sleep`, which suspends instead of blocking the main thread.
    private func waitUntil(timeout: TimeInterval = 5, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return condition()
    }
}
