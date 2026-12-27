import SwiftUI

/// What the user is about to turn into an album: the previewed filter and its match count.
struct AlbumRequest: Identifiable {
    let id = UUID()
    var suggestedName: String
    var matchCount: Int
    var expression: FilterExpression
}

/// Confirmation for "Create Album in Photos…". Nothing is written to Photos until Create is
/// chosen. Shows the album name (editable), the match count, and a replace warning; whether
/// an album with that name already exists is checked read-only as the name is typed.
struct AlbumConfirmationSheet: View {
    @EnvironmentObject private var model: TaggerModel
    let request: AlbumRequest
    let onCreate: (String) -> Void
    let onCancel: () -> Void

    @State private var name: String
    /// nil = not checked yet or Photos couldn't be asked.
    @State private var exists: Bool?
    @State private var checking = false
    @FocusState private var nameFocused: Bool

    init(request: AlbumRequest, onCreate: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        self.request = request
        self.onCreate = onCreate
        self.onCancel = onCancel
        _name = State(initialValue: request.suggestedName)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Create Album in Photos").font(.title3.bold())
                .accessibilityAddTraits(.isHeader)

            LabeledContent("Album name") {
                TextField("Album name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .focused($nameFocused)
                    .frame(minWidth: 260)
                    .accessibilityLabel("Album name")
                    .accessibilityHint("The name of the Photos album to create")
                    .accessibilityIdentifier("albumNameField")
            }

            Text("\(request.matchCount.formatted()) photo(s) match this filter.")
                .font(.callout)
                .accessibilityIdentifier("albumMatchCount")

            Text(request.expression.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .accessibilityLabel("Filter: \(request.expression.summary)")
                .accessibilityIdentifier("albumFilterSummary")

            replaceWarning
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("albumReplaceWarning")

            Text("Matches are re-checked when you select Create. If the library has changed since the preview, the difference is reported.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { onCancel() }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityHint("Closes without changing Photos")
                    .accessibilityIdentifier("albumCancelButton")
                Button(exists == true ? "Replace Album" : "Create") { onCreate(trimmedName) }
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmedName.isEmpty || model.isCreatingAlbum)
                    .accessibilityHint(exists == true
                                       ? "Deletes the existing album with this name and rebuilds it in Photos"
                                       : "Creates the album in Photos")
                    .accessibilityIdentifier("albumCreateButton")
            }
        }
        .padding(20)
        .frame(width: 420)
        .onAppear { nameFocused = true }
        .task(id: trimmedName) {
            exists = nil
            checking = false
            guard !trimmedName.isEmpty else { return }
            // Light debounce so typing doesn't send an AppleScript per keystroke.
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            checking = true
            let result = await model.albumExists(trimmedName)
            guard !Task.isCancelled else { return }
            exists = result
            checking = false
        }
    }

    @ViewBuilder
    private var replaceWarning: some View {
        switch exists {
        case .some(true):
            Label {
                Text("An album named “\(trimmedName)” already exists. It will be deleted and rebuilt with these photos. The photos themselves stay in your library.")
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
        case .some(false):
            Label("A new album will be created.", systemImage: "checkmark.circle")
                .foregroundStyle(.secondary)
                .font(.callout)
        case .none:
            Label {
                Text(checking
                     ? "Checking Photos for an album with this name…"
                     : "If an album with this name already exists, it will be deleted and rebuilt. The photos themselves stay in your library.")
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange)
            }
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
