import SwiftUI

/// What the user is about to turn into an album: the previewed filter and its match count.
struct AlbumRequest: Identifiable {
    enum Action { case album, queue }
    let id = UUID()
    var action: Action = .album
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
    @State private var checkedName: String?
    @State private var suggestedAlternative = false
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
            Text(request.action == .queue ? "Open in Tag Queue" : "Create Album in Photos").font(.title3.bold())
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

            nameStatus
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("albumNameStatus")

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
                Button(request.action == .queue ? "Create and Open" : "Create") { onCreate(trimmedName) }
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmedName.isEmpty || checkedName != trimmedName || exists != false || model.isCreatingAlbum)
                    .accessibilityHint("Creates a new album in Photos without replacing existing albums")
                    .accessibilityIdentifier("albumCreateButton")
            }
        }
        .padding(20)
        .frame(width: 420)
        .onAppear { nameFocused = true }
        .task(id: trimmedName) {
            exists = nil
            checkedName = nil
            checking = false
            guard !trimmedName.isEmpty else { return }
            // Light debounce so typing doesn't send an AppleScript per keystroke.
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            checking = true
            let result = await model.albumExists(trimmedName)
            guard !Task.isCancelled else { return }
            if result == true, !suggestedAlternative,
               trimmedName == request.suggestedName.trimmingCharacters(in: .whitespacesAndNewlines) {
                suggestedAlternative = true
                let base = trimmedName
                for suffix in 2...20 {
                    let candidate = "\(base) (\(suffix))"
                    let available = await model.albumExists(candidate)
                    guard !Task.isCancelled, trimmedName == base else { return }
                    if available == false {
                        name = candidate
                        return
                    }
                    if available == nil { break }
                }
            }
            exists = result
            checkedName = trimmedName
            checking = false
        }
    }

    @ViewBuilder
    private var nameStatus: some View {
        if exists == true {
            Label("An album with this name already exists. Choose another name to preserve it.", systemImage: "exclamationmark.triangle")
                .font(.callout)
        } else if exists == false {
            Label("A new album will be created.", systemImage: "checkmark.circle")
                .font(.callout)
                .foregroundStyle(.secondary)
        } else {
            Text(checking || checkedName == nil
                 ? "Checking the album name…"
                 : "The album name could not be checked. Try another name or reopen this dialog.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}
