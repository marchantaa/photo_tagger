import SwiftUI
import AppKit

// MARK: - Keyword panel building blocks ---------------------------------------

enum ButtonSize: Int, CaseIterable {
    case small = 0, medium = 1, large = 2

    var font: CGFloat { [12, 13, 13.5][rawValue] }
    var minWidth: CGFloat { [152, 192, 226][rawValue] }
    var height: CGFloat { [34, 48, 60][rawValue] }
    var lineLimit: Int { [1, 3, 3][rawValue] }
    var horizontalPadding: CGFloat { [8, 10, 12][rawValue] }
    var verticalPadding: CGFloat { [5, 8, 10][rawValue] }
    var label: String { ["S", "M", "L"][rawValue] }
}

enum TagDensityFocusPolicy {
    static func next(current: Int, offset: Int) -> Int? {
        let next = current + offset
        return ButtonSize.allCases.contains(where: { $0.rawValue == next }) ? next : nil
    }
}

enum TagToolbarMode: Equatable {
    case wide
    case medium
    case compact
    case minimum

    static func resolve(width: CGFloat) -> TagToolbarMode {
        if width <= 700 { return .minimum }
        if width <= 960 { return .compact }
        if width < 1140 { return .medium }
        return .wide
    }

    var searchWidth: CGFloat {
        switch self {
        case .wide: 140
        case .medium: 100
        case .compact: 78
        case .minimum: 140
        }
    }

    var newKeywordWidth: CGFloat {
        switch self {
        case .wide: 125
        case .medium: 88
        case .compact: 70
        case .minimum: 112
        }
    }

    var usesTwoRows: Bool { self == .minimum }
    var usesTextActionLabels: Bool { self == .wide }
    var usesNewKeywordPopover: Bool { self == .compact }
}

/// Presentation-only mapping shared by every Recent and Category copy of a keyword.
struct KeywordTilePresentation: Equatable {
    let state: KeywordState
    let appliedCount: Int
    let selectedCount: Int
    let isEnabled: Bool

    init(state: KeywordState, appliedCount: Int, selectedCount: Int, isEnabled: Bool) {
        self.state = state
        self.appliedCount = max(0, appliedCount)
        self.selectedCount = max(0, selectedCount)
        self.isEnabled = isEnabled
    }

    var symbolName: String {
        guard isEnabled else { return "square" }
        switch state {
        case .all: return "checkmark"
        case .some: return "minus"
        case .none: return "square"
        }
    }

    var spokenState: String {
        guard isEnabled else { return "Disabled, no photos selected" }
        switch state {
        case .all: return "Applied to all selected photos"
        case .some: return "Partially applied"
        case .none: return "Not applied"
        }
    }

    var fraction: String? {
        guard isEnabled, state == .some, selectedCount > 0 else { return nil }
        return "\(appliedCount)/\(selectedCount)"
    }

    var actionDescription: String {
        guard isEnabled else { return "Select photos before applying a keyword" }
        return state == .all
            ? "Remove this keyword from all selected photos"
            : "Add this keyword to selected photos that are missing it"
    }

    var accessibilityValue: String {
        var parts = [spokenState]
        if let fraction { parts.append("\(fraction) selected photos") }
        return parts.joined(separator: ", ")
    }

    static func libraryCountDescription(_ count: Int) -> AttributedString {
        let resource = LocalizedStringResource("^[\(max(0, count)) photo](inflect: true) in library")
        return AttributedString(localized: resource)
    }
}

/// One tag currently on the selection. "3/5" appears when only some selected photos have it.
struct TagChip: View {
    let name: String
    let count: Int
    let total: Int
    var canRemove = true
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
            .disabled(!canRemove)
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

enum KeywordContrastPalette {
    static let approvedLightBlue = Color(red: 36.0 / 255, green: 93.0 / 255, blue: 216.0 / 255)
    static let lightTextBlue = Color(red: 23.0 / 255, green: 63.0 / 255, blue: 138.0 / 255)
    static let lightTint = Color(red: 233.0 / 255, green: 238.0 / 255, blue: 248.0 / 255)
}

struct KeywordButton: View {
    let keyword: String
    let label: String
    let categorySubtitle: String?
    let libraryCount: Int?
    let presentation: KeywordTilePresentation
    let size: ButtonSize
    var canInteract = true
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.frameWorkPalette) private var palette
    @State private var isHovered = false
    @FocusState private var isKeyboardFocused: Bool

