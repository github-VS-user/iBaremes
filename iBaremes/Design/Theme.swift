import SwiftUI

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }

    static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// Palette taken from the app icon: royal blue, white paper, one green and one red.
enum Brand {
    static let blue = Color(light: 0x0E57B8, dark: 0x4C8BE6)
    static let blueDeep = Color(light: 0x0A3F86, dark: 0x1B4C8F)
    static let positive = Color(light: 0x0B7A4B, dark: 0x4FCF95)
    static let warning = Color(light: 0x9A5B00, dark: 0xE9B067)
    static let danger = Color(light: 0xB3261E, dark: 0xFF8A80)

    static let canvas = Color(light: 0xF1F4F8, dark: 0x0B0D11)
    static let paper = Color(light: 0xFFFFFF, dark: 0x14171C)
    static let paperAlt = Color(light: 0xF6F8FB, dark: 0x1B1F26)
    static let field = Color(light: 0xF7F9FC, dark: 0x181C22)
    static let ink = Color(light: 0x0B1523, dark: 0xF4F6FA)
    static let muted = Color(light: 0x5C6776, dark: 0x9AA4B2)
    static let rule = Color.adaptive(
        light: UIColor(white: 0.10, alpha: 0.12),
        dark: UIColor(white: 1, alpha: 0.10)
    )

    /// Backwards-compatible aliases used across the screens.
    static let accent = blue
    static let background = canvas
    static let surface = paper
    static let surfaceAlt = paperAlt
    static let secondaryInk = muted
    static let hairline = rule
}

// MARK: - Surfaces

private struct CardSurface: ViewModifier {
    var padding: CGFloat
    var radius: CGFloat
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Brand.paper, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Brand.rule, lineWidth: 1)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16, radius: CGFloat = 14) -> some View {
        modifier(CardSurface(padding: padding, radius: radius))
    }

    func appBackground() -> some View {
        background(Brand.canvas.ignoresSafeArea())
    }
}

struct HeroPanel<Content: View>: View {
    var tone: Color = Brand.blue
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tone, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Type

struct SectionHeading: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Brand.ink)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Brand.muted)
            }
        }
    }
}

struct Wordmark: View {
    var size: CGFloat = 28

    var body: some View {
        HStack(spacing: 8) {
            Image("BrandMark")
                .resizable()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
            Text("iBaremes")
                .font(.system(size: size * 0.62, weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(Brand.ink)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("iBaremes")
    }
}

// MARK: - Controls

struct BrandButtonStyle: ButtonStyle {
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? 10 : 13)
            .background(Brand.blue, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(Brand.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(Brand.paper, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Brand.rule, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct HeroButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(Brand.blue)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

private struct FieldChrome: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .background(Brand.field, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Brand.rule, lineWidth: 1)
            )
    }
}

extension View {
    func field() -> some View { modifier(FieldChrome()) }
}

struct FieldLabel: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Brand.muted)
    }
}

// MARK: - Data display

struct ScoreRing: View {
    var fraction: Double
    var lineWidth: CGFloat = 4

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.28), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.01, min(1, fraction)))
                .stroke(Color.white, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}

struct ScaleBar: View {
    var fraction: Double
    var tint: Color = Brand.blue
    var height: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle().fill(Brand.rule)
                Rectangle()
                    .fill(tint)
                    .frame(width: max(height, proxy.size.width * max(0, min(1, fraction))))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct GradeScaleStrip: View {
    var fraction: Double
    var passFraction: Double
    var minimumLabel: String
    var maximumLabel: String
    var foreground: Color = .white

    private func clamped(_ value: Double) -> Double { max(0, min(1, value)) }

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(foreground.opacity(0.28))
                        .frame(height: 2)
                    Rectangle()
                        .fill(foreground)
                        .frame(width: max(2, width * clamped(fraction)), height: 2)
                    Rectangle()
                        .fill(foreground.opacity(0.65))
                        .frame(width: 1, height: 8)
                        .offset(x: max(0, min(width - 1, width * clamped(passFraction))))
                    Circle()
                        .fill(foreground)
                        .frame(width: 7, height: 7)
                        .offset(x: max(0, min(width - 7, width * clamped(fraction) - 3.5)))
                }
                .frame(height: 10)
            }
            .frame(height: 10)
            HStack {
                Text(minimumLabel)
                Spacer()
                Text(maximumLabel)
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(foreground.opacity(0.6))
            .monospacedDigit()
        }
        .accessibilityHidden(true)
    }
}

struct ValueRow: View {
    let label: String
    let value: String
    var emphasised = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Brand.muted)
            Spacer(minLength: 12)
            Text(value)
                .font(.system(emphasised ? .headline : .subheadline, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(Brand.ink)
        }
    }
}

struct PrivacyFootnote: View {
    var text: String = "Everything is calculated and stored on this device."
    var body: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "lock")
                .font(.system(size: 11, weight: .medium))
                .padding(.top, 2)
            Text(text)
                .font(.system(size: 12))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Brand.muted)
    }
}

struct ResultPanel: View {
    let title: String
    let value: String
    var detail: String?
    var valueColor: Color = Brand.ink

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Brand.muted)
            Text(value)
                .font(.system(size: 34, weight: .semibold))
                .tracking(-1)
                .monospacedDigit()
                .foregroundStyle(valueColor)
            if let detail {
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(Brand.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

struct OnboardingMark: View {
    var size: CGFloat = 88

    var body: some View {
        Image("BrandMark")
            .resizable()
            .frame(width: size * 0.78, height: size * 0.78)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.17, style: .continuous))
            .padding(size * 0.11)
            .background(Color.white, in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct WideLayoutKey: EnvironmentKey {
    static let defaultValue = false
}

private struct DuoLayoutKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var isWideLayout: Bool {
        get { self[WideLayoutKey.self] }
        set { self[WideLayoutKey.self] = newValue }
    }

    /// A wide but short canvas: the iPhone Duo with its inner screen open, which
    /// is regular width and compact height. iPad and iPhone never report both.
    var isDuoLayout: Bool {
        get { self[DuoLayoutKey.self] }
        set { self[DuoLayoutKey.self] = newValue }
    }
}
