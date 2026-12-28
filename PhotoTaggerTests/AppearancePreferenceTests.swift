import Foundation
import SwiftUI
import Testing
@testable import Photo_Tagger

@MainActor
@Suite("AppAppearancePreference")
struct AppearancePreferenceTests {
    private enum DefaultsTestError: Error {
        case suiteUnavailable
    }

    private func makeDefaults() throws -> (UserDefaults, String) {
        let suiteName = "PhotoTagger.AppearanceTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            throw DefaultsTestError.suiteUnavailable
        }
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }

    @Test
    func initializesWithSafeFallbackWhenApplicationAppearanceIsUnavailable() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = AppAppearanceStore(defaults: defaults, initialSystemAppearance: nil)
        #expect(store.systemColorScheme == .light)
        #expect(store.preference == .system)
        #expect(store.preference.resolvedColorScheme(systemColorScheme: store.systemColorScheme) == .light)
    }

    @Test
    func resolvesFallbackWhenAppearanceBecomesAvailable() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = AppAppearanceStore(defaults: defaults, initialSystemAppearance: nil)
        let darkAppearance = try #require(NSAppearance(named: .darkAqua))
        store.systemAppearanceDidChange(to: darkAppearance, source: "test")

        #expect(store.systemColorScheme == .dark)
        #expect(store.preference.resolvedColorScheme(systemColorScheme: store.systemColorScheme) == .dark)
    }

    @Test
    func systemAppearanceResolutionUsesTheEffectiveAppKitAppearance() throws {
        let lightAppearance = try #require(NSAppearance(named: .aqua))
        let darkAppearance = try #require(NSAppearance(named: .darkAqua))

        #expect(AppAppearancePreference.systemColorScheme(for: lightAppearance, fallback: .dark) == .light)
        #expect(AppAppearancePreference.systemColorScheme(for: darkAppearance, fallback: .light) == .dark)
    }

    @Test
    func selectionPersistsAcrossStoreRecreation() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let firstStore = AppAppearanceStore(defaults: defaults)
        firstStore.select(.dark)
        #expect(defaults.string(forKey: AppAppearancePreference.storageKey) == "dark")

        let relaunchedStore = AppAppearanceStore(defaults: defaults)
        #expect(relaunchedStore.preference == .dark)
        relaunchedStore.select(.light)
        #expect(AppAppearanceStore(defaults: defaults).preference == .light)
    }

    @Test
    func oneStoreSelectionIsTheSharedValueForToolbarAndMenuConsumers() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let sharedStore = AppAppearanceStore(defaults: defaults)
        let toolbarConsumer = sharedStore
        let menuConsumer = sharedStore

        toolbarConsumer.select(.dark)
        #expect(menuConsumer.preference == .dark)
        menuConsumer.select(.system)
        #expect(toolbarConsumer.preference == .system)
    }

    @Test
    func uiTestAppearanceArgumentOverridesOnlyTheInitialPreference() {
        #expect(AppAppearancePreference.uiTestOverride(arguments: ["app", "-uiAppearance", "dark"]) == .dark)
        #expect(AppAppearancePreference.uiTestOverride(arguments: ["app", "-uiAppearance", "light"]) == .light)
        #expect(AppAppearancePreference.uiTestOverride(arguments: ["app", "-uiAppearance", "bad"]) == nil)
        #expect(AppAppearancePreference.uiTestOverride(arguments: ["app"]) == nil)
    }
}