    private var isPartial: Bool { presentation.isEnabled && presentation.state == .some }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                stateMark
                    .frame(width: 16, height: 16)

                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: size.font, weight: size == .large ? .semibold : .medium))
                        .foregroundStyle(presentation.state == .all && presentation.isEnabled ? Color.white : Color.primary)
                        .lineLimit(size.lineLimit)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if size == .large, let categorySubtitle {
                        Text(categorySubtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(presentation.state == .all && presentation.isEnabled ? Color.white : Color.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                countPresentation
            }
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, size.verticalPadding)
            .frame(maxWidth: .infinity, minHeight: size.height, alignment: .leading)
            .background(backgroundShape)
            .overlay(borderShape)
            .overlay(hoverShape)
            .overlay(focusShape)
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(KeywordTileButtonStyle(
            preservesContrast: presentation.state == .all && presentation.isEnabled
        ))
        .disabled(!presentation.isEnabled || !canInteract)
        .focused($isKeyboardFocused)
        .onHover { isHovered = $0 }
        .accessibilityLabel(keyword)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(presentation.actionDescription)
        .help(keyword)
    }

    @ViewBuilder
    private var stateMark: some View {
        if presentation.isEnabled {
            switch presentation.state {
            case .all:
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 16, height: 16)
                    .background(Color.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.75), lineWidth: 1))
            case .some:
                Image(systemName: "minus")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(colorScheme == .light ? KeywordContrastPalette.lightTextBlue : Color.accentColor)
                    .frame(width: 16, height: 16)
                    .background(
                        colorScheme == .light ? KeywordContrastPalette.lightTint : Color.accentColor.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 4)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(
                        colorScheme == .light ? KeywordContrastPalette.lightTextBlue : Color.accentColor,
                        lineWidth: 1
                    ))
            case .none:
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.secondary.opacity(0.8), lineWidth: 1.25)
                    .frame(width: 16, height: 16)
            }
        } else {
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color.secondary.opacity(0.48), lineWidth: 1.25)
                .frame(width: 16, height: 16)
        }
    }

    @ViewBuilder
    private var countPresentation: some View {
        VStack(alignment: .trailing, spacing: 2) {
            if let fraction = presentation.fraction {
                Text(fraction)
                    .font(.system(size: size == .small ? 10 : 11, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(colorScheme == .light ? KeywordContrastPalette.lightTextBlue : Color.accentColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(
                        colorScheme == .light ? KeywordContrastPalette.lightTint : Color.accentColor.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 4)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(
                        colorScheme == .light ? KeywordContrastPalette.lightTextBlue.opacity(0.55) : Color.accentColor.opacity(0.55),
                        lineWidth: 1
                    ))
                    .accessibilityHidden(true)
            }
            if let libraryCount {
                Text(libraryCount.formatted())
                    .font(.system(size: size == .small ? 9.5 : 11, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(presentation.state == .all && presentation.isEnabled ? Color.white : palette.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        presentation.state == .all && presentation.isEnabled
                            ? Color.white.opacity(0.20)
                            : palette.insetSurface,
                        in: Capsule()
                    )
                    .overlay(
                        Capsule().strokeBorder(
                            presentation.state == .all && presentation.isEnabled
                                ? Color.white.opacity(0.25)
                                : palette.border.opacity(0.65),
                            lineWidth: 0.75
                        )
                    )
                    .accessibilityHidden(true)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var backgroundShape: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(backgroundColor)
    }

    private var borderShape: some View {
        RoundedRectangle(cornerRadius: 8)
            .strokeBorder(borderColor, style: borderStyle)
    }

    private var hoverShape: some View {
        RoundedRectangle(cornerRadius: 8)
            .stroke(hoverColor, lineWidth: 1.5)
    }

    private var hoverColor: Color {
        guard isHovered, presentation.isEnabled else { return .clear }
        return presentation.state == .all ? Color.white.opacity(0.55) : Color.accentColor.opacity(0.65)
    }

    private var focusShape: some View {
        let focusColor = presentation.state == .all && presentation.isEnabled ? Color.white : Color.accentColor
        return RoundedRectangle(cornerRadius: 10)
            .stroke(isKeyboardFocused ? focusColor : Color.clear, lineWidth: 2)
            .padding(-2)
    }

    private var backgroundColor: Color {
        guard presentation.isEnabled else { return palette.control.opacity(0.45) }
        switch presentation.state {
        case .all: return palette.accent
        case .some: return palette.accent.opacity(0.14)
        case .none: return isHovered ? palette.hover : palette.control
        }
    }

    private var borderColor: Color {
        guard presentation.isEnabled else { return palette.border.opacity(0.45) }
        if isPartial { return palette.accent.opacity(0.55) }
        if presentation.state == .all { return palette.accent }
        return isHovered ? palette.accent.opacity(0.50) : palette.border
    }

    private var borderStyle: StrokeStyle {
        isPartial ? StrokeStyle(lineWidth: 1.25, dash: [5, 3]) : StrokeStyle(lineWidth: 1)
    }

    private var accessibilityValue: Text {
        guard let libraryCount else { return Text(presentation.accessibilityValue) }
        return Text("\(presentation.accessibilityValue); \(KeywordTilePresentation.libraryCountDescription(libraryCount))")
    }
}

private struct KeywordTileButtonStyle: ButtonStyle {
    let preservesContrast: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed && !preservesContrast ? 0.84 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
