import SwiftUI

public struct ChatWorkspaceView: View {
    private let historyItems: [ChatHistoryItem]
    private let modelOptions: [ChatModelOptionItem]
    private let messages: [ChatMessageItem]
    @Binding private var draft: String
    private let selectedModelTitle: String
    private let isSelectedModelReady: Bool
    private let status: String
    private let errorMessage: String?
    private let isBusy: Bool
    private let canSend: Bool
    private let isHistoryPresented: Bool
    private let isModelPickerPresented: Bool
    private let onToggleHistory: () -> Void
    private let onToggleModelPicker: () -> Void
    private let onSelectHistory: (UUID) -> Void
    private let onSelectModel: (String) -> Void
    private let onDeleteModel: (String) -> Void
    private let onAdjustModelSetting: (String, String, Double) -> Void
    private let onNewChat: () -> Void
    private let onCancel: () -> Void
    private let onSend: () -> Void

    public init(
        historyItems: [ChatHistoryItem],
        modelOptions: [ChatModelOptionItem],
        messages: [ChatMessageItem],
        draft: Binding<String>,
        selectedModelTitle: String,
        isSelectedModelReady: Bool = true,
        status: String,
        errorMessage: String?,
        isBusy: Bool,
        canSend: Bool,
        isHistoryPresented: Bool,
        isModelPickerPresented: Bool,
        onToggleHistory: @escaping () -> Void,
        onToggleModelPicker: @escaping () -> Void,
        onSelectHistory: @escaping (UUID) -> Void,
        onSelectModel: @escaping (String) -> Void,
        onDeleteModel: @escaping (String) -> Void,
        onAdjustModelSetting: @escaping (String, String, Double) -> Void,
        onNewChat: @escaping () -> Void,
        onCancel: @escaping () -> Void,
        onSend: @escaping () -> Void
    ) {
        self.historyItems = historyItems
        self.modelOptions = modelOptions
        self.messages = messages
        _draft = draft
        self.selectedModelTitle = selectedModelTitle
        self.isSelectedModelReady = isSelectedModelReady
        self.status = status
        self.errorMessage = errorMessage
        self.isBusy = isBusy
        self.canSend = canSend
        self.isHistoryPresented = isHistoryPresented
        self.isModelPickerPresented = isModelPickerPresented
        self.onToggleHistory = onToggleHistory
        self.onToggleModelPicker = onToggleModelPicker
        self.onSelectHistory = onSelectHistory
        self.onSelectModel = onSelectModel
        self.onDeleteModel = onDeleteModel
        self.onAdjustModelSetting = onAdjustModelSetting
        self.onNewChat = onNewChat
        self.onCancel = onCancel
        self.onSend = onSend
    }

    public var body: some View {
        ZStack {
            VStack(spacing: 0) {
                ChatHeaderBar(
                    selectedModelTitle: selectedModelTitle,
                    status: status,
                    errorMessage: errorMessage,
                    isBusy: isBusy,
                    isHistoryPresented: isHistoryPresented,
                    isModelPickerPresented: isModelPickerPresented,
                    onToggleHistory: onToggleHistory,
                    onToggleModelPicker: onToggleModelPicker,
                    onCancel: onCancel
                )
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .background(ChatColorPalette.topBarBackground)

                Rectangle()
                    .fill(ChatColorPalette.hairline)
                    .frame(height: 1)

                ChatConversationBody(
                    messages: messages,
                    isSelectedModelReady: isSelectedModelReady
                )
                    .background(ChatColorPalette.conversationBackground)

                ChatComposerDock(
                    draft: $draft,
                    canSend: canSend,
                    onSend: onSend
                )
                .frame(maxWidth: 820)
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 20)
                .background(ChatColorPalette.windowBackground)
            }
            .background(ChatColorPalette.windowBackground)

            if isHistoryPresented {
                ChatOverlayScrim(onDismiss: onToggleHistory)

                ChatHistoryDrawer(
                    items: historyItems,
                    onNewChat: onNewChat,
                    onSelectHistory: onSelectHistory
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .padding(.leading, 16)
                .padding(.vertical, 16)
                .transition(.move(edge: .leading).combined(with: .opacity))
            }

            if isModelPickerPresented {
                ChatOverlayScrim(onDismiss: onToggleModelPicker)

                ChatModelPickerPanel(
                    items: modelOptions,
                    onSelectModel: onSelectModel,
                    onDeleteModel: onDeleteModel,
                    onAdjustModelSetting: onAdjustModelSetting
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.top, 84)
                .padding(.trailing, 24)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.92), value: isHistoryPresented)
        .animation(.spring(response: 0.28, dampingFraction: 0.92), value: isModelPickerPresented)
        .background(ChatColorPalette.windowBackground)
    }
}

private struct ChatConversationBody: View {
    let messages: [ChatMessageItem]
    let isSelectedModelReady: Bool

    var body: some View {
        ScrollView {
            if messages.isEmpty {
                VStack {
                    Spacer(minLength: 86)
                    ChatEmptyStateView(isSelectedModelReady: isSelectedModelReady)
                    Spacer(minLength: 120)
                }
                .frame(maxWidth: .infinity)
            } else {
                LazyVStack(alignment: .leading, spacing: 28) {
                    ForEach(messages) { message in
                        ChatMessageRow(message: message)
                    }
                }
                .frame(maxWidth: 760, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 32)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct ChatOverlayScrim: View {
    let onDismiss: () -> Void

    var body: some View {
        ChatColorPalette.drawerScrim
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture(perform: onDismiss)
    }
}
