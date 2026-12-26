import SwiftUI

enum Theme {
    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 6
        static let md: CGFloat = 8
        static let lg: CGFloat = 10
        static let xl: CGFloat = 12
    }
    enum Radius {
        static let window: CGFloat = 20
        static let thumbnail: CGFloat = 6
        static let card: CGFloat = 10
        static let keyCap: CGFloat = 6
    }
    enum Size {
        static let hudBottomMargin: CGFloat = 120
    }
    enum Typography {
        static let bar = Font.callout.weight(.medium)
    }
    enum Colors {
        static let selection = adaptive(dark: .white.opacity(0.10), light: .black.opacity(0.08))
        static let border = adaptive(dark: .white.opacity(0.20), light: .black.opacity(0.18))
        static let textSecondary = adaptive(dark: .white.opacity(0.60), light: .black.opacity(0.62))
        static let cardFill = adaptive(dark: .white.opacity(0.05), light: .black.opacity(0.035))
        static let cardStroke = adaptive(dark: .white.opacity(0.10), light: .black.opacity(0.10))
        static let screenshotSelectionBorder = adaptive(
            dark: Color(white: 0.72), light: Color(white: 0.42))
        static let screenshotHitSurface = adaptive(
            dark: .black.opacity(1.0 / 255.0), light: .black.opacity(1.0 / 255.0))
        static let screenshotSelectionOverlay = adaptive(
            dark: .white.opacity(0.05), light: .black.opacity(0.05))
        static let screenshotSizeLabelBackground = adaptive(
            dark: .black.opacity(0.65), light: .black.opacity(0.65))
        static let screenshotSizeLabelText = adaptive(dark: .white, light: .white)
        static let screenshotCursorBody = adaptive(dark: .black, light: .black)
        static let screenshotCursorGlyph = adaptive(dark: .white, light: .white)
        private static func adaptive(dark: Color, light: Color) -> Color {
            Color(nsColor: NSColor(name: nil) { NSColor($0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light) })
        }
    }
}
