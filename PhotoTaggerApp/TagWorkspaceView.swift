import SwiftUI
import AppKit

struct TagWorkspaceView: View {
    @EnvironmentObject private var model: TaggerModel
    @Binding var filter: String
    @Binding var newKeyword: String

    @AppStorage(TagWorkspacePreferences.railWidthKey) private var railWidth = 210.0
    @AppStorage(TagWorkspacePreferences.railVisibleKey) private var railVisible = true
    @AppStorage(TagWorkspacePreferences.inspectorWidthKey) private var inspectorWidth = 288.0
    @AppStorage(TagWorkspacePreferences.inspectorVisibleKey) private var inspectorVisible = true
    @AppStorage(TagWorkspacePreferences.densityKey) private var densityRaw = KeywordDensity.medium.rawValue
    @AppStorage(TagWorkspacePreferences.previewHeightKey) private var previewHeight = 168.0

    @State private var availableWidth: CGFloat = 0
    @State private var selectedCategory: String?
    @State private var openDrawer: TagWorkspacePane?
    @State private var dragStartWidth: CGFloat?
    @State private var previousDrawer: TagWorkspacePane = .categoryRail
    @FocusState private var focusedElement: TagWorkspaceFocus?
    @AccessibilityFocusState private var accessibilityFocusedElement: TagWorkspaceFocus?

    private func dividerFocus(_ pane: TagWorkspacePane) -> TagWorkspaceFocus {
        pane == .categoryRail ? .dividerRail : .dividerInspector
    }

    private var preferences: TagWorkspacePreferences {
        TagWorkspacePreferences(
            railWidth: min(300, max(168, railWidth)),
            railVisible: railVisible,
            inspectorWidth: min(380, max(240, inspectorWidth)),
            inspectorVisible: inspectorVisible,
            density: KeywordDensity(rawValue: densityRaw) ?? .medium,
            previewHeight: min(240, max(110, previewHeight))
        )
    }

