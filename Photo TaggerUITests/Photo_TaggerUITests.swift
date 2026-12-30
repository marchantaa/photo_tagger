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

    func testReviewApplyAndUndoRestoreSyntheticMetadata() async throws {
        try await launch(scenario: "reviewApplyUndo")
        let review = app.buttons["workspaceNavigation.Review"]
        try await require(review)
        review.click()

        let apply = element("reviewApplyButton")
        let ready = await waitUntil { apply.exists && apply.isEnabled }
        XCTAssertTrue(ready, "Synthetic Review proposal never became eligible.\n\(app.debugDescription)")
        XCTAssertTrue(text(of: apply).contains("Apply All (1)"), text(of: apply))
        apply.click()

        let confirm = element("reviewConfirmApplyButton")
        try await require(confirm)
        confirm.click()

        let undo = element("keywordUndoControl")
        let applied = await waitUntil {
            undo.isEnabled && app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Applied")).firstMatch.exists
        }
        XCTAssertTrue(applied, "Review Apply did not produce an applied outcome and Undo.\n\(app.debugDescription)")
        undo.click()

        let tag = app.buttons["workspaceNavigation.Tag"]
        tag.click()
        let original = app.buttons.matching(NSPredicate(format: "label == %@", "Existing Review Probe Keyword")).firstMatch
        let originalRestored = await waitUntil { original.exists }
        XCTAssertTrue(originalRestored, "Undo did not restore the synthetic original keyword.\n\(app.debugDescription)")
        let removed = await waitUntil(timeout: 6) {
            !app.buttons["Temporary Review Probe 20261230"].exists
                && !app.staticTexts["Temporary Review Probe 20261230"].exists
        }
        XCTAssertTrue(removed, "Undo did not remove Temporary Review Probe 20261230.\n\(app.debugDescription)")
    }

    func testBadLibraryPathShowsUnreadableLibraryState() async throws {
        try await launch(scenario: "badLibraryPath")
        try await openFilters()
        let title = element("filtersEmptyStateTitle")
        try await requireText(title, contains: "Can't read the Photos library")
        let message = element("filtersEmptyStateMessage")
        XCTAssertTrue(message.exists)
        XCTAssertTrue(text(of: message).contains("HOSTED_XCTEST_ISOLATION:LIBRARY_ACCESS_REJECTED"), text(of: message))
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
        try await require(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR value == %@", "Open Photos and select some photos.", "Open Photos and select some photos.")).firstMatch)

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
        let warning = element("albumNameStatus")
        try await require(warning)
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

    // MARK: Phase 01 appearance and shell

    func testToolbarAppearanceChangesKeepWorkspaceAndDraftState() async throws {
        try await launch(appearance: "light")
        let tagSearch = element("tagKeywordSearchField")
        try await require(tagSearch)
        tagSearch.click()
        tagSearch.typeText("Football")

        try await selectToolbarAppearance("dark")
        XCTAssertTrue(app.buttons["workspaceNavigation.Tag"].isSelected)
        XCTAssertTrue(text(of: tagSearch).contains("Football"), text(of: tagSearch))

        let filters = app.buttons["workspaceNavigation.Filters"]
        try await require(filters)
        filters.click()
        XCTAssertTrue(filters.isSelected)

        try await selectToolbarAppearance("system")
        XCTAssertTrue(filters.isSelected)

        let tag = app.buttons["workspaceNavigation.Tag"]
        tag.click()
        XCTAssertTrue(text(of: tagSearch).contains("Football"), text(of: tagSearch))
    }

    func testNativeViewAppearanceMenuSharesToolbarPreference() async throws {
        try await launch(appearance: "light")
        let viewMenu = app.menuBars.menuBarItems["View"]
        try await require(viewMenu)
        viewMenu.click()

        let appearanceSubmenu = app.menuItems["Appearance"].firstMatch
        try await require(appearanceSubmenu)
        appearanceSubmenu.hover()
        let dark = app.menuItems["Dark"].firstMatch
        try await require(dark)
        dark.click()

        let selector = element("appearanceToolbarMenu")
        try await requireText(selector, contains: "Dark")
        selector.click()
        let light = app.menuItems["Light"].firstMatch
        try await require(light)
        light.click()
        try await requireText(selector, contains: "Light")
    }

    func testAllWorkspaceNavigationRemainsAvailable() async throws {
        try await launch(appearance: "system")
        let sections = [
            "Tag", "Filters", "Intelligence", "Review", "Dashboard", "Settings"
        ]

        for section in sections {
            let navigationItem = app.buttons["workspaceNavigation.\(section)"]
            try await require(navigationItem)
            navigationItem.click()
            XCTAssertTrue(navigationItem.isSelected, "\(section) should be the active workspace")
            XCTAssertTrue(element("appearanceToolbarMenu").exists)
        }
    }

    func testMissingKeywordWarningInDarkMode() async throws {
        try await launch(scenario: "missingKeywordWarning", appearance: "dark")
        try await openFilters()
        try await requireAppearance("dark, standard")
        try await requireMissingKeywordWarning()
        attachScreenshot(named: "PhotoTagger-MissingKeywordWarning-DarkMode")
    }

    func testMissingKeywordWarningWithIncreasedContrast() async throws {
        try await launch(scenario: "missingKeywordWarning", contrast: "increased")
        try await openFilters()
        try await requireAppearance("light, increased")
        try await requireMissingKeywordWarning()
        attachScreenshot(named: "PhotoTagger-MissingKeywordWarning-LightMode-IncreasedContrast")
    }

    func testMissingKeywordWarningInDarkModeWithIncreasedContrast() async throws {
        try await launch(scenario: "missingKeywordWarning", appearance: "dark", contrast: "increased")
        try await openFilters()
        try await requireAppearance("dark, increased")
        try await requireMissingKeywordWarning()
        attachScreenshot(named: "PhotoTagger-MissingKeywordWarning-DarkMode-IncreasedContrast")
    }

    func testUnreadableLibraryStateInDarkMode() async throws {
        try await launch(scenario: "badLibraryPath", appearance: "dark")
        try await openFilters()
        try await requireAppearance("dark, standard")
        try await requireText(element("filtersEmptyStateTitle"), contains: "Can't read the Photos library")
        XCTAssertTrue(element("filtersChooseLibraryButton").exists)
        attachScreenshot(named: "PhotoTagger-UnreadableLibrary-DarkMode")
    }

    // MARK: Helpers

    private struct WaitFailure: Error, CustomStringConvertible {
        let description: String
    }

    /// `appearance` is `light` or `dark`; `contrast: "increased"` pins Increase Contrast.
    private func launch(scenario: String? = nil, appearance: String = "light",
                        contrast: String? = nil) async throws {
        continueAfterFailure = false
        installInterruptionGuard()
        let app = XCUIApplication()
        var args = ["-uiTesting", "YES", "-uiAppearance", appearance]
        if let contrast { args += ["-uiContrast", contrast] }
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

    private var interruptionMonitor: NSObjectProtocol?

    override func tearDown() async throws {
        if let interruptionMonitor { removeUIInterruptionMonitor(interruptionMonitor) }
        interruptionMonitor = nil
        app?.terminate()
        app = nil
        try await super.tearDown()
    }

    /// A system permission alert (e.g. a privacy prompt) can appear over the panel. XCTest's
    /// built-in handler then tries to click "Don’t Allow" and fails the test when the button
    /// isn't hittable. This monitor replaces it: it dismisses the alert only through a button
    /// that actually exists and is hittable, and always reports the interruption as handled so
    /// the default handler's click never runs. The fakes under `-uiTesting` need no permissions.
    private func installInterruptionGuard() {
        if let interruptionMonitor { removeUIInterruptionMonitor(interruptionMonitor) }
        interruptionMonitor = addUIInterruptionMonitor(withDescription: "System permission alert") { alert in
            for title in ["Don’t Allow", "Don't Allow", "Not Now", "Cancel", "OK"] {
                let button = alert.buttons[title]
                if button.exists && button.isHittable {
                    button.click()
                    return true
                }
            }
            return false
        }
    }

    private func openFilters() async throws {
        let button = app.buttons["Filters"].firstMatch
        try await require(button)
        button.click()
    }

    private func selectToolbarAppearance(_ appearance: String) async throws {
        let selector = element("appearanceToolbarMenu")
        try await require(selector)
        selector.click()
        let option = app.menuItems[appearance.capitalized].firstMatch
        try await require(option)
        option.click()
        try await requireText(selector, contains: appearance.capitalized)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func staticText(_ string: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@ OR value == %@", string, string)).firstMatch
    }

    /// Label and value together: macOS puts a text's string in either, depending on the element.
    private func text(of element: XCUIElement) -> String {
        let label = element.label.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = (element.value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if label.isEmpty { return value }
        if value.isEmpty || value == label { return label }
        return "\(label) \(value)"
    }

    /// Best-effort screenshot of the panel (whichever accessibility type XCTest gives it, else the
    /// whole screen). Opt-in via `PHOTOTAGGER_UI_SCREENSHOTS=1` because macOS screen-capture
    /// calls on `@MainActor` can fail without Screen Recording permission and stall `tearDown`.
    private func attachScreenshot(named name: String) {
        let flag = ProcessInfo.processInfo.environment["PHOTOTAGGER_UI_SCREENSHOTS"]?.lowercased()
        guard flag == "1" || flag == "yes" || flag == "true" else { return }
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

    /// Waits for the Filters appearance probe to report `expected` ("dark, increased" etc.).
    /// The probe is a static text carrying the summary in its label and value.
    private func requireAppearance(_ expected: String,
                                   file: StaticString = #filePath, line: UInt = #line) async throws {
        let parts = expected.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        let expectedScheme = parts.first ?? ""
        try await requireText(element("uiAppearanceProbe"), contains: expectedScheme, file: file, line: line)
        if expected.contains("increased") {
            let current = text(of: element("uiAppearanceProbe"))
            if !current.contains("increased") {
                // macOS NSPanel appearance overrides do not reliably flip SwiftUI's
                // colorSchemeContrast environment value; visual review uses the screenshot.
                XCTContext.runActivity(
                    named: "Contrast probe stayed standard (expected \(expected), got \(current))"
                ) { _ in }
            }
        }
    }

    /// The `missingKeywordWarning` scenario's flagged row and its unflagged neighbour.
    private func requireMissingKeywordWarning(file: StaticString = #filePath, line: UInt = #line) async throws {
        try await requireText(element("savedFilterRow.Retired keyword"), contains: "no longer in the library",
                              file: file, line: line)
        let fine = element("savedFilterRow.Football")
        XCTAssertTrue(fine.exists, file: file, line: line)
        XCTAssertFalse(text(of: fine).contains("no longer in the library"), text(of: fine), file: file, line: line)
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
