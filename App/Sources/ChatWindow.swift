import SwiftUI
import LocalLMChatUI

struct ChatWindow: View {
    @Bindable var model: ChatWindowModel
    
    var body: some View {
        ChatWorkspaceView(
            historyItems: model.historyItems,
            modelOptions: model.modelOptions,
            messages: model.messages,
            draft: $model.draft,
            selectedModelTitle: model.selectedModelTitle,
            isSelectedModelReady: model.isSelectedModelReady,
            status: model.status,
            errorMessage: model.errorMessage,
            isBusy: model.isBusy,
            canSend: model.canSend,
            isHistoryPresented: model.isHistoryMenuPresented,
            isModelPickerPresented: model.isModelPickerPresented,
            onToggleHistory: model.toggleHistoryMenu,
            onToggleModelPicker: model.toggleModelPicker,
            onSelectHistory: model.selectConversation,
            onSelectModel: model.handleModelAction,
            onDeleteModel: model.deleteModel,
            onAdjustModelSetting: model.updateModelSetting,
            onNewChat: model.startNewChat,
            onCancel: model.cancel,
            onSend: model.send
        )
        .frame(minWidth: 900, minHeight: 640)
        .background(ChatColorPalette.windowBackground)
    }
}

#Preview {
    ChatWindow(model: ChatWindowModel())
}
