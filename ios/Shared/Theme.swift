import SwiftUI
import UIKit

/// アプリとウィジェットで使う、明るい時と暗い時の色。
enum Theme {
    static let bg = color(light: 0xE9F2E6, dark: 0x141A13)
    static let text = color(light: 0x2C3E29, dark: 0xDDE8D9)
    static let textMuted = color(light: 0x687D64, dark: 0x9DB098)

    static let green200 = color(light: 0xCEE5C6, dark: 0x2A3A26)
    static let green400 = color(light: 0x9AC681, dark: 0x557C41)
    static let green500 = color(light: 0x7FAE64, dark: 0x6FA055)
    static let green600 = color(light: 0x628E4B, dark: 0x8DBF73)
    static let green700 = color(light: 0x4C6F3B, dark: 0xA9D38F)

    /// 白い数字が読めるよう、選んだ日の丸は暗い時も濃い緑にする。
    static let selectedDay = color(light: 0x2C3E29, dark: 0x4F6B46)

    private static func color(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }
}

extension Font {
    /// Zen Maru Gothic。文字の大きさの設定に合わせて伸び縮みする。
    static func maru(_ size: CGFloat, bold: Bool = true, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(bold ? "ZenMaruGothic-Bold" : "ZenMaruGothic-Regular", size: size, relativeTo: style)
    }
}
