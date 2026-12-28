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
            FrameWorkPalette(
                window: Color(hex: 0x141820),
                toolbar: Color(hex: 0x1B202A),
                sidebar: Color(hex: 0x1B202A),
                surface: Color(hex: 0x242A35),
                insetSurface: Color(hex: 0x1C222C),
                control: Color(hex: 0x2C3442),
                border: Color(hex: 0x3C4655),
                separator: Color(hex: 0x3C4655),
                textPrimary: Color(hex: 0xF4F6FA),
                textSecondary: Color(hex: 0xB4BDCD),
                textTertiary: Color(hex: 0x929DAE),
                accent: Color(hex: 0x3475E8),
                accentText: Color(hex: 0x91B8FF),
                selected: Color(hex: 0x263C61),
                success: Color(hex: 0x7CDCB3),
                successSurface: Color(hex: 0x203C33),
                warning: Color(hex: 0xF3C177),
                warningSurface: Color(hex: 0x413324),
                destructive: Color(hex: 0xFF9F9F),
                destructiveSurface: Color(hex: 0x492A30),
                focus: Color(hex: 0x91B8FF),
                hover: Color(hex: 0x323C4B),
                pressed: Color(hex: 0x3A4657),
                disabled: Color(hex: 0x707A8B)
            )
        default:
            FrameWorkPalette(
                window: Color(hex: 0xEDF0F5),
                toolbar: Color(hex: 0xE3E8F0),
                sidebar: Color(hex: 0xE3E8F0),
                surface: Color(hex: 0xFFFFFF),
                insetSurface: Color(hex: 0xF2F5F9),
                control: Color(hex: 0xEAF0F7),
                border: Color(hex: 0xC8D0DC),
                separator: Color(hex: 0xC8D0DC),
                textPrimary: Color(hex: 0x182536),
                textSecondary: Color(hex: 0x4C6077),
                textTertiary: Color(hex: 0x687A8F),
                accent: Color(hex: 0x245DD8),
                accentText: Color(hex: 0x2456AB),
                selected: Color(hex: 0xDCE7FC),
                success: Color(hex: 0x176848),
                successSurface: Color(hex: 0xE1F2E8),
                warning: Color(hex: 0x89510C),
                warningSurface: Color(hex: 0xFFF0DC),
                destructive: Color(hex: 0xAA2636),
                destructiveSurface: Color(hex: 0xF8E5E8),
                focus: Color(hex: 0x245DD8),
                hover: Color(hex: 0xD6E0ED),
                pressed: Color(hex: 0xC9D6E7),
                disabled: Color(hex: 0x8996A6)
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
        guard isEnabled else { return palette.control.opacity(0.55) }
        if configuration.isPressed { return palette.pressed }
        if isHovered { return palette.hover }
        switch role {
        case .primary: return palette.accent
        case .secondary: return palette.control
        case .destructive: return palette.destructiveSurface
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

    var body: some View {
        configuration.label
            .font(FrameWorkTypography.secondary.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, FrameWorkSpacing.medium)
            .padding(.vertical, FrameWorkSpacing.small)
            .background(background, in: RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .overlay {
                RoundedRectangle(cornerRadius: FrameWorkRadius.control)
                    .strokeBorder(hasFocus ? palette.focus : palette.border.opacity(role == .primary ? 0 : 0.7),
                                  lineWidth: hasFocus ? 2 : 1)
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
        configuration.label
            .font(.callout.weight(isSelected ? .semibold : .medium))
            .foregroundStyle(isSelected ? palette.accentText : palette.textSecondary)
            .padding(.horizontal, FrameWorkSpacing.medium)
            .padding(.vertical, FrameWorkSpacing.small)
            .background(
                isSelected ? palette.selected : (configuration.isPressed ? palette.pressed : .clear),
                in: RoundedRectangle(cornerRadius: FrameWorkRadius.control)
            )
            .contentShape(RoundedRectangle(cornerRadius: FrameWorkRadius.control))
            .opacity(configuration.isPressed ? 0.88 : 1)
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
    let count: Int
    let isEmphasized: Bool
    @Environment(\.frameWorkPalette) private var palette

    var body: some View {
        Text(count.formatted())
            .font(.system(.caption2, design: .rounded).weight(.bold))
            .monospacedDigit()
            .foregroundStyle(isEmphasized ? palette.accentText : palette.textSecondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(isEmphasized ? palette.selected : palette.control, in: Capsule())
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
