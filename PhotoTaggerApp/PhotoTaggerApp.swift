//  PhotoTaggerApp.swift  —  v4  (time limits so a slow Photos can't freeze it; Refresh button)
//  Photo Tagger — a big, always-on-top keyword grid for Apple Photos.
//
//  What it does
//  • Floating window that never steals focus from Photos: select in Photos, click a tag, repeat.
//  • Every keyword is a wide button with its full name and photo count, grouped under headers.
//      Filled = all selected photos have it · Outline = some do · Gray = none
//  • Recent row at the top (last 10 tags you added).
//  • Undo (last 20 actions).
//  • Keyword list + counts read live from your Photos library (no list to maintain).
//  • Work queues: right-click any tag → "Work queue: only <tag>" builds an album of every photo
//    whose ONLY keyword is that tag (e.g. the BYU-only photos) and opens it in Photos.
//  • Thumbnails of the current selection, and S / M / L button sizes.
//  • Adding "X - Something" removes a bare "X" umbrella (except those in keepUmbrellas).
//
//  Setup is the same as before (App Sandbox OFF). Notes at the bottom.

import SwiftUI
import AppKit
import Combine
import SQLite3
import os

// MARK: - App + floating window ------------------------------------------------

@main
struct PhotoTaggerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appearanceStore: AppAppearanceStore

    @MainActor
    init() {
        let executionMode = AppExecutionMode.current
        let store: AppAppearanceStore

        if executionMode == .hostedXCTest {
            store = AppAppearanceStore(defaults: HostedDefaults.application.defaults)
        } else if executionMode == .uiTest {
            guard let defaults = UserDefaults(suiteName: AppAppearancePreference.uiTestSuiteName) else {
                preconditionFailure("The isolated appearance test defaults suite is unavailable.")
            }
            defaults.removePersistentDomain(forName: AppAppearancePreference.uiTestSuiteName)
            let override = executionMode == .uiTest
                ? AppAppearancePreference.uiTestOverride(arguments: ProcessInfo.processInfo.arguments)
                : nil
            store = AppAppearanceStore(defaults: defaults, initialPreference: override)
        } else {
            #if DEBUG
            if executionMode == .nativeQA {
                let defaults = UserDefaults(suiteName: NativeQALaunch.defaultsSuite) ?? UserDefaults()
                let override = AppAppearancePreference.uiTestOverride(arguments: ProcessInfo.processInfo.arguments)
                store = AppAppearanceStore(defaults: defaults, initialPreference: override)
            } else {
                store = AppAppearanceStore()
            }
            #else
            store = AppAppearanceStore()
            #endif
        }

        _appearanceStore = StateObject(wrappedValue: store)
        AppDelegate.configureAppearanceStore(store)
    }

    var body: some Scene {
        Settings { EmptyView() }
            .commands {
                SectionCommands()
                AppAppearanceCommands(store: appearanceStore)
                TagWorkspaceCommands()
                #if DEBUG
                NativeQACommands()
                #endif
            }
    }
}

/// Forwards effective appearance changes from AppKit to the shared appearance store.
final class AppearanceHostingView: NSHostingView<AnyView> {
    var appearanceDidChange: ((NSAppearance) -> Void)?

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        appearanceDidChange?(effectiveAppearance)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: NSWindow?
    #if DEBUG
    private var nativeQAWindow: NSWindow?
    private var nativeQAObserver: NSObjectProtocol?

