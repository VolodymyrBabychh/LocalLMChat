import SwiftUI

public struct ChatMessageRow: View {
    private let message: ChatMessageItem

    public init(message: ChatMessageItem) {
        self.message = message
    }

    public var body: some View {
        Group {
            switch message.role {
            case .assistant:
                assistantRow
            case .user:
                userRow
            }
        }
    }

    private var assistantRow: some View {
        HStack(alignment: .top, spacing: 14) {
            Circle()
                .fill(ChatColorPalette.accent)
                .frame(width: 30, height: 30)
                .overlay {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ChatColorPalette.assistantBadge)
                }

            Text(message.text.isEmpty ? "…" : message.text)
                .font(ChatTypography.body)
                .foregroundStyle(ChatColorPalette.primaryText)
                .textSelection(.enabled)
                .frame(maxWidth: 620, alignment: .leading)

            Spacer(minLength: 0)
        }
    }

    private var userRow: some View {
        HStack {
            Spacer(minLength: 80)

            Text(message.text.isEmpty ? "…" : message.text)
                .font(ChatTypography.body)
                .foregroundStyle(ChatColorPalette.primaryText)
                .textSelection(.enabled)
                .frame(maxWidth: 560, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(ChatColorPalette.userBubble)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(ChatColorPalette.border, lineWidth: 1)
                }
        }
    }
}
