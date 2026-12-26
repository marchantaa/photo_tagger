import SwiftUI
import AppKit

// MARK: - Root view -----------------------------------------------------------
// Hosts the section navigation. Everything that must survive a mode switch lives here:
// the Photos poll loop, and the Tag panel's typed text.

struct ContentView: View {
    @EnvironmentObject var model: TaggerModel
    @State private var section: AppSection = .tag
    @State private var compact = false
    @State private var tagFilter = ""
    @State private var newKeyword = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                AppNavBar(selection: $section, compact: compact)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            Divider()

            switch section {
            case .filters:
                FiltersModeView()
            default:
                // Tag is also the fallback for sections that aren't available yet.
                KeywordPanelView(filter: $tagFilter, newKeyword: $newKeyword)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .onGeometryChange(for: Bool.self) { $0.size.width < 860 } action: { compact = $0 }
        .task { await model.pollLoop() }
    }
}