    private var layout: TagWorkspaceEffectiveLayout {
        .resolve(availableWidth: availableWidth, preferences: preferences)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                HStack(spacing: 0) {
                    if layout.railInline {
                        categoryRail
                            .frame(width: preferences.railWidth)
                            #if DEBUG
                            .nativeQAMeasure(.rail)
                            #endif
                        divider(pane: .categoryRail)
                    }

                    VStack(spacing: 0) {
                        if !layout.railInline || !layout.inspectorInline {
                            drawerAccessBar
                                .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
                                .padding(.horizontal, 8)
                                .background(Color(nsColor: .controlBackgroundColor).opacity(0.55))
                        }
                        KeywordPanelView(
                            filter: $filter,
                            newKeyword: $newKeyword,
                            category: $selectedCategory,
                            focusedElement: $focusedElement
                        )
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .frame(minWidth: TagWorkspaceEffectiveLayout.centerMinimum, maxWidth: .infinity, maxHeight: .infinity)
                    #if DEBUG
                    .nativeQAMeasure(.center)
                    #endif

                    if layout.inspectorInline {
                        divider(pane: .inspector)
                        selectionInspector
                            .frame(width: preferences.inspectorWidth)
                            #if DEBUG
                            .nativeQAMeasure(.inspector)
                            #endif
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .disabled(openDrawer != nil)
                .allowsHitTesting(openDrawer == nil)
                .accessibilityHidden(openDrawer != nil)

                if let openDrawer {
                    Color.black.opacity(0.001)
                        .contentShape(Rectangle())
                        .accessibilityHidden(true)
                        .onTapGesture {
                            if DrawerInteractionPolicy.backgroundTap(drawerIsOpen: true) == .dismissDrawer {
                                closeDrawer()
                            }
                        }
                        .zIndex(1)

                    drawerContainer(for: openDrawer)
                        .frame(width: min(drawerWidth(for: openDrawer), max(280, availableWidth - 44)))
                        .frame(maxHeight: .infinity)
                        .background(.regularMaterial)
                        .overlay(alignment: openDrawer == .inspector ? .leading : .trailing) { Divider() }
                        .shadow(color: .black.opacity(0.16), radius: 12, x: openDrawer == .inspector ? -4 : 4)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: openDrawer == .inspector ? .trailing : .leading)
                        .transition(.move(edge: openDrawer == .inspector ? .trailing : .leading).combined(with: .opacity))
                        .zIndex(2)
                }
            }
            .onChange(of: proxy.size.width, initial: true) { _, newWidth in
                availableWidth = newWidth
                if newWidth > 700 { closeDrawer() }
            }
            .coordinateSpace(name: "tagWorkspace")
            .onChange(of: openDrawer) {
                if let newValue = openDrawer {
                    previousDrawer = newValue
                    focusedElement = DrawerFocusPolicy.focusWhenOpened
                    accessibilityFocusedElement = .drawerClose
                } else {
                    let returnFocus = DrawerFocusPolicy.focusWhenClosed(
                        previousDrawer: previousDrawer,
                        railInline: layout.railInline,
                        inspectorInline: layout.inspectorInline
                    )
                    focusedElement = returnFocus
                    accessibilityFocusedElement = returnFocus
                }
            }
            .onExitCommand { closeDrawer() }
        }
        #if DEBUG
        // Read-only measurement hand-off for the isolated QA utility window; never feeds layout.
        .onChange(of: layout, initial: true) { _, newLayout in
            guard NativeQALaunch.current.isEnabled else { return }
            NativeQALayoutProbe.shared.reportWorkspace(width: availableWidth, layout: newLayout)
        }
        .onDisappear {
            if NativeQALaunch.current.isEnabled { NativeQALayoutProbe.shared.workspaceDisappeared() }
        }
        #endif
        .onReceive(NotificationCenter.default.publisher(for: .tagWorkspaceToggleRail)) { _ in
            railVisible.toggle()
            closeDrawer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .tagWorkspaceToggleInspector)) { _ in
            inspectorVisible.toggle()
            closeDrawer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .tagWorkspaceReset)) { _ in resetLayout() }
    }

    private var categoryRail: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CATEGORIES").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Button("All Keywords") { selectedCategory = nil }
                .buttonStyle(.plain)
                .fontWeight(selectedCategory == nil ? .semibold : .regular)
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(buildSections(model.allKeywords)) { section in
                        Button {
                            selectedCategory = section.title
                        } label: {
                            HStack {
                                Text(section.title).lineLimit(1)
                                Spacer(minLength: 4)
                                Text("\(section.keywords.count)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .fontWeight(selectedCategory == section.title ? .semibold : .regular)
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor))
        .accessibilityIdentifier("tagCategoryRail")
    }

    private var selectionInspector: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SELECTION").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(model.items.isEmpty ? "No photos selected" : "\(model.items.count) selected")
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if model.items.isEmpty {
                Text("Select photos in Photos to view and edit their keywords.")
                    .font(.callout).foregroundStyle(.secondary)
            } else if model.currentTags.isEmpty {
                Text("No keywords yet").foregroundStyle(.secondary)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(model.currentTags) { tag in
                            HStack(spacing: 6) {
                                Text(tag.name).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                                Text("\(tag.count)/\(model.items.count)")
                                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                                Button {
                                    Task { await model.toggle(tag.name, forceRemove: true) }
                                } label: {
                                    Image(systemName: "minus.circle")
                                }
                                .buttonStyle(.borderless)
                                .help("Remove \(tag.name) from selected photos")
                                .accessibilityLabel("Remove \(tag.name) from selected photos")
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        // Fill the pane and pin content to the leading edge; without this the inspector content
        // is centred inside its fixed-width frame whenever its intrinsic width is smaller.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(nsColor: .controlBackgroundColor))
        .accessibilityIdentifier("tagSelectionInspector")
    }

    private var drawerAccessBar: some View {
        HStack(spacing: 6) {
            if !layout.railInline {
                drawerButton(.categoryRail, title: "Categories", symbol: "sidebar.left")
                    .focused($focusedElement, equals: .categoryAccess)
                    .accessibilityFocused($accessibilityFocusedElement, equals: .categoryAccess)
            }
            if !layout.inspectorInline {
                drawerButton(.inspector, title: "Selection", symbol: "sidebar.right")
                    .focused($focusedElement, equals: .inspectorAccess)
                    .accessibilityFocused($accessibilityFocusedElement, equals: .inspectorAccess)
            }
            Spacer(minLength: 0)
        }
        .buttonStyle(.bordered)
    }

    private func drawerButton(_ pane: TagWorkspacePane, title: String, symbol: String) -> some View {
        Button {
            openDrawer = TagWorkspaceEffectiveLayout.toggledDrawer(current: openDrawer, requested: pane)
        } label: {
            Label(title, systemImage: symbol)
        }
        .help("Show \(title) pane")
        .accessibilityIdentifier("tagDrawer.\(pane.rawValue)")
    }

    private func drawerContainer(for pane: TagWorkspacePane) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(pane == .categoryRail ? "Categories" : "Selection")
                    .font(.headline)
                Spacer()
                Button {
                    closeDrawer()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .help("Close drawer")
                .accessibilityLabel("Close \(pane == .categoryRail ? "Categories" : "Selection") drawer")
                .focused($focusedElement, equals: .drawerClose)
                .accessibilityFocused($accessibilityFocusedElement, equals: .drawerClose)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            Divider()
            ScrollView {
                drawerContent(for: pane)
            }
        }
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("tagWorkspaceDrawer.\(pane.rawValue)")
    }

    @ViewBuilder
    private func drawerContent(for pane: TagWorkspacePane) -> some View {
        switch pane {
        case .categoryRail:
            categoryRail
        case .inspector:
            selectionInspector
        }
    }

    private func drawerWidth(for pane: TagWorkspacePane) -> CGFloat {
        switch pane {
        case .categoryRail: preferences.railWidth
        case .inspector: preferences.inspectorWidth
        }
    }

    private func closeDrawer() {
        if openDrawer != nil { openDrawer = nil }
    }

    private func divider(pane: TagWorkspacePane) -> some View {
        Rectangle()
            .fill(Color(nsColor: .separatorColor))
            .frame(width: 1)
            .overlay {
                Rectangle()
                    .fill(.clear)
                    .frame(width: 7)
                    .contentShape(Rectangle())
                    .gesture(resizeGesture(for: pane))
                    .onHover { hovering in
                        if hovering { NSCursor.columnResize.set() }
                        else { NSCursor.arrow.set() }
                    }
            }
            .accessibilityElement()
            .accessibilityLabel(pane == .categoryRail ? "Category Rail width" : "Selection Inspector width")
            .accessibilityValue("\(Int(pane == .categoryRail ? railWidth : inspectorWidth)) points")
            .accessibilityHint("Adjusts the pane width while keeping at least 360 points for the keyword workspace.")
            .focusable()
            .focused($focusedElement, equals: dividerFocus(pane))
            .onKeyPress(.leftArrow) {
                adjustPane(pane, by: -10)
                return .handled
            }
            .onKeyPress(.rightArrow) {
                adjustPane(pane, by: 10)
                return .handled
            }
            .accessibilityAdjustableAction { direction in
                adjustPane(pane, by: direction == .increment ? 10 : -10)
            }
    }

    private func adjustPane(_ pane: TagWorkspacePane, by displacement: CGFloat) {
        let start = pane == .categoryRail ? CGFloat(railWidth) : CGFloat(inspectorWidth)
        let updated = resizedWidth(pane: pane, startWidth: start, displacement: displacement)
        if pane == .categoryRail { railWidth = Double(updated) }
        else { inspectorWidth = Double(updated) }
    }

    private func resizeGesture(for pane: TagWorkspacePane) -> some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named("tagWorkspace"))
            .onChanged { value in
                if dragStartWidth == nil {
                    dragStartWidth = pane == .categoryRail ? CGFloat(railWidth) : CGFloat(inspectorWidth)
                }
                let updated = resizedWidth(pane: pane, startWidth: dragStartWidth ?? 0, displacement: value.translation.width)
                if pane == .categoryRail { railWidth = Double(updated) }
                else { inspectorWidth = Double(updated) }
            }
            .onEnded { _ in
                dragStartWidth = nil
                // A pointer drag focuses the divider and leaves its focus ring drawn after the
                // pointer is released. Release that focus; keyboard focus is never touched here.
                if focusedElement == dividerFocus(pane) { focusedElement = nil }
            }
    }

    private func resizedWidth(pane: TagWorkspacePane, startWidth: CGFloat, displacement: CGFloat) -> CGFloat {
        let otherWidth: CGFloat? = pane == .categoryRail
            ? (layout.inspectorInline ? CGFloat(inspectorWidth) : nil)
            : (layout.railInline ? CGFloat(railWidth) : nil)
        return TagWorkspaceEffectiveLayout.resizedWidth(
            pane: pane,
            startWidth: startWidth,
            signedDisplacement: displacement,
            availableWidth: availableWidth,
            otherInlineWidth: otherWidth
        )
    }

    private func resetLayout() {
        railWidth = 210
        railVisible = true
        inspectorWidth = 288
        inspectorVisible = true
        densityRaw = KeywordDensity.medium.rawValue
        previewHeight = 168
        closeDrawer()
    }
}
