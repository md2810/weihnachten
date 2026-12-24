import SwiftUI
import UIKit

extension ShapeStyle where Self == Color {
    /// Akzentfarbe, nur für die wichtigste Aktion. Weiß darauf: 6,5:1 hell, 5,3:1 dunkel.
    static var pine: Color { .pine }
}

extension Color {
    static let pine = adaptive(light: 0x1B6B45, dark: 0x237A54, lightHighContrast: 0x0F4A2E, darkHighContrast: 0x1B6B45)

    /// Geschenkpapier hinter der Ziehung.
    static let paper = adaptive(light: 0xD5E6DA, dark: 0x10291E)
    static let paperStar = adaptive(light: 0xC3D9CA, dark: 0x183828)
    static let ribbon = adaptive(light: 0xB3261E, dark: 0xE0564C)

    /// Geschenkanhänger. Tinte darauf: 12,5:1 hell, 11:1 dunkel.
    static let tagPaper = adaptive(light: 0xFFFCF3, dark: 0xF3EDDD)
    static let tagInk = Color(uiColor: UIColor(hex: 0x16382A))
    static let tagInkSecondary = Color(uiColor: UIColor(hex: 0x4A5B50))

    private static func adaptive(
        light: UInt32,
        dark: UInt32,
        lightHighContrast: UInt32? = nil,
        darkHighContrast: UInt32? = nil
    ) -> Color {
        Color(uiColor: UIColor { traits in
            let highContrast = traits.accessibilityContrast == .high
            return if traits.userInterfaceStyle == .dark {
                UIColor(hex: highContrast ? darkHighContrast ?? dark : dark)
            } else {
                UIColor(hex: highContrast ? lightHighContrast ?? light : light)
            }
        })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// „1 present“, „4 presents“. Ein- und Mehrzahl stehen in den Localizable.stringsdict.
func giftCount(_ count: Int) -> String {
    String(localized: "\(count) presents")
}
