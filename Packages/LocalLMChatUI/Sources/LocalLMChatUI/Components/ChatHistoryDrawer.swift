import SwiftUI

public struct ChatHistoryDrawer: View {
    private let items: [ChatHistoryItem]
    private let onNewChat: () -> Void
    private let onSelectHistory: (UUID) -> Void

    public init(
        items: [ChatHistoryItem],
        onNewChat: @escaping () -> Void,
        onSelectHistory: @escaping (UUID) -> Void
    ) {
        self.items = items
        self.onNewChat = onNewChat
        self.onSelectHistory = onSelectHistory
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Text("Chats")
                    .font(ChatTypography.sectionTitle)
                    .foregroundStyle(ChatColorPalette.primaryText)

                Spacer()

                ChatActionButton(
                    "New chat",
                    systemImage: "square.and.pencil",
                    style: .subtle,
                    action: onNewChat
                )
            }

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(items) { item in
                        ChatHistoryRow(
                            item: item,
                            action: {
                                onSelectHistory(item.id)
                            }
                        )
                    }
                }
            }
        }
        .padding(16)
        .frame(width: 300)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(ChatColorPalette.surface)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(ChatColorPalette.border, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.08), radius: 24, x: 0, y: 18)
    }
}

private struct ChatHistoryRow: View {
    let item: ChatHistoryItem
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(ChatTypography.button)
                    .foregroundStyle(ChatColorPalette.primaryText)
                    .lineLimit(1)

                Text(item.subtitle)
                    .font(ChatTypography.callout)
                    .foregroundStyle(ChatColorPalette.secondaryText)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        item.isSelected
                            ? ChatColorPalette.drawerSelectedBackground
                            : ChatColorPalette.elevatedSurface
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(
                        item.isSelected ? ChatColorPalette.accent.opacity(0.24) : ChatColorPalette.border,
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }
}
