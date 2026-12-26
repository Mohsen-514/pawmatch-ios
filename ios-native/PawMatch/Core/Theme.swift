import SwiftUI

/// PawMatch design tokens (same as the other app): white, ink black, honey yellow.
enum Theme {
    static let bg = Color.white
    static let soft = Color(hex: 0xF5F5F3)
    static let ink = Color(hex: 0x141414)
    static let muted = Color(hex: 0x6E6E73)
    static let line = Color(hex: 0xECECEA)
    static let honey = Color(hex: 0xFFC82C)
    static let honeySoft = Color(hex: 0xFFF6D6)
    static let like = Color(hex: 0xF0A43A)
    static let ok = Color(hex: 0x1FA971)
    static let no = Color(hex: 0xE5484D)
    static let cream = Color(hex: 0xFFF4E2)

    static let radius: CGFloat = 18
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}
