import SwiftUI
import AppKit

enum FrameWorkSpacing {
    static let xSmall: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let xLarge: CGFloat = 24
}

enum FrameWorkRadius {
    static let control: CGFloat = 7
    static let panel: CGFloat = 10
    static let pill: CGFloat = 999
}

enum FrameWorkTypography {
    static let pageTitle = Font.system(.title2, design: .default).weight(.semibold)
    static let sectionTitle = Font.system(.headline, design: .default).weight(.semibold)
    static let body = Font.system(.body, design: .default)
    static let secondary = Font.system(.subheadline, design: .default)
    static let caption = Font.system(.caption, design: .default)
}

struct FrameWorkPalette {
    let window: Color
    let toolbar: Color
    let sidebar: Color
    let surface: Color
    let insetSurface: Color
    let control: Color
    let border: Color
    let separator: Color
    let textPrimary: Color
    let textSecondary: Color
    let textTertiary: Color
    let accent: Color
    let accentText: Color
    let selected: Color
    let success: Color
    let successSurface: Color
    let warning: Color
    let warningSurface: Color
    let destructive: Color
    let destructiveSurface: Color
    let focus: Color
    let hover: Color
    let pressed: Color
    let disabled: Color

    static func palette(for colorScheme: ColorScheme) -> FrameWorkPalette {
        switch colorScheme {
        case .dark:
            // Obsidian Darkroom
            FrameWorkPalette(
                window: Color(hex: 0x13161B),
                toolbar: Color(hex: 0x191D24),
                sidebar: Color(hex: 0x161A20),
                surface: Color(hex: 0x1D2129),
                insetSurface: Color(hex: 0x242933),
                control: Color(hex: 0x232833),
                border: Color.white.opacity(0.10),
                separator: Color.white.opacity(0.08),
                textPrimary: Color(hex: 0xF2F5FA),
                textSecondary: Color(hex: 0xA4AEBE),
                textTertiary: Color(hex: 0x758094),
                accent: Color(hex: 0x4C8BFF),
                accentText: Color(hex: 0x91B8FF),
                selected: Color(hex: 0x4C8BFF).opacity(0.20),
                success: Color(hex: 0x34C785),
                successSurface: Color(hex: 0x34C785).opacity(0.16),
                warning: Color(hex: 0xF0A83C),
                warningSurface: Color(hex: 0xF0A83C).opacity(0.15),
                destructive: Color(hex: 0xF25C5C),
                destructiveSurface: Color(hex: 0xF25C5C).opacity(0.15),
                focus: Color(hex: 0x4C8BFF),
                hover: Color(hex: 0x2D3442),
                pressed: Color(hex: 0x363F50),
                disabled: Color(hex: 0x677286)
            )
        default:
            // Gallery Proofing Table
            FrameWorkPalette(
                window: Color(hex: 0xF1F4F8),
                toolbar: Color(hex: 0xE8ECF3),
                sidebar: Color(hex: 0xE6EBF2),
                surface: Color(hex: 0xFFFFFF),
                insetSurface: Color(hex: 0xF4F7FB),
                control: Color(hex: 0xFFFFFF),
                border: Color(hex: 0x0F172A).opacity(0.12),
                separator: Color(hex: 0x0F172A).opacity(0.08),
                textPrimary: Color(hex: 0x0F172A),
                textSecondary: Color(hex: 0x475569),
                textTertiary: Color(hex: 0x64748B),
                accent: Color(hex: 0x2563EB),
                accentText: Color(hex: 0x1D4ED8),
                selected: Color(hex: 0x2563EB).opacity(0.12),
                success: Color(hex: 0x127B4E),
                successSurface: Color(hex: 0x127B4E).opacity(0.11),
                warning: Color(hex: 0xC4760A),
                warningSurface: Color(hex: 0xC4760A).opacity(0.12),
                destructive: Color(hex: 0xC92A2A),
                destructiveSurface: Color(hex: 0xC92A2A).opacity(0.10),
                focus: Color(hex: 0x2563EB),
                hover: Color(hex: 0xE2E8F0),
                pressed: Color(hex: 0xCBD5E1),
                disabled: Color(hex: 0x94A3B8)
            )
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

private struct FrameWorkPaletteKey: EnvironmentKey {
    static let defaultValue = FrameWorkPalette.palette(for: .light)
}

extension EnvironmentValues {
    var frameWorkPalette: FrameWorkPalette {
        get { self[FrameWorkPaletteKey.self] }
        set { self[FrameWorkPaletteKey.self] = newValue }
    }
}

struct FrameWorkTheme<Content: View>: View {
    let appearance: AppAppearancePreference
    @ViewBuilder let content: Content
    @EnvironmentObject private var appearanceStore: AppAppearanceStore

    var body: some View {
        // AppKit appearance callbacks update this observable shared state immediately.
        let resolvedScheme = appearance.colorScheme ?? appearanceStore.systemColorScheme
        let palette = FrameWorkPalette.palette(for: resolvedScheme)

        content
            .environment(\.colorScheme, resolvedScheme)
            .environment(\.frameWorkPalette, palette)
            .background(palette.window.ignoresSafeArea())
            .preferredColorScheme(appearance.colorScheme)
    }
}

enum FrameWorkButtonRole {
    case primary
    case secondary
    case destructive
}

struct FrameWorkButtonStyle: ButtonStyle {
    @Environment(\.frameWorkPalette) private var palette
    @Environment(\.isEnabled) private var isEnabled
    let role: FrameWorkButtonRole

    func makeBody(configuration: Configuration) -> some View {
        FrameWorkButtonBody(
            configuration: configuration,
            palette: palette,
            role: role,
            isEnabled: isEnabled
        )
    }
}

private struct FrameWorkButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let palette: FrameWorkPalette
    let role: FrameWorkButtonRole
    let isEnabled: Bool
    @Environment(\.isFocused) private var hasFocus
    @State private var isHovered = false

    private var background: Color {
        guard isEnabled else { return palette.control.opacity(0.45) }
        switch role {
        case .primary:
            if configuration.isPressed { return palette.accent.opacity(0.82) }
            if isHovered { return palette.accent.opacity(0.92) }
            return palette.accent
        case .secondary:
            if configuration.isPressed { return palette.pressed }
            if isHovered { return palette.hover }
            return palette.control
        case .destructive:
            if configuration.isPressed { return palette.destructive.opacity(0.30) }
            if isHovered { return palette.destructive.opacity(0.22) }
            return palette.destructiveSurface
        }
    }

    private var foreground: Color {
        guard isEnabled else { return palette.disabled }
        switch role {
        case .primary: return Color.white
        case .secondary: return palette.textPrimary
        case .destructive: return palette.destructive
        }
    }

    private var borderStroke: Color {
        if hasFocus { return palette.focus }
        guard isEnabled else { return palette.border.opacity(0.55) }
        switch role {
        case .primary: return .clear
        case .secondary: return palette.border
        case .destructive: return palette.destructive.opacity(0.45)
        }
    }

    var body: some View {
        configuration.label
            .font(FrameWorkTypography.secondary.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, FrameWorkSpacing.medium)
            .padding(.vertical, 6)
            .background(background, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(borderStroke, lineWidth: hasFocus ? 2 : 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .onHover { isHovered = $0 }
            .opacity(isEnabled ? 1 : 0.72)
    }
}

struct FrameWorkNavigationButtonStyle: ButtonStyle {
    @Environment(\.frameWorkPalette) private var palette
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        FrameWorkNavigationButtonBody(
            configuration: configuration,
            palette: palette,
            isSelected: isSelected
        )
    }
}

private struct FrameWorkNavigationButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let palette: FrameWorkPalette
    let isSelected: Bool
    @State private var isHovered = false

    private var background: Color {
        if isSelected {
            return configuration.isPressed ? palette.accent.opacity(0.85) : palette.accent
        }
        if configuration.isPressed { return palette.pressed }
        if isHovered { return palette.hover.opacity(0.7) }
        return .clear
    }

    private var foreground: Color {
        if isSelected { return .white }
        return isHovered ? palette.textPrimary : palette.textSecondary
    }

    var body: some View {
        configuration.label
            .font(.system(.callout, design: .default).weight(isSelected ? .semibold : .medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(background, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(RoundedRectangle(cornerRadius: 7))
            .onHover { isHovered = $0 }
            .opacity(configuration.isPressed ? 0.90 : 1)
    }
}

struct FrameWorkStatusIndicator: View {
    enum Kind {
        case neutral
        case success
        case warning
        case destructive
    }

    let title: String
    let kind: Kind
    @Environment(\.frameWorkPalette) private var palette

    private var color: Color {
        switch kind {
        case .neutral: palette.textSecondary
        case .success: palette.success
        case .warning: palette.warning
        case .destructive: palette.destructive
        }
    }

    var body: some View {
        Label(title, systemImage: "circle.fill")
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .font(FrameWorkTypography.caption)
            .foregroundStyle(color)
            .labelStyle(.titleAndIcon)
            .imageScale(.small)
    }
}

struct FrameWorkCountBadge: View {
    enum Style {
        case standard
        case amber
    }

    let count: Int
    let isEmphasized: Bool
    var style: Style = .standard
    @Environment(\.frameWorkPalette) private var palette

    private var foreground: Color {
        switch style {
        case .amber: Color(hex: 0x1A1200)
        case .standard: isEmphasized ? palette.accentText : palette.textSecondary
        }
    }

    private var background: Color {
        switch style {
        case .amber: palette.warning
        case .standard: isEmphasized ? palette.selected : palette.control
        }
    }

    var body: some View {
        Text(count.formatted())
            .font(.system(.caption2, design: .rounded).weight(.bold))
            .monospacedDigit()
            .foregroundStyle(foreground)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(background, in: Capsule())
            .accessibilityHidden(true)
    }
}

struct FrameWorkSectionHeader: View {
    let title: String
    var subtitle: String? = nil
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: FrameWorkSpacing.xSmall) {
            Text(title).font(FrameWorkTypography.sectionTitle).foregroundStyle(palette.textPrimary)
            if let subtitle {
                Text(subtitle).font(FrameWorkTypography.secondary).foregroundStyle(palette.textSecondary)
            }
        }
    }
}

struct FrameWorkCard<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        content
            .padding(FrameWorkSpacing.large)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: FrameWorkRadius.panel))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.panel)
                    .strokeBorder(palette.border.opacity(0.7), lineWidth: 1)
            }
    }
}

struct FrameWorkSearchField: View {
    @Binding var text: String
    let prompt: String
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        HStack(spacing: FrameWorkSpacing.small) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(palette.textSecondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
        }
        .padding(.horizontal, FrameWorkSpacing.medium)
        .padding(.vertical, FrameWorkSpacing.small)
        .background(palette.control, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
        .overlay {
            RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                .strokeBorder(palette.border, lineWidth: 1)
        }
    }
}
