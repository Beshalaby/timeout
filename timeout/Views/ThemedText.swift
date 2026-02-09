import SwiftUI

enum ThemedTextType {
    case `default`
    case defaultSemiBold
    case title
    case subtitle
    case link
}

struct ThemedText: View {
    var text: String
    var type: ThemedTextType = .default
    
    // Environment color scheme to detect light/dark mode
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        Text(text)
            .font(fontForType(type))
            .foregroundColor(colorForType(type))
    }
    
    private func fontForType(_ type: ThemedTextType) -> Font {
        switch type {
        case .default:
            return .system(size: 16)
        case .defaultSemiBold:
            return .system(size: 16, weight: .semibold)
        case .title:
            return .system(size: 32, weight: .bold)
        case .subtitle:
            return .system(size: 20, weight: .bold)
        case .link:
            return .system(size: 16)
        }
    }
    
    private func colorForType(_ type: ThemedTextType) -> Color {
        switch type {
        case .link:
            return AppTheme.Colors.tint
        default:
            // Dynamic text color based on scheme
            return colorScheme == .dark ? AppTheme.Colors.darkText : AppTheme.Colors.lightText
        }
    }
}
