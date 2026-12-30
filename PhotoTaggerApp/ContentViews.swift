import SwiftUI
import AppKit

// MARK: - Root view -----------------------------------------------------------
// Hosts the section navigation. Everything that must survive a mode switch lives here:
// the Photos poll loop, the Tag panel's typed text and the Filters draft.

@MainActor
private final class HostedViewStorage {
    let library: SavedFilterLibrary
    private let folder: URL?
    init() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("PhotoTagger-HostedView-\(UUID().uuidString)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
            folder = url
            library = SavedFilterLibrary(store: SavedFilterStore(fileURL: url.appendingPathComponent(SavedFilterStore.fileName)))
        } catch {
            folder = nil
            library = SavedFilterLibrary(store: nil)
        }
    }
    deinit { if let folder { try? FileManager.default.removeItem(at: folder) } }
}

struct ContentView: View {
    @EnvironmentObject var model: TaggerModel
    @EnvironmentObject private var appearanceStore: AppAppearanceStore
    @State private var section: AppSection = .tag
    @State private var compact = false
    @State private var tagFilter = ""
    @State private var newKeyword = ""
    @State private var tagPresentation: TagWorkspacePresentation = .none
    @State private var filterDraft = FilterDraft()
    @State private var filterPreview: FilterPreviewResult?
    @State private var reviewStore = ReviewBatchStore()
    @State private var personalization: PersonalizationStore = {
        #if DEBUG
        if AppExecutionMode.current == .nativeQA &&
            ProcessInfo.processInfo.arguments.contains("-settingsEvidenceFixture") {
            let store = PersonalizationStore(fileURL: nil)
            store.recordDecision(rawLabel: "football", keyword: "Sports - Football", accepted: true)
            store.recordDecision(rawLabel: "football", keyword: "Sports - Football", accepted: true)
            store.recordDecision(rawLabel: "portrait", keyword: "People - Portrait", accepted: false)
            store.setAlias(rawLabel: "stadium banner", keyword: "Sports - Football")
            return store
        }
        #endif
        return AppIsolationMode.isEnabled ? PersonalizationStore(fileURL: nil) : PersonalizationStore.makeDefault()
    }()
    @State private var hostedStorage = AppExecutionMode.current == .hostedXCTest ? HostedViewStorage() : nil
    @State private var savedFilters: SavedFilterLibrary

    init() {
        let hosted = AppExecutionMode.current == .hostedXCTest ? HostedViewStorage() : nil
        _hostedStorage = State(initialValue: hosted)
        _savedFilters = State(initialValue: hosted?.library ?? (AppIsolationMode.isEnabled
            ? UITestLaunch.current.makeSavedFilterLibrary()
            : SavedFilterLibrary.makeDefault()))
    }

    var body: some View {
        FrameWorkTheme(appearance: appearanceStore.preference) {
            VStack(spacing: 0) {
                HStack(spacing: FrameWorkSpacing.medium) {
                    AppBrandMark(compact: compact)
                    Spacer(minLength: FrameWorkSpacing.small)
                    AppNavBar(
                        selection: $section,
                        compact: compact,
                        reviewReadyCount: reviewStore.readyToApplyCount
                    )
                    .accessibilityHidden(tagPresentation == .newKeyword)
                    .overlay {
                        if tagPresentation == .newKeyword {
                            Color.black.opacity(0.001)
                                .contentShape(Rectangle())
                                .accessibilityHidden(true)
                                .onTapGesture { tagPresentation = .none }
                        }
                    }
                    Spacer(minLength: FrameWorkSpacing.small)
                    HStack(spacing: FrameWorkSpacing.small) {
                        LibraryStatusSummary(model: model)
                        AppAppearanceSelector(store: appearanceStore)
                    }
                }
                .padding(.leading, 78)
                .padding(.trailing, FrameWorkSpacing.large)
                .padding(.vertical, 8)
                .frame(minHeight: 50)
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
                    TagWorkspaceView(filter: $tagFilter, newKeyword: $newKeyword, presentation: $tagPresentation)
                }
            }
            .frame(minWidth: 600, minHeight: 400)
            .onGeometryChange(for: Bool.self) { $0.size.width < 860 } action: { compact = $0 }
            .onChange(of: section) { old, new in
                tagPresentation = tagPresentation.afterNavigation(from: old, to: new)
            }
            .onAppear {
                if AppExecutionMode.current == .uiTest { Self.surfacePanelForUITests() }
                seedReviewApplyUndoUITestFixtureIfNeeded()
            }
            .task { await model.pollLoop() }
            .task {
                for await note in NotificationCenter.default.notifications(named: .showSection) {
                    if let target = note.object as? AppSection, target.isAvailable {
                        if tagPresentation == .newKeyword {
                            tagPresentation = .none
                        } else {
                            section = target
                        }
                    }
                }
            }
        }
        .defaultAppStorage(AppIsolationMode.preferences)
    }

    /// Under `-uiTesting` only: the production panel is a non-activating floating NSPanel that is
    /// ordered front without activating the app, which XCTest may not report as a window. Make the
    /// app a regular, active app and put the panel at a normal level as the key window so XCTest
    /// can find and drive it. Production launches never call this.
    private func seedReviewApplyUndoUITestFixtureIfNeeded() {
        guard UITestLaunch.current.scenario == .reviewApplyUndo, reviewStore.items.isEmpty,
              let item = model.items.first else { return }
        let keyword = "Temporary Review Probe 20261230"
        let provenance = SignalProvenance(providerID: "ui-test", providerName: "Synthetic Review Fixture",
                                          rawLabel: keyword, confidence: 0.82)
        let proposal = PhotoAnalysisProposal(
            assetID: item.id, providerID: "ui-test", analyzedAt: Date(timeIntervalSince1970: 1_766_995_200),
            keywordProposals: [KeywordProposal(keyword: keyword, confidence: 0.82, level: .high, provenance: [provenance])],
            unmappedDetections: [], titleProposal: nil, captionProposal: nil
        )
        reviewStore.loadProposals([proposal], currentItems: model.items)
    }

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
