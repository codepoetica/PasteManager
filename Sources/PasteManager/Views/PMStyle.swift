import SwiftUI

/// Shared 8 pt-grid metrics and surface styles for the redesigned views.
enum PM {
    static let padS: CGFloat = 8
    static let padM: CGFloat = 12
    static let padL: CGFloat = 16
    static let rowIcon: CGFloat = 30
    static let previewBarHeight: CGFloat = 160
}

/// Subtle adaptive card surface (fill + hairline stroke), dark/light aware.
struct PMCard: ViewModifier {
    var cornerRadius: CGFloat = 10

    func body(content: Content) -> some View {
        content
            .background(Color.primary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.primary.opacity(0.09))
            )
    }
}

extension View {
    func pmCard(cornerRadius: CGFloat = 10) -> some View {
        modifier(PMCard(cornerRadius: cornerRadius))
    }
}

/// Caption-sized pill badge for entry type (文本 / RTF / 图片).
struct PMBadgeLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
            .foregroundStyle(.secondary)
    }
}
