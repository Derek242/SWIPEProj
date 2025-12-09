import SwiftUI

struct SwipeInfoBadge: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .font(.footnote)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

extension View {
    func swipeInfoBadge(color: Color = .blue) -> some View {
        self.modifier(SwipeInfoBadge(color: color))
    }
}
