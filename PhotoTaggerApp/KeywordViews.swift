import SwiftUI
import AppKit

// MARK: - Keyword panel building blocks ---------------------------------------
// Small reusable views for Tag mode. Moved out of ContentViews.swift unchanged.

enum ButtonSize: Int, CaseIterable {
    case small = 0, medium = 1, large = 2
    var font: CGFloat { [12, 14, 17][rawValue] }
    var minWidth: CGFloat { [160, 190, 240][rawValue] }
    var height: CGFloat { [34, 42, 52][rawValue] }
    var label: String { ["S", "M", "L"][rawValue] }
}

/// One tag currently on the selection. "3/5" appears when only some selected photos have it.
struct TagChip: View {
    let name: String
    let count: Int
    let total: Int
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(name)
                .font(.callout)
            if count < total {
                Text("\(count)/\(total)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Remove “\(name)” from the selected photos")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule().fill(count == total ? Color.accentColor.opacity(0.28) : Color.gray.opacity(0.18))
        )
    }
}

/// Lays chips out left-to-right, wrapping onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > maxW {
                y += rowH + spacing
                x = 0
                rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX {
                y += rowH + spacing
                x = bounds.minX
                rowH = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

struct KeywordButton: View {
    let label: String
    let count: Int?
    let state: KeywordState
    let enabled: Bool
    let size: ButtonSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(label)
                    .font(.system(size: size.font, weight: .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                if let count {
                    Text(count.formatted())
                        .font(.system(size: size.font - 3))
                        .opacity(0.65)
                }
            }
            .frame(maxWidth: .infinity, minHeight: size.height)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(state == .all ? Color.accentColor : Color.gray.opacity(0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(state == .some ? Color.accentColor : Color.clear, lineWidth: 2)
            )
            .foregroundStyle(state == .all ? Color.white : Color.primary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.6)
    }
}
