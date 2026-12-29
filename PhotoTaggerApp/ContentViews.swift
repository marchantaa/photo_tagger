import SwiftUI
import AppKit

// MARK: - Root view -----------------------------------------------------------
// Hosts the section navigation. Everything that must survive a mode switch lives here:
// the Photos poll loop, the Tag panel's typed text and the Filters draft.

struct ContentView: View {
    @EnvironmentObject var model: TaggerModel
    @EnvironmentObject private var appearanceStore: AppAppearanceStore
    @State private var section: AppSection = .tag
    @State private var compact = false
    @State private var tagFilter = ""
    @State private var newKeyword = ""
    @State private var filterDraft = FilterDraft()
    @State private var filterPreview: FilterPreviewResult?
    @State private var reviewStore = ReviewBatchStore()
    @State private var personalization = AppIsolationMode.isEnabled
        ? PersonalizationStore(fileURL: nil)
        : PersonalizationStore.makeDefault()
    // An isolated launch uses a synthetic in-memory library and never opens the user's file.
    @State private var savedFilters = AppIsolationMode.isEnabled
        ? UITestLaunch.current.makeSavedFilterLibrary()
        : SavedFilterLibrary.makeDefault()

    var body: some View {
        FrameWorkTheme(appearance: appearanceStore.preference) {
            VStack(spacing: 0) {
                HStack(spacing: FrameWorkSpacing.medium) {
                    AppNavBar(
                        selection: $section,
                        compact: compact,
                        reviewReadyCount: reviewStore.readyToApplyCount
                    )
                    Spacer(minLength: FrameWorkSpacing.small)
                    LibraryStatusSummary(model: model)
                    AppAppearanceSelector(store: appearanceStore)
                }
                .padding(.horizontal, FrameWorkSpacing.medium)
                .padding(.vertical, FrameWorkSpacing.small)
                .background { FrameWorkToolbarBackground() }
                Divider()

                switch section {
                case .filters:
                    FiltersModeView(
                        draft: $filterDraft,
                        preview: $filterPreview,
                        savedFilters: savedFilters,
                        onSwitchToTag: { section = .tag }
                    )
                case .intelligence:
                    IntelligenceModeView(personalization: personalization) { proposals in
                        reviewStore.loadProposals(proposals, currentItems: model.items)
                        section = .review
                    }
                case .review:
                    ReviewCenterView(store: reviewStore, personalization: personalization) {
                        section = .intelligence
                    }
                case .dashboard:
                    DashboardView(
                        store: reviewStore,
                        onOpenIntelligence: { section = .intelligence },
                        onOpenReview: { section = .review }
                    )
                case .settings:
                    SettingsView(personalization: personalization)
                default:
                    // Tag is also the fallback for sections that aren't available yet.
                    TagWorkspaceView(filter: $tagFilter, newKeyword: $newKeyword)
                }
            }
            .frame(minWidth: 600, minHeight: 400)
            .onGeometryChange(for: Bool.self) { $0.size.width < 860 } action: { compact = $0 }
            .onAppear {
                if UITestLaunch.current.isEnabled { Self.surfacePanelForUITests() }
            }
            .task { await model.pollLoop() }
            .task {
                for await note in NotificationCenter.default.notifications(named: .showSection) {
                    if let target = note.object as? AppSection, target.isAvailable { section = target }
                }
            }
        }
        .defaultAppStorage(AppIsolationMode.preferences)
    }

    /// Under `-uiTesting` only: the production panel is a non-activating floating NSPanel that is
    /// ordered front without activating the app, which XCTest may not report as a window. Make the
    /// app a regular, active app and put the panel at a normal level as the key window so XCTest
    /// can find and drive it. Production launches never call this.
    private static func surfacePanelForUITests() {
        DispatchQueue.main.async {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
            guard let panel = NSApp.windows.first(where: { $0.title == "Photo Tagger" }) else { return }
            if let p = panel as? NSPanel {
                p.isFloatingPanel = false
                p.becomesKeyOnlyIfNeeded = false
                p.styleMask.remove(.nonactivatingPanel)
            }
            panel.level = .normal
            panel.makeKeyAndOrderFront(nil)
        }
    }
}