    /// Creates the single QA utility window on first use, then only reopens and fronts it.
    private func showNativeQAControls() {
        guard NativeQALaunch.current.isEnabled else { return }
        let controls: NSWindow
        if let existing = nativeQAWindow {
            controls = existing
        } else {
            controls = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 380, height: 640),
                styleMask: [.titled, .closable, .resizable, .utilityWindow],
                backing: .buffered,
                defer: false
            )
            controls.title = "Isolated QA Controls"
            controls.isReleasedWhenClosed = false
            controls.level = .floating
            controls.hidesOnDeactivate = false
            controls.contentView = NSHostingView(rootView: NativeQAControlsView(model: model))
            // No frame autosave: it would write to the normal preferences domain.
            if let main = window {
                controls.setFrameTopLeftPoint(NSPoint(x: main.frame.maxX - 24, y: main.frame.maxY - 64))
            } else {
                controls.center()
            }
            nativeQAWindow = controls
        }
        controls.makeKeyAndOrderFront(nil)
    }
    #endif
    private let model = TaggerModel(executionMode: .current)
    private let lifecycleLogger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "PhotoTagger",
        category: "ApplicationLifecycle"
    )

    /// UserDefaults key for the "Keep on top" setting (defaults to on).
    nonisolated static let keepOnTopKey = "keepOnTop"

    /// Switches the window between floating (always on top) and normal window level.
    /// With @NSApplicationDelegateAdaptor, NSApp.delegate is SwiftUI's wrapper rather than this
    /// class, so `NSApp.delegate as? AppDelegate` fails; keep our own reference instead.
    private static weak var current: AppDelegate?
    private static var appearanceStore: AppAppearanceStore?

    static func configureAppearanceStore(_ store: AppAppearanceStore) {
        appearanceStore = store
    }

    static func applyKeepOnTop(_ keepOnTop: Bool) {
        guard let window = current?.window else { return }
        window.level = keepOnTop ? .floating : .normal
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.current = self
        let p = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1000, height: 900),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        p.title = "Photo Tagger"
        p.titleVisibility = .hidden
        p.titlebarAppearsTransparent = true
        p.delegate = self
        let keepOnTop = AppIsolationMode.preferences.object(forKey: Self.keepOnTopKey) as? Bool ?? true
        p.level = keepOnTop ? .floating : .normal
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.fullScreenAuxiliary]
        p.minSize = NSSize(width: 600, height: 400)
        let forcedContrast = UITestAppearance(arguments: ProcessInfo.processInfo.arguments)
        if forcedContrast?.increasesContrast == true, let forcedContrast {
            p.appearance = NSAppearance(named: forcedContrast.appearanceName)
        }
        let sharedAppearance = Self.appearanceStore ?? AppAppearanceStore()
        let hostingView = AppearanceHostingView(
            rootView: AnyView(
                ContentView()
                    .environmentObject(model)
                    .environmentObject(sharedAppearance)
            )
        )
        hostingView.appearanceDidChange = { [weak sharedAppearance] effectiveAppearance in
            sharedAppearance?.systemAppearanceDidChange(
                to: effectiveAppearance,
                source: "AppearanceHostingView.viewDidChangeEffectiveAppearance"
            )
        }
        p.contentView = hostingView
        sharedAppearance.systemAppearanceDidChange(
            to: hostingView.effectiveAppearance,
            source: "AppDelegate.applicationDidFinishLaunching"
        )
        #if DEBUG
        let frameName = NativeQALaunch.current.isEnabled ? "PhotoTaggerPanel.NativeQA" : "PhotoTaggerPanel"
        #else
        let frameName = "PhotoTaggerPanel"
        #endif
        if AppExecutionMode.current == .hostedXCTest {
            p.center()
        } else {
            if !p.setFrameUsingName(frameName) { p.center() }
            p.setFrameAutosaveName(frameName)
        }
        #if DEBUG
        if AppExecutionMode.current == .nativeQA {
            p.title = "Photo Tagger · ISOLATED NATIVE QA"
        }
        #endif
        window = p
        p.makeKeyAndOrderFront(nil)
        #if DEBUG
        if AppExecutionMode.current == .nativeQA {
            NativeQALayoutProbe.shared.mainWindow = p
            nativeQAObserver = NotificationCenter.default.addObserver(
                forName: .nativeQAShowControls, object: nil, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.showNativeQAControls() }
            }
            showNativeQAControls()
        }
        #endif
        logLifecycle("did finish launching")
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        logLifecycle("application did become active")
    }

    func applicationDidResignActive(_ notification: Notification) {
        logLifecycle("application did resign active")
    }

    func windowDidBecomeKey(_ notification: Notification) {
        logLifecycle("window became key")
    }

    func windowDidResignKey(_ notification: Notification) {
        logLifecycle("window resigned key")
    }

    func windowDidBecomeMain(_ notification: Notification) {
        logLifecycle("window became main")
    }

    func windowDidResignMain(_ notification: Notification) {
        logLifecycle("window resigned main")
    }

    private func logLifecycle(_ event: String) {
        let currentWindow = self.window
        let menuTitles = NSApp.mainMenu?.items.map(\.title).joined(separator: ",") ?? "<nil>"
        let active = NSApp.isActive
        let policy = String(describing: NSApp.activationPolicy())
        let isKey = currentWindow?.isKeyWindow ?? false
        let isMain = currentWindow?.isMainWindow ?? false
        let menuAvailable = NSApp.mainMenu != nil
        let timestamp = Date.now.formatted(.iso8601)
        let details = "\(timestamp) \(event); active=\(active); policy=\(policy); "
            + "key=\(isKey); main=\(isMain); menuAvailable=\(menuAvailable); menuTitles=\(menuTitles)"
        lifecycleLogger.info("\(details, privacy: .public)")
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        window?.makeKeyAndOrderFront(nil)
        return true
    }

    // Don't quit just because "the last window closed": transient windows (e.g. the gear menu's
    // glass window) can trip that check and silently quit the app when a menu item is clicked.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Closing the main window itself still quits the app.
    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow, closing === window else { return }
        NSApp.terminate(nil)
    }
}

/*
 NOTES
 • Replace everything in PhotoTaggerApp.swift with this file (Command-A, Delete, paste), then Command-R.
 • App Sandbox must stay OFF (it was set to No earlier).
 • First run may ask for permission to access files on "X9 Pro" (a removable volume). Click Allow;
   that's how it reads keyword counts and thumbnails. It only READS the library database.
 • Work queue albums are normal albums named "To Tag – <keyword> only". They don't shrink on their own;
   right-click the tag again to rebuild the album with what's left.
 • If your library isn't on the X9, use the gear menu › Choose Library… and pick the .photoslibrary.
*/


/// Appearance overrides for UI tests, read only under `-uiTesting YES`.
nonisolated struct UITestAppearance: Equatable, Sendable {
    static let contrastFlag = "-uiContrast"

    var isDark: Bool
    var increasesContrast: Bool

    init?(arguments: [String]) {
        guard UITestLaunch(arguments: arguments).isEnabled else { return nil }
        func value(after flag: String) -> String? {
            guard let idx = arguments.firstIndex(of: flag), arguments.indices.contains(idx + 1) else {
                return nil
            }
            return arguments[idx + 1]
        }
        let appearanceValue = value(after: "-uiAppearance")?.lowercased()
        let contrastValue = value(after: Self.contrastFlag)?.lowercased()
        let isDark = appearanceValue == "dark"
        let increasesContrast = contrastValue == "increased"
        guard isDark || increasesContrast else { return nil }
        self.isDark = isDark
        self.increasesContrast = increasesContrast
    }

    var appearanceName: NSAppearance.Name {
        switch (isDark, increasesContrast) {
        case (false, true): return .accessibilityHighContrastAqua
        case (true, true):  return .accessibilityHighContrastDarkAqua
        case (true, false): return .darkAqua
        case (false, false): return .aqua
        }
    }
}
