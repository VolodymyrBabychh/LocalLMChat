import SwiftUI

public struct ChatHeaderBar: View {
    private let selectedModelTitle: String
    private let status: String
    private let errorMessage: String?
    private let isBusy: Bool
    private let isHistoryPresented: Bool
    private let isModelPickerPresented: Bool
    private let onToggleHistory: () -> Void
    private let onToggleModelPicker: () -> Void
    private let onCancel: () -> Void

    public init(
        selectedModelTitle: String,
        status: String,
        errorMessage: String?,
        isBusy: Bool,
        isHistoryPresented: Bool,
        isModelPickerPresented: Bool,
        onToggleHistory: @escaping () -> Void,
        onToggleModelPicker: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.selectedModelTitle = selectedModelTitle
        self.status = status
        self.errorMessage = errorMessage
        self.isBusy = isBusy
        self.isHistoryPresented = isHistoryPresented
        self.isModelPickerPresented = isModelPickerPresented
        self.onToggleHistory = onToggleHistory
        self.onToggleModelPicker = onToggleModelPicker
        self.onCancel = onCancel
    }

    public var body: some View {
        HStack(spacing: 16) {
            Button(action: onToggleHistory) {
                HStack(spacing: 8) {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Chats")
                        .font(ChatTypography.button)
                }
                .foregroundStyle(ChatColorPalette.primaryText)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(isHistoryPresented ? ChatColorPalette.drawerSelectedBackground : ChatColorPalette.surface)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .stroke(
                            isHistoryPresented ? ChatColorPalette.accent.opacity(0.24) : ChatColorPalette.border,
                            lineWidth: 1
                        )
                }
            }
            .buttonStyle(.plain)

            Button(action: onToggleModelPicker) {
                HStack(spacing: 8) {
                    Image(systemName: "cpu")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Models")
                        .font(ChatTypography.button)
                }
                .foregroundStyle(ChatColorPalette.primaryText)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(isModelPickerPresented ? ChatColorPalette.drawerSelectedBackground : ChatColorPalette.surface)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .stroke(
                            isModelPickerPresented ? ChatColorPalette.accent.opacity(0.24) : ChatColorPalette.border,
                            lineWidth: 1
                        )
                }
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                Circle()
                    .fill(ChatColorPalette.accent)
                    .frame(width: 34, height: 34)
                    .overlay {
                        Image(systemName: "sparkles")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text("LocalLMChat")
                        .font(ChatTypography.sectionTitle)
                        .foregroundStyle(ChatColorPalette.primaryText)
                    Text("Active model: \(selectedModelTitle)")
                        .font(ChatTypography.caption)
                        .foregroundStyle(ChatColorPalette.secondaryText)
                        .lineLimit(1)
                }
            }

            Spacer()

            HStack(spacing: 10) {
                ChatStatusChip(
                    title: errorMessage ?? status,
                    backgroundColor: errorMessage == nil
                        ? ChatColorPalette.statusBackground
                        : ChatColorPalette.errorBackground,
                    foregroundColor: errorMessage == nil
                        ? ChatColorPalette.success
                        : ChatColorPalette.error
                )

                if isBusy {
                    ChatActionButton(
                        "Cancel",
                        systemImage: "stop.fill",
                        style: .subtle,
                        action: onCancel
                    )
                }
            }
        }
    }
}

private struct ChatStatusChip: View {
    let title: String
    let backgroundColor: Color
    let foregroundColor: Color

    var body: some View {
        Text(title)
            .font(ChatTypography.caption)
            .foregroundStyle(foregroundColor)
            .lineLimit(1)
            .padding(.vertical, 9)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: 999, style: .continuous)
                    .fill(backgroundColor)
            )
    }
}
