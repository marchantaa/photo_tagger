import SwiftUI
import AppKit
import Combine
import os

enum AppAppearancePreference: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    static let storageKey = "appearancePreference"
    static let uiTestSuiteName = "PhotoTagger.UITests.Appearance"

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var symbol: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    func resolvedColorScheme(systemColorScheme: ColorScheme) -> ColorScheme {
        colorScheme ?? systemColorScheme
    }

    static func systemColorScheme(for appearance: NSAppearance, fallback: ColorScheme) -> ColorScheme {
        let name = appearance.bestMatch(from: [.aqua, .darkAqua])
        if name == .darkAqua { return .dark }
        if name == .aqua { return .light }
        return fallback
    }

    static func uiTestOverride(arguments: [String]) -> AppAppearancePreference? {
        guard let index = arguments.firstIndex(of: "-uiAppearance"),
              arguments.indices.contains(index + 1) else {
            return nil
        }
        return AppAppearancePreference(rawValue: arguments[index + 1].lowercased())
    }
}

@MainActor
final class AppAppearanceStore: ObservableObject {
    @Published private(set) var preference: AppAppearancePreference
    @Published private(set) var systemColorScheme: ColorScheme

    private let defaults: UserDefaults
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "PhotoTagger", category: "Appearance")

    init(
        defaults: UserDefaults = .standard,
        initialPreference: AppAppearancePreference? = nil,
        initialSystemAppearance: NSAppearance? = nil
    ) {
        self.defaults = defaults
        systemColorScheme = initialSystemAppearance.map {
            AppAppearancePreference.systemColorScheme(for: $0, fallback: .light)
        } ?? .light
        if let initialPreference {
            preference = initialPreference
        } else if let saved = defaults.string(forKey: AppAppearancePreference.storageKey)
                    .flatMap(AppAppearancePreference.init(rawValue:)) {
            preference = saved
        } else {
            preference = .system
        }
        log("store initialized: preference=\(preference.rawValue), system=\(systemColorScheme.logName)")
    }

    func select(_ preference: AppAppearancePreference) {
        guard self.preference != preference else { return }
        self.preference = preference
        defaults.set(preference.rawValue, forKey: AppAppearancePreference.storageKey)
        log("preference selected: \(preference.rawValue)")
    }

    func systemAppearanceDidChange(to appearance: NSAppearance, source: String) {
        let nextScheme = AppAppearancePreference.systemColorScheme(for: appearance, fallback: systemColorScheme)
        log("system appearance event from \(source): effective=\(appearance.name.rawValue), resolved=\(nextScheme.logName), preference=\(preference.rawValue)")
        guard nextScheme != systemColorScheme else { return }
        systemColorScheme = nextScheme
        log("published system color scheme: \(nextScheme.logName)")
    }

    private func log(_ message: String) {
        logger.info("[\(Date.now.formatted(.iso8601))] \(message, privacy: .public)")
    }
}

private extension ColorScheme {
    var logName: String { self == .dark ? "dark" : "light" }
}
