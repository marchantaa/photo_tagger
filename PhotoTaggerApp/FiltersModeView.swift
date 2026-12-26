import SwiftUI

// MARK: - Filters mode (placeholder) ------------------------------------------
// Replaced in UI plan Steps 2-4 by the filter builder, preview and saved filters.
// Design reference: FilterMockup.swift previews.

struct FiltersModeView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text("Filters").font(.title2.bold())
            Text("The filter builder is coming next. Previewing filters never modifies your Photos library.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
