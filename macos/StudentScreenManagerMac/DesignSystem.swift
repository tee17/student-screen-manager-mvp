import SwiftUI

// MARK: - Design System (Claymorphism for Kids 5-8)

enum DS {
    // MARK: - Colors

    enum Color {
        // Primary palette - playful indigo + energetic orange
        static let primary = SwiftUI.Color(red: 0.31, green: 0.27, blue: 0.90)        // #4F46E5
        static let primaryLight = SwiftUI.Color(red: 0.51, green: 0.55, blue: 0.97)   // #818CF8
        static let accent = SwiftUI.Color(red: 0.98, green: 0.45, blue: 0.09)         // #F97316 (orange)
        static let accentLight = SwiftUI.Color(red: 1.0, green: 0.65, blue: 0.35)     // lighter orange
        static let success = SwiftUI.Color(red: 0.20, green: 0.78, blue: 0.35)         // green
        static let error = SwiftUI.Color(red: 0.95, green: 0.25, blue: 0.25)           // red

        // Pastel background gradients
        static let bgTop = SwiftUI.Color(red: 0.93, green: 0.95, blue: 1.00)      // #EEF2FF
        static let bgMid = SwiftUI.Color(red: 0.98, green: 0.92, blue: 0.85)      // peach
        static let bgBot = SwiftUI.Color(red: 0.85, green: 0.98, blue: 0.90)      // mint

        // Card clay colors
        static let clay = SwiftUI.Color(red: 0.98, green: 0.98, blue: 0.99)        // off-white clay
        static let clayPressed = SwiftUI.Color(red: 0.92, green: 0.93, blue: 0.97)
        static let clayBorder = SwiftUI.Color(red: 0.75, green: 0.78, blue: 0.88)

        // Text
        static let textPrimary = SwiftUI.Color(red: 0.12, green: 0.11, blue: 0.29)  // #1E1B4B
        static let textSecondary = SwiftUI.Color(red: 0.35, green: 0.35, blue: 0.50)
        static let textOnAccent = SwiftUI.Color.white

        // Shadows for claymorphism
        static let shadowOuter = SwiftUI.Color(red: 0.65, green: 0.68, blue: 0.85).opacity(0.35)
        static let shadowInner = SwiftUI.Color.white.opacity(0.7)
        static let shadowDeep = SwiftUI.Color(red: 0.55, green: 0.58, blue: 0.80).opacity(0.25)

        // MARK: - Legacy aliases (mapped onto the kid-friendly palette)

        static let accentBlue = primary
        static let accentGreen = success
        static let accentOrange = accent
        static let accentRed = error
        static let accentPurple = primaryLight

        static let bgLight = bgTop
        static let bgDarkTop = bgTop
        static let bgDarkBot = bgBot

        static let cardLight = clay
        static let cardBorderLight = clayBorder
        static let cardDark = clay
        static let cardDarkInput = clayPressed
        static let cardBorderDark = clayBorder

        static let textPrimaryDark = textPrimary
        static let textSecondaryDark = textSecondary

        static let shadowLight = shadowOuter
        static let shadowDark = shadowOuter

        // MARK: - Adaptive colors

        static func viewBackground(for scheme: ColorScheme) -> SwiftUI.Color {
            scheme == .dark
                ? SwiftUI.Color(red: 0.08, green: 0.08, blue: 0.14)
                : bgTop
        }

        static func cardBackground(for scheme: ColorScheme) -> SwiftUI.Color {
            scheme == .dark
                ? SwiftUI.Color(red: 0.14, green: 0.14, blue: 0.22)
                : clay
        }

        static func cardBorder(for scheme: ColorScheme) -> SwiftUI.Color {
            scheme == .dark
                ? SwiftUI.Color.white.opacity(0.12)
                : clayBorder
        }

        static func adaptiveTextPrimary(for scheme: ColorScheme) -> SwiftUI.Color {
            scheme == .dark ? .white : textPrimary
        }

        static func adaptiveTextSecondary(for scheme: ColorScheme) -> SwiftUI.Color {
            scheme == .dark
                ? SwiftUI.Color(red: 0.75, green: 0.78, blue: 0.85)
                : textSecondary
        }

        static func shadow(for scheme: ColorScheme) -> SwiftUI.Color {
            scheme == .dark
                ? SwiftUI.Color.black.opacity(0.35)
                : shadowOuter
        }
    }

    // MARK: - Spacing (8pt grid)

    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 28
        static let xxxl: CGFloat = 36
    }

    // MARK: - Corner Radius (Claymorphism: 20-24px)

    enum Radius {
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 28
    }

    // MARK: - Border Width (Claymorphism: 3-4px)

    enum Border {
        static let thin: CGFloat = 2
        static let regular: CGFloat = 3
        static let thick: CGFloat = 4
    }

    // MARK: - Claymorphism Shadow Presets

    enum ClayShadow {
        static let cardOuter = SwiftUI.Color(red: 0.65, green: 0.68, blue: 0.85).opacity(0.35)
        static let cardInner = SwiftUI.Color.white.opacity(0.7)
        static let cardRadius: CGFloat = 16
        static let cardOffset: CGFloat = 6

        static let buttonOuter = SwiftUI.Color(red: 0.55, green: 0.58, blue: 0.80).opacity(0.4)
        static let buttonInner = SwiftUI.Color.white.opacity(0.6)
        static let buttonRadius: CGFloat = 8
        static let buttonOffset: CGFloat = 4

        static let floatingOuter = SwiftUI.Color(red: 0.50, green: 0.53, blue: 0.75).opacity(0.5)
        static let floatingInner = SwiftUI.Color.white.opacity(0.8)
        static let floatingRadius: CGFloat = 24
        static let floatingOffset: CGFloat = 10
    }
}

