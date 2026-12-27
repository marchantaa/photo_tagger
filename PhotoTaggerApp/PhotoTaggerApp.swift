//  PhotoTaggerApp.swift  —  v4  (time limits so a slow Photos can't freeze it; Refresh button)
//  Photo Tagger — a big, always-on-top keyword grid for Apple Photos.
//
//  What it does
//  • Floating panel that never steals focus from Photos: select in Photos, click a tag, repeat.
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

// MARK: - App + floating panel ------------------------------------------------

@main
struct PhotoTaggerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    var body: some Scene {
        Settings { EmptyView() }
            .commands { SectionCommands() }
    }
}

/// Lets the first click on a button work even though the panel isn't the active window.
final class FirstMouseHostingView: NSHostingView<AnyView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var panel: NSPanel?
    private let model = TaggerModel()

    /// UserDefaults key for the "Keep on top" setting (defaults to on).
    nonisolated static let keepOnTopKey = "keepOnTop"

    /// Switches the panel between floating (always on top) and a normal window level.
    /// With @NSApplicationDelegateAdaptor, NSApp.delegate is SwiftUI's wrapper rather than this
    /// class, so `NSApp.delegate as? AppDelegate` fails; keep our own reference instead.
    private static weak var current: AppDelegate?

    static func applyKeepOnTop(_ keepOnTop: Bool) {
        guard let panel = current?.panel else { return }
        panel.level = keepOnTop ? .floating : .normal
        panel.isFloatingPanel = keepOnTop
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Self.current = self
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 1000, height: 900),
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .nonactivatingPanel],
            backing: .buffered, defer: false)
        p.title = "Photo Tagger"
        p.delegate = self
        let keepOnTop = UserDefaults.standard.object(forKey: Self.keepOnTopKey) as? Bool ?? true
        p.level = keepOnTop ? .floating : .normal
        p.isFloatingPanel = keepOnTop
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true      // only takes keyboard focus for the text fields
        p.collectionBehavior = [.fullScreenAuxiliary]
        p.minSize = NSSize(width: 600, height: 400)
        let forcedAppearance = UITestAppearance(arguments: ProcessInfo.processInfo.arguments)
        if let forced = forcedAppearance {
            p.appearance = NSAppearance(named: forced.appearanceName)
        }
        p.contentView = FirstMouseHostingView(rootView: AnyView(ContentView().environmentObject(model)))
        if !p.setFrameUsingName("PhotoTaggerPanel") { p.center() }
        p.setFrameAutosaveName("PhotoTaggerPanel")
        p.orderFrontRegardless()
        panel = p
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        panel?.orderFrontRegardless()
        return true
    }

    // Don't quit just because "the last window closed": transient windows (e.g. the gear menu's
    // glass window) can trip that check and silently quit the app when a menu item is clicked.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Closing the main panel itself still quits the app.
    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow, closing === panel else { return }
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
