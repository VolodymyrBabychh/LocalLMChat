import SwiftUI

public struct ChatSurfaceCard<Content: View>: View {
    private let padding: CGFloat
    private let content: Content

    public init(
        padding: CGFloat = ChatSpacing.medium,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(ChatColorPalette.surface)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(ChatColorPalette.border, lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.03), radius: 16, x: 0, y: 8)
    }
}