// MARK: - Font Hierarchy (Kid-friendly rounded)

enum DSFont {
    static let hero = Font.system(size: 80, weight: .ultraLight, design: .rounded)
    static let largeTitle = Font.system(size: 44, weight: .bold, design: .rounded)
    static let title1 = Font.system(size: 32, weight: .bold, design: .rounded)
    static let title2 = Font.system(size: 26, weight: .bold, design: .rounded)
    static let title3 = Font.system(size: 22, weight: .bold, design: .rounded)
    static let body = Font.system(size: 18, weight: .regular, design: .rounded)
    static let bodyBold = Font.system(size: 18, weight: .bold, design: .rounded)
    static let subheadline = Font.system(size: 16, weight: .regular, design: .rounded)
    static let caption = Font.system(size: 14, weight: .regular, design: .rounded)
    static let captionBold = Font.system(size: 14, weight: .bold, design: .rounded)
    static let caption2 = Font.system(size: 12, weight: .regular, design: .rounded)
    static let small = Font.system(size: 12, weight: .regular, design: .rounded)
}

// MARK: - Rounded Font Helper

extension Font {
    static func rounded(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Claymorphism View Modifiers

struct ClayCard: ViewModifier {
    let cornerRadius: CGFloat
    let borderWidth: CGFloat

    func body(content: Content) -> some View {
        content
            .background(DS.Color.clay)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(DS.Color.clayBorder, lineWidth: borderWidth)
            )
            .shadow(
                color: DS.ClayShadow.cardOuter,
                radius: DS.ClayShadow.cardRadius,
                x: 0,
                y: DS.ClayShadow.cardOffset
            )
            .shadow(
                color: DS.ClayShadow.cardInner,
                radius: DS.ClayShadow.cardRadius,
                x: 0,
                y: -DS.ClayShadow.cardOffset / 2
            )
    }
}

struct ClayButton: ViewModifier {
    let isPressed: Bool
    let accent: SwiftUI.Color

    func body(content: Content) -> some View {
        content
            .background(isPressed ? DS.Color.clayPressed : DS.Color.clay)
            .cornerRadius(DS.Radius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.lg)
                    .stroke(DS.Color.clayBorder, lineWidth: DS.Border.regular)
            )
            .shadow(
                color: DS.ClayShadow.buttonOuter,
                radius: DS.ClayShadow.buttonRadius,
                x: 0,
                y: isPressed ? DS.ClayShadow.buttonOffset / 2 : DS.ClayShadow.buttonOffset
            )
            .shadow(
                color: DS.ClayShadow.buttonInner,
                radius: DS.ClayShadow.buttonRadius,
                x: 0,
                y: isPressed ? -DS.ClayShadow.buttonOffset / 4 : -DS.ClayShadow.buttonOffset / 2
            )
            .scaleEffect(isPressed ? 0.97 : 1.0)
            .brightness(isPressed ? -0.05 : 0)
            .animation(.interactiveSpring(response: 0.2, dampingFraction: 0.7), value: isPressed)
    }
}

struct ClayProgressViewStyle: ProgressViewStyle {
    let accent: SwiftUI.Color
    let height: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let fraction = configuration.fractionCompleted ?? 0
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(DS.Color.clayBorder)
                    .frame(height: height)
                    .overlay(
                        RoundedRectangle(cornerRadius: height / 2)
                            .stroke(DS.Color.clayBorder.opacity(0.5), lineWidth: 1)
                    )
                    .shadow(color: DS.ClayShadow.cardOuter.opacity(0.5), radius: 4, x: 0, y: 2)
                    .shadow(color: DS.ClayShadow.cardInner, radius: 2, x: 0, y: -1)

                RoundedRectangle(cornerRadius: height / 2)
                    .fill(
                        LinearGradient(
                            colors: [accent, accent.opacity(0.8)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * fraction, height: height)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: fraction)
            }
        }
        .frame(height: height)
    }
}

// MARK: - View Extensions

extension View {
    func clayCard(cornerRadius: CGFloat = DS.Radius.lg, borderWidth: CGFloat = DS.Border.regular) -> some View {
        modifier(ClayCard(cornerRadius: cornerRadius, borderWidth: borderWidth))
    }

    func clayButton(accent: SwiftUI.Color = DS.Color.primary, isPressed: Bool) -> some View {
        modifier(ClayButton(isPressed: isPressed, accent: accent))
    }
}

// MARK: - Card Group Box Styles

struct DSCardGroupBoxStyle: GroupBoxStyle {
    let colorScheme: ColorScheme

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Spacing.md)
        .background(DS.Color.cardBackground(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .stroke(DS.Color.cardBorder(for: colorScheme), lineWidth: 1)
        )
        .shadow(color: DS.Color.shadow(for: colorScheme), radius: 8, y: 3)
    }
}

struct DSSectionGroupBoxStyle: GroupBoxStyle {
    let color: Color
    let colorScheme: ColorScheme

    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading) {
            configuration.content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Spacing.md)
        .background(DS.Color.cardBackground(for: colorScheme))
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .stroke(color.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: DS.Color.shadow(for: colorScheme), radius: 6, y: 2)
    }
}
