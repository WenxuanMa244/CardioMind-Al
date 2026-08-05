import SwiftUI

struct CardioTheme {
    static let primaryColor = Color(red: 0.10, green: 0.33, blue: 0.66)
    static let secondaryColor = Color(red: 0.40, green: 0.68, blue: 0.85)
    static let accentColor = Color(red: 0.95, green: 0.35, blue: 0.45)
    static let backgroundColor = Color(red: 0.96, green: 0.97, blue: 0.98)
    static let cardBackground = Color.white
    static let textPrimary = Color(red: 0.12, green: 0.14, blue: 0.18)
    static let textSecondary = Color(red: 0.45, green: 0.48, blue: 0.55)
    static let successColor = Color(red: 0.15, green: 0.72, blue: 0.38)
    static let warningColor = Color(red: 0.98, green: 0.75, blue: 0.18)
    static let dangerColor = Color(red: 0.90, green: 0.25, blue: 0.28)
    
    static let cardCornerRadius: CGFloat = 16
    static let smallCornerRadius: CGFloat = 8
    static let standardPadding: CGFloat = 16
    static let smallPadding: CGFloat = 8
    static let largePadding: CGFloat = 24
    
    static let fontTitle: Font = .system(size: 22, weight: .bold, design: .rounded)
    static let fontHeadline: Font = .system(size: 18, weight: .semibold, design: .rounded)
    static let fontBody: Font = .system(size: 16, weight: .regular)
    static let fontCaption: Font = .system(size: 13, weight: .regular)
    static let fontLargeTitle: Font = .system(size: 34, weight: .bold, design: .rounded)
}
