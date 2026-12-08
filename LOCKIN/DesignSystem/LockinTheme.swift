import SwiftUI
import UIKit

enum LockinTheme {
    // Primary Apple-calibrated accents
    static let mindBlue = Color(red: 10/255, green: 132/255, blue: 255/255)      // #0A84FF
    static let bodyGreen = Color(red: 48/255, green: 209/255, blue: 88/255)      // #30D158
    static let disciplineAmber = Color(red: 255/255, green: 159/255, blue: 10/255) // #FF9F0A
    static let alertRed = Color(red: 255/255, green: 69/255, blue: 58/255)       // #FF453A
    static let calmTeal = Color(red: 100/255, green: 210/255, blue: 255/255)     // #64D2FF

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black : Color(UIColor.systemGroupedBackground)
    }

    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 28/255, green: 28/255, blue: 30/255) : Color.white
    }

    static func elevatedSurface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 44/255, green: 44/255, blue: 46/255) : Color(UIColor.secondarySystemGroupedBackground)
    }

    static func hairline(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }

    static let cornerRadius: CGFloat = 22
    static let smallCornerRadius: CGFloat = 14
}

enum LockinHaptics {
    static func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (10, 132, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: 1
        )
    }
}
