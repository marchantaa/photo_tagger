import SwiftUI
import AppKit

struct TagWorkspaceView: View {
    @EnvironmentObject private var model: TaggerModel
    @Environment(\.frameWorkPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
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
    @State private var keywordIntent = NewKeywordIntent()
    @State private var keywordSubmitting = false
    @State private var localPreview = LocalSelectionPreview()
    @Binding var presentation: TagWorkspacePresentation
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
                        KeywordPanelView(
                            filter: $filter,
                            newKeyword: $newKeyword,
                            category: $selectedCategory,
                            focusedElement: $focusedElement,
                            accessibilityFocusedElement: $accessibilityFocusedElement,
                            presentation: $presentation,
                            keywordIntent: $keywordIntent,
                            keywordSubmitting: $keywordSubmitting,
                            toolbarWidth: layout.centerWidth,
                            collapsedPanes: [TagWorkspacePane.categoryRail, .inspector].filter {
                                $0 == .categoryRail ? !layout.railInline : !layout.inspectorInline
                            }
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
                .disabled(presentation != .none)
                .allowsHitTesting(presentation == .none)
                .accessibilityHidden(presentation != .none)

                if presentation == .newKeyword {
                    Color.black.opacity(0.001)
                        .contentShape(Rectangle())
                        .accessibilityHidden(true)
                        .onTapGesture { presentation = TagWorkspacePresentation.outsideDismissal(from: presentation) }
                        .zIndex(1)

                    newKeywordModal
                        .padding(.leading, (layout.railInline ? preferences.railWidth + 1 : 0) + max(0, layout.centerWidth - 262))
                        .padding(.top, 48)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .zIndex(2)
                }

                if let openDrawer = presentation.drawerPane {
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
            .onChange(of: newKeyword) { old, new in
                if new.isEmpty {
                    keywordIntent.clear()
                } else if old.isEmpty && keywordIntent.ids == nil {
                    keywordIntent.capture(model.items, state: model.selectionReadState)
                }
            }
            .onChange(of: model.items) { _, items in
                keywordIntent.observe(items, state: model.selectionReadState)
                localPreview.reconcile(items: items, state: model.selectionReadState)
            }
            .onChange(of: model.selectionReadState) { _, state in
                keywordIntent.observe(model.items, state: state)
                localPreview.reconcile(items: model.items, state: state)
            }
            .onChange(of: presentation) { oldValue, newValue in
                if let pane = newValue.drawerPane {
                    previousDrawer = pane
                    focusedElement = DrawerFocusPolicy.focusWhenOpened
                    accessibilityFocusedElement = .drawerClose
                } else if newValue == .newKeyword {
                    if newKeyword.isEmpty {
                        keywordIntent.capture(model.items, state: model.selectionReadState)
                    }
                    focusedElement = .newKeywordField
                    accessibilityFocusedElement = .newKeywordField
                } else if oldValue == .newKeyword {
                    Task { @MainActor in
                        // Let the underlying controls become enabled before restoring focus.
                        await Task.yield()
                        guard presentation == .none else { return }
                        let returnFocus = NewKeywordInputPolicy.focusAfterDismissal(toolbarMode)
                        focusedElement = returnFocus
                        accessibilityFocusedElement = returnFocus
                    }
                } else if oldValue.drawerPane != nil {
                    let returnFocus = DrawerFocusPolicy.focusWhenClosed(
                        previousDrawer: previousDrawer,
                        railInline: layout.railInline,
                        inspectorInline: layout.inspectorInline
                    )
                    focusedElement = returnFocus
                    accessibilityFocusedElement = returnFocus
                }
            }
            .onChange(of: toolbarMode) { _, newMode in
                guard NewKeywordInputPolicy.shouldDismissForTierChange(
                    isPresented: presentation == .newKeyword,
                    destinationMode: newMode
                ) else { return }
                presentation = .none
            }
            .onExitCommand {
                if presentation != .none { presentation = .none }
            }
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
            guard presentation != .newKeyword else { return }
            railVisible.toggle()
            closeDrawer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .tagWorkspaceToggleInspector)) { _ in
            guard presentation != .newKeyword else { return }
            inspectorVisible.toggle()
            closeDrawer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .tagWorkspaceReset)) { _ in
            guard presentation != .newKeyword else { return }
            resetLayout()
        }
    }

    private var toolbarMode: TagToolbarMode {
        TagToolbarMode.resolve(width: layout.centerWidth)
    }

    private var newKeywordModal: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("New Keyword")
                .font(.headline)
            TextField("Keyword name", text: $newKeyword)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("New keyword")
                .focused($focusedElement, equals: .newKeywordField)
                .onSubmit(submitNewKeyword)
            keywordSelectionActions
            HStack {
                Spacer()
                Button("Add", action: submitNewKeyword)
                    .disabled(keywordSubmitting || !NewKeywordInputPolicy.canSubmit(newKeyword)
                              || !keywordIntent.matches(model.items, state: model.selectionReadState))
            }
        }
        .padding(14)
        .frame(width: 250)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.secondary.opacity(0.25)))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("tagNewKeywordModal")
    }

    @ViewBuilder private var keywordSelectionActions: some View {
        if !keywordIntent.matches(model.items, state: model.selectionReadState) {
            Text(keywordIntent.submissionRejected
                 ? "Keyword could not be applied. Confirm the current selection to try again."
                 : "Selection changed or is unavailable.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Button("Use current selection") {
                keywordIntent.capture(model.items, state: model.selectionReadState)
            }
            .disabled(NewKeywordIntent.validIDs(model.items, state: model.selectionReadState) == nil)
        }
        Button("Create without applying") {
            guard !keywordSubmitting, model.createKeywordWithoutApplying(newKeyword) else { return }
            newKeyword = ""
            presentation = .none
            keywordIntent.clear()
        }
        .disabled(keywordSubmitting || !NewKeywordInputPolicy.canSubmit(newKeyword))
    }

    private func submitNewKeyword() {
        guard !keywordSubmitting,
              NewKeywordInputPolicy.canSubmit(newKeyword),
              keywordIntent.matches(model.items, state: model.selectionReadState),
              let ids = keywordIntent.ids else { return }
        let keyword = newKeyword
        keywordSubmitting = true
        Task { @MainActor in
            let applied = await model.addNewKeyword(keyword, expectedIDs: ids)
            keywordSubmitting = false
            guard newKeyword == keyword else { return }
            if !applied { keywordIntent.rejectSubmission() }
            if applied {
                newKeyword = ""
                if presentation == .newKeyword { presentation = .none }
                keywordIntent.clear()
            }
        }
    }

    private func categoryDotColor(for title: String) -> Color {
        switch title {
        case "All Keywords": palette.accent
        case "Recent": palette.warning
        case "Sports": Color(red: 0.25, green: 0.65, blue: 0.98)
        case "Holiday": Color(red: 0.95, green: 0.45, blue: 0.45)
        case "Music": Color(red: 0.68, green: 0.50, blue: 0.98)
        case "Pro Pics": palette.success
        case "Funny": Color(red: 0.96, green: 0.72, blue: 0.25)
        default: palette.success.opacity(0.85)
        }
    }

    private var categoryRail: some View {
        let allSelected = selectedCategory == nil
        return VStack(alignment: .leading, spacing: 8) {
            Text("KEYWORD CATEGORIES")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
                .padding(.horizontal, 4)
            Button {
                selectedCategory = nil
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(allSelected ? palette.accent : palette.textTertiary)
                        .frame(width: 6, height: 6)
                    Text("All Keywords")
                        .font(.callout.weight(allSelected ? .semibold : .medium))
                        .foregroundStyle(allSelected ? palette.accentText : palette.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    FrameWorkCountBadge(count: model.allKeywords.count, isEmphasized: allSelected)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(allSelected ? palette.selected : .clear, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                .overlay {
                    RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                        .strokeBorder(allSelected ? palette.accent.opacity(0.45) : .clear, lineWidth: 1)
                }
                .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            }
            .buttonStyle(.plain)
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(buildSections(model.allKeywords)) { section in
                        let isSelected = selectedCategory == section.title
                        Button {
                            selectedCategory = section.title
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(categoryDotColor(for: section.title))
                                    .frame(width: 6, height: 6)
                                Text(section.title)
                                    .font(.callout.weight(isSelected ? .semibold : .regular))
                                    .foregroundStyle(isSelected ? palette.accentText : palette.textPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                FrameWorkCountBadge(count: section.keywords.count, isEmphasized: isSelected)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(isSelected ? palette.selected : .clear, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                            .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Divider()
            createKeywordRailSection
        }
        .padding(12)
        .background(palette.sidebar)
        .accessibilityIdentifier("tagCategoryRail")
    }

    private var createKeywordRailSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("CREATE KEYWORD")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
                .padding(.horizontal, 2)
            HStack(spacing: 6) {
                TextField("New keyword", text: $newKeyword)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel("New keyword")
                    .accessibilityIdentifier("tagNewKeywordField")
                    .focused($focusedElement, equals: .newKeywordField)
                    .onSubmit(submitNewKeyword)
                    .onChange(of: focusedElement) { _, focus in
                        if focus == .newKeywordField && keywordIntent.ids == nil && newKeyword.isEmpty {
                            keywordIntent.capture(model.items, state: model.selectionReadState)
                        }
                    }
                Button("Add", action: submitNewKeyword)
                    .buttonStyle(FrameWorkButtonStyle(role: .primary))
                    .controlSize(.small)
                    .accessibilityLabel("Add keyword")
                    .accessibilityIdentifier("tagAddKeywordButton")
                    .help("Add keyword to the library and current selection")
                    .disabled(keywordSubmitting || !NewKeywordInputPolicy.canSubmit(newKeyword)
                              || !keywordIntent.matches(model.items, state: model.selectionReadState))
            }
            if !newKeyword.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    keywordSelectionActions
                }
                .controlSize(.small)
            }
        }
    }

    private var selectionInspector: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("SELECTION").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(model.selectionReadState != .valid && !model.items.isEmpty
                 ? "Last confirmed · \(model.items.count) selected"
                 : SelectionScopePresentation(state: model.selectionReadState, count: model.items.count).title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            inspectorPreview
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("ON SELECTION")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.textTertiary)
                    Spacer(minLength: 4)
                    if !model.items.isEmpty {
                        FrameWorkCountBadge(count: model.currentTags.count, isEmphasized: !model.currentTags.isEmpty)
                    }
                }
                if model.selectionReadState != .valid && model.items.isEmpty {
                    Text("Selection is not confirmed.")
                        .font(.callout).foregroundStyle(.secondary)
                } else if model.items.isEmpty {
                    Text("Select photos in Photos to view and edit their keywords.")
                        .font(.callout).foregroundStyle(.secondary)
                } else if model.currentTags.isEmpty {
                    Text("No keywords yet")
                        .font(.callout).foregroundStyle(.secondary)
                } else {
                    ScrollView {
                        FlowLayout(spacing: 6) {
                            ForEach(model.currentTags) { tag in
                                TagChip(
                                    name: tag.name,
                                    count: tag.count,
                                    total: model.items.count,
                                    canRemove: model.selectionReadState == .valid
                                ) {
                                    Task { await model.toggle(tag.name, forceRemove: true, returnToPhotos: true) }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 190)
                }
            }
            assetDetailsCard
            Spacer(minLength: 0)
        }
        .padding(12)
        // Fill the pane and pin content to the leading edge; without this the inspector content
        // is centred inside its fixed-width frame whenever its intrinsic width is smaller.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(palette.sidebar)
        .accessibilityIdentifier("tagSelectionInspector")
        .onChange(of: model.selectionThumbnails.first?.id) { _, _ in
            DispatchQueue.main.async { model.previewSubmitted() }
        }
    }

    private var assetDetailsCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Asset Details")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textPrimary)
            VStack(spacing: 4) {
                if let firstID = localPreview.id ?? model.items.first?.id {
                    let short = ThumbnailLoader.assetUUID(from: firstID)
                    assetDetailRow("Asset ID", value: short.count > 10 ? String(short.prefix(8)) + "…" : short, monospaced: true)
                }
                assetDetailRow("Library", value: URL(fileURLWithPath: model.libraryPath).lastPathComponent)
                assetDetailRow("Sync Mode", value: "Direct Tag Toggle", valueColor: palette.success)
                assetDetailRow(
                    "Selection",
                    value: model.selectionReadState == .valid ? "Confirmed" : "Refreshing",
                    valueColor: model.selectionReadState == .valid ? palette.textSecondary : palette.warning
                )
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func assetDetailRow(_ label: String, value: String, monospaced: Bool = false, valueColor: Color? = nil) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(palette.textTertiary)
            Spacer(minLength: 4)
            Text(value)
                .font(monospaced ? .caption.monospaced() : .caption.weight(.medium))
                .foregroundStyle(valueColor ?? palette.textPrimary)
                .lineLimit(1)
        }
    }

    private var inspectorPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !model.items.isEmpty {
                let thumbnails = model.selectionThumbnails.filter { thumbnail in
                    model.items.contains { $0.id == thumbnail.id }
                }
                if model.items.count == 1, let item = thumbnails.first {
                    cachedImage(item.image)
                        .frame(height: preferences.previewHeight)
                    Text(item.filename ?? "Photo 1").font(.caption).lineLimit(2)
                    Text(item.image == nil ? "Thumbnail unavailable" : "Cached thumbnail · Not full-res").font(.caption).foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        Text("Preview height")
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                        PreviewHeightSlider(value: $previewHeight, range: 110...240)
                    }
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
                        ForEach(Array(thumbnails.enumerated()), id: \.element.id) { index, item in
                            Button {
                                localPreview.select(item.id, in: model.items, state: model.selectionReadState)
                            } label: {
                                cachedImage(item.image)
                                    .frame(height: 44)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 4)
                                            .strokeBorder(localPreview.id == item.id ? Color.accentColor : .clear, lineWidth: 2)
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(item.filename ?? "Photo \(index + 1)")
                            .accessibilityValue(localPreview.id == item.id ? "Preview selected" : "Preview available")
                        }
                    }
                    if let overflow = SelectionThumbnailAccounting.overflowBadgeText(for: model.items.count - thumbnails.count) {
                        Text(overflow)
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(.quaternary, in: Capsule())
                            .accessibilityLabel("\(model.items.count - thumbnails.count) more selected photos")
                    }
                    if let id = localPreview.id, let index = thumbnails.firstIndex(where: { $0.id == id }) {
                        Text(thumbnails[index].filename ?? "Photo \(index + 1)")
                            .font(.caption).lineLimit(2)
                        Text(thumbnails[index].image == nil ? "Thumbnail unavailable" : "Cached thumbnail · Not full-res").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text("Preview is local. Tags apply to the entire Photos selection.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func cachedImage(_ image: NSImage?) -> some View {
        let loupeBackground = colorScheme == .dark
            ? Color(red: 12.0 / 255, green: 14.0 / 255, blue: 18.0 / 255)   // #0C0E12 Obsidian Loupe
            : Color(red: 25.0 / 255, green: 29.0 / 255, blue: 36.0 / 255)   // #191D24 Proofing Frame
        return GeometryReader { geometry in
            ZStack {
                loupeBackground
                if let image {
                    Image(nsImage: image).resizable().scaledToFit()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .accessibilityLabel("Cached photo thumbnail")
                } else {
                    Image(systemName: "photo").foregroundStyle(Color.white.opacity(0.45))
                        .accessibilityLabel("Thumbnail unavailable")
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay {
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }

    private func drawerContainer(for pane: TagWorkspacePane) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(pane.title)
                    .font(.headline)
                Spacer()
                Button {
                    closeDrawer()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .help("Close drawer")
                .accessibilityLabel("Close \(pane.title) drawer")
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
        if presentation.drawerPane != nil { presentation = .none }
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

/// Custom single-photo preview height slider with a crisp outlined thumb pill in Light & Dark modes.
private struct PreviewHeightSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    @Environment(\.frameWorkPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme

    private let trackHeight: CGFloat = 5
    private let thumbWidth: CGFloat = 20
    private let thumbHeight: CGFloat = 14

    var body: some View {
        GeometryReader { geometry in
            let usableWidth = max(1, geometry.size.width - thumbWidth)
            let fraction = CGFloat(min(1, max(0, (value - range.lowerBound) / (range.upperBound - range.lowerBound))))
            let thumbX = usableWidth * fraction

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(colorScheme == .dark ? Color.white.opacity(0.14) : Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.14))
                    .frame(height: trackHeight)

                Capsule()
                    .fill(palette.accent)
                    .frame(width: thumbX + thumbWidth / 2, height: trackHeight)

                Capsule()
                    .fill(Color.white)
                    .frame(width: thumbWidth, height: thumbHeight)
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                colorScheme == .dark
                                    ? Color.white.opacity(0.45)
                                    : Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.32),
                                lineWidth: 1
                            )
                    }
                    .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.35 : 0.16), radius: 2, y: 1)
                    .offset(x: thumbX)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let ratio = min(1, max(0, (gesture.location.x - thumbWidth / 2) / usableWidth))
                        value = (range.lowerBound + Double(ratio) * (range.upperBound - range.lowerBound)).rounded()
                    }
            )
        }
        .frame(height: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Single-photo preview height")
        .accessibilityValue("\(Int(value.rounded())) points")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + 10)
            case .decrement: value = max(range.lowerBound, value - 10)
            @unknown default: break
            }
        }
    }
}
