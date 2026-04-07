import SwiftUI

public struct ChatEmptyStateView: View {
    private let isSelectedModelReady: Bool

    public init(isSelectedModelReady: Bool = true) {
        self.isSelectedModelReady = isSelectedModelReady
    }

    public var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 14) {
                Circle()
                    .fill(ChatColorPalette.accent)
                    .frame(width: 58, height: 58)
                    .overlay {
                        Image(systemName: "sparkles")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                Text(isSelectedModelReady ? "How can I help you today?" : "Download a model to get started")
                    .font(ChatTypography.title)
                    .foregroundStyle(ChatColorPalette.primaryText)

                Text(
                    isSelectedModelReady
                    ? "Your local model is ready in this window. Start a chat below, reopen a previous conversation, or switch models from the header."
                    : "Open Models in the header, download the selected local model, and then start chatting here."
                )
                    .font(ChatTypography.subtitle)
                    .foregroundStyle(ChatColorPalette.secondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 520)
            }
        }
        .frame(maxWidth: 860)
        .padding(.horizontal, 24)
    }
}

#Preview {
    ChatEmptyStateView()
}
