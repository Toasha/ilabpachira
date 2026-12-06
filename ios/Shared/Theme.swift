import SwiftUI

/// Web 版と同じ、パキラの緑のニューモーフィズム。
enum Theme {
    static let bg = Color(hex: 0xE9F2E6)
    static let darkShadow = Color(hex: 0xB8CBB3)
    static let lightShadow = Color.white
    static let text = Color(hex: 0x2C3E29)
    static let textMuted = Color(hex: 0x687D64)

    static let green200 = Color(hex: 0xCEE5C6)
    static let green400 = Color(hex: 0x9AC681)
    static let green500 = Color(hex: 0x7FAE64)
    static let green600 = Color(hex: 0x628E4B)
    static let green700 = Color(hex: 0x4C6F3B)

    static let greenInnerDark = Color(hex: 0x759C5F)
    static let greenInnerLight = Color(hex: 0xBFF0A3)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

extension Font {
    /// Zen Maru Gothic。文字の大きさの設定に合わせて伸び縮みする。
    static func maru(_ size: CGFloat, bold: Bool = true, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(bold ? "ZenMaruGothic-Bold" : "ZenMaruGothic-Regular", size: size, relativeTo: style)
    }
}

// MARK: - 面

/// 浮き出た面
struct RaisedSurface: ViewModifier {
    var radius: CGFloat = 22
    var depth: CGFloat = 6

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Theme.bg)
                .shadow(color: Theme.darkShadow, radius: depth * 1.2, x: depth, y: depth)
                .shadow(color: Theme.lightShadow, radius: depth * 1.2, x: -depth, y: -depth)
        )
    }
}

/// 押し込まれた緑の面(済んだ時)
struct GreenPressedSurface: ViewModifier {
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(
                    Theme.green400
                        .shadow(.inner(color: Theme.greenInnerDark, radius: 4, x: 4, y: 4))
                        .shadow(.inner(color: Theme.greenInnerLight, radius: 4, x: -4, y: -4))
                )
        )
    }
}

/// 押し込まれた面(地の色)
struct InsetSurface: ViewModifier {
    var radius: CGFloat = 16

    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(
                    Theme.bg
                        .shadow(.inner(color: Theme.darkShadow, radius: 3, x: 3, y: 3))
                        .shadow(.inner(color: Theme.lightShadow, radius: 3, x: -3, y: -3))
                )
        )
    }
}

extension View {
    func raised(radius: CGFloat = 22, depth: CGFloat = 6) -> some View {
        modifier(RaisedSurface(radius: radius, depth: depth))
    }

    func greenPressed(radius: CGFloat = 22) -> some View {
        modifier(GreenPressedSurface(radius: radius))
    }

    func inset(radius: CGFloat = 16) -> some View {
        modifier(InsetSurface(radius: radius))
    }
}

/// 押した時に少し沈むボタン
struct SoftPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
