import Foundation
import LocalLLMKit
import LocalLLMModelDownloader
import LocalLMChatUI
import Observation

@MainActor
@Observable
final class ChatWindowModel {
    private enum ModelSettingID {
        static let temperature = "temperature"
        static let maxTokens = "maxTokens"
        static let maxKVSize = "maxKVSize"
    }
    
    private struct ConversationState: Identifiable {
        let id: UUID
        var title: String
        var modelID: LocalModelID
        var messages: [ChatMessageItem]
        var updatedAt: Date
    }
    
    var draft = ""
    var status: String
    var errorMessage: String?
    var isLoadingModel = false
    var isResponding = false
    var isHistoryMenuPresented = false
    var isModelPickerPresented = false
    
    private var configuration: LocalLLMConfiguration
    private var conversations: [ConversationState]
    private var selectedConversationID: UUID
    private var downloadingModelID: LocalModelID?
    private var downloadProgress: LocalModelDownloadProgress?
    private var qwenGenerationOptions = ChatWindowModel.defaultQwenGenerationOptions
    
    @ObservationIgnored
    private var loadedConfiguration: LocalLLMConfiguration?
    
    @ObservationIgnored
    private var client: LocalLLMClient?
    
    @ObservationIgnored
    private var clientConfiguration: LocalLLMConfiguration?
    
    @ObservationIgnored
    private var responseTask: Task<Void, Never>?
    
    @ObservationIgnored
    private var downloadTask: Task<Void, Never>?
    
    @ObservationIgnored
    private var didAttemptInitialWarmUp = false
    
    @ObservationIgnored
    private var didAttemptAutoResume = false
    
    @ObservationIgnored
    private let modelDownloader = LocalModelDownloadService()
    
    init() {
        let initialModelID = LocalModelCatalog.initialModelID()
        let initialModel = LocalModelCatalog.descriptor(for: initialModelID)
        let initialConversation = ConversationState(
            id: UUID(),
            title: "New chat",
            modelID: initialModelID,
            messages: [],
            updatedAt: .now
        )
        
        conversations = [initialConversation]
        selectedConversationID = initialConversation.id
        configuration = Self.configuration(for: initialModelID)
        
        if LocalModelCatalog.isModelDownloaded(initialModelID) {
            status = "Found \(initialModel.title). Loading it automatically..."
        } else {
            status = "No downloaded model found. Download one from Models or run make download-model."
        }
    }
    
    var messages: [ChatMessageItem] {
        currentConversation?.messages ?? []
    }
    
    var historyItems: [ChatHistoryItem] {
        conversations
            .sorted(by: { $0.updatedAt > $1.updatedAt })
            .map { conversation in
                let descriptor = LocalModelCatalog.descriptor(for: conversation.modelID)
                return ChatHistoryItem(
                    id: conversation.id,
                    title: conversation.title,
                    subtitle: "\(descriptor.title) - \(Self.previewText(for: conversation))",
                    isSelected: conversation.id == selectedConversationID
                )
            }
    }
    
    var modelOptions: [ChatModelOptionItem] {
        LocalModelCatalog.models.map { descriptor in
            let isSelected = descriptor.id == activeModelDescriptor.id
            let isDownloaded = isModelDownloaded(descriptor.id)
            let isLoaded = isModelLoaded(descriptor.id)
            let isDownloading = downloadingModelID == descriptor.id
            
            let badgeTitle: String
            let actionTitle: String
            let secondaryActionTitle: String?
            let isActionEnabled: Bool
            let isSecondaryActionEnabled: Bool
            let progressValue: Double?
            let progressLabel: String?
            
            if isDownloading {
                badgeTitle = downloadBadgeTitle(for: descriptor)
                actionTitle = "Downloading"
                secondaryActionTitle = nil
                isActionEnabled = false
                isSecondaryActionEnabled = false
                progressValue = downloadProgressValue(for: descriptor)
                progressLabel = downloadProgressLabel(for: descriptor)
            } else if isSelected && isLoaded {
                badgeTitle = "Loaded"
                actionTitle = "Unload"
                secondaryActionTitle = "Delete"
                isActionEnabled = !isBusy
                isSecondaryActionEnabled = !isBusy
                progressValue = nil
                progressLabel = nil
            } else if isSelected && isDownloaded {
                badgeTitle = "Ready"
                actionTitle = "Load"
                secondaryActionTitle = "Delete"
                isActionEnabled = !isBusy
                isSecondaryActionEnabled = !isBusy
                progressValue = nil
                progressLabel = nil
            } else if isDownloaded {
                badgeTitle = "Installed"
                actionTitle = "Use"
                secondaryActionTitle = "Delete"
                isActionEnabled = !isBusy
                isSecondaryActionEnabled = !isBusy
                progressValue = nil
                progressLabel = nil
            } else {
                badgeTitle = "Not downloaded"
                actionTitle = "Download"
                secondaryActionTitle = nil
                isActionEnabled = !isBusy && downloadingModelID == nil
                isSecondaryActionEnabled = false
                progressValue = nil
                progressLabel = nil
            }
            
            return ChatModelOptionItem(
                id: descriptor.id.rawValue,
                title: descriptor.title,
                subtitle: descriptor.subtitle,
                badgeTitle: badgeTitle,
                actionTitle: actionTitle,
                secondaryActionTitle: secondaryActionTitle,
                isSelected: isSelected,
                isActionEnabled: isActionEnabled,
                isSecondaryActionEnabled: isSecondaryActionEnabled,
                downloadProgress: progressValue,
                downloadProgressLabel: progressLabel,
                tuningItems: descriptor.id == .qwen3CoderNext ? qwenTuningItems() : []
            )
        }
    }
    
    var selectedModelTitle: String {
        activeModelDescriptor.title
    }
    
    var isSelectedModelReady: Bool {
        isModelDownloaded(activeModelDescriptor.id)
    }
    
    var canSend: Bool {
        isModelDownloaded(activeModelDescriptor.id)
        && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        && !isBusy
    }
    
    var isBusy: Bool {
        isLoadingModel || isResponding
    }
    
    private var currentConversation: ConversationState? {
        guard let index = conversations.firstIndex(where: { $0.id == selectedConversationID }) else {
            return conversations.first
        }
        
        return conversations[index]
    }
    
    private var activeModelDescriptor: LocalModelDescriptor {
        LocalModelCatalog.descriptor(for: currentConversation?.modelID ?? .llama32_1b)
    }
    
    func warmUp() {
        let activeModel = activeModelDescriptor
        guard isModelDownloaded(activeModel.id) else {
            loadedConfiguration = nil
            errorMessage = nil
            isLoadingModel = false
            status = "\(activeModel.title) is not downloaded yet. Open Models to download it."
            return
        }
        
        let configuration = Self.configuration(for: activeModel.id)
        self.configuration = configuration
        
        let client = client(for: configuration)
        
        errorMessage = nil
        isLoadingModel = true
        status = "Loading \(activeModel.title)..."
        responseTask?.cancel()
        
        responseTask = Task {
            do {
                try await client.warmUp()
                //await MainActor.run {
                    self.loadedConfiguration = configuration
                    self.isLoadingModel = false
                    self.responseTask = nil
                    self.status = "\(activeModel.title) is ready."
                //}
            } catch is CancellationError {
                //await MainActor.run {
                    self.isLoadingModel = false
                    self.responseTask = nil
                    self.status = "Model loading cancelled."
                //}
            } catch {
                //await MainActor.run {
                    self.isLoadingModel = false
                    self.responseTask = nil
                    self.errorMessage = error.localizedDescription
                    self.status = "Model loading failed."
                //}
            }
        }
    }
    
    func send() {
        let prompt = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty else { return }
        guard let conversation = currentConversation else { return }
        
        let activeModel = LocalModelCatalog.descriptor(for: conversation.modelID)
        guard isModelDownloaded(activeModel.id) else {
            status = "\(activeModel.title) is not downloaded yet. Open Models to download it."
            return
        }
        
        let configuration = Self.configuration(for: activeModel.id)
        self.configuration = configuration
        
        let client = client(for: configuration)
        let assistantMessageID = UUID()
        let history = conversationTurns(for: conversation.id)
        
        errorMessage = nil
        draft = ""
        isResponding = true
        isHistoryMenuPresented = false
        isModelPickerPresented = false
        status = loadedConfiguration == configuration
        ? "Generating response with \(activeModel.title)..."
        : "Loading \(activeModel.title) and generating response..."
        appendConversationTurn(
            conversationID: conversation.id,
            userPrompt: prompt,
            assistantMessageID: assistantMessageID
        )
        responseTask?.cancel()
        
        responseTask = Task {
            do {
                let stream = try await client.responseStream(
                    to: prompt,
                    conversationHistory: history,
                    generationOptions: generationOptions(for: activeModel.id)
                )
                for try await chunk in stream {
                    //await MainActor.run {
                        self.appendAssistantChunk(chunk, to: assistantMessageID, in: conversation.id)
                    //}
                }
                
                //await MainActor.run {
                    self.loadedConfiguration = configuration
                    self.isResponding = false
                    self.responseTask = nil
                    self.status = "Response complete."
                //}
            } catch is CancellationError {
                //await MainActor.run {
                    self.isResponding = false
                    self.responseTask = nil
                    self.removeAssistantMessageIfEmpty(
                        conversationID: conversation.id,
                        messageID: assistantMessageID
                    )
                    self.status = "Generation cancelled."
                //}
            } catch {
                //await MainActor.run {
                    self.isResponding = false
                    self.responseTask = nil
                    self.errorMessage = error.localizedDescription
                    self.status = "Generation failed."
                    self.replaceAssistantMessageIfNeeded(
                        conversationID: conversation.id,
                        messageID: assistantMessageID,
                        fallbackText: "Unable to generate a response."
                    )
                //}
            }
        }
    }
    
    func cancel() {
        responseTask?.cancel()
    }
    
    func toggleHistoryMenu() {
        if isModelPickerPresented {
            isModelPickerPresented = false
        }
        isHistoryMenuPresented.toggle()
    }
    
    func toggleModelPicker() {
        if isHistoryMenuPresented {
            isHistoryMenuPresented = false
        }
        isModelPickerPresented.toggle()
    }
    
    func startNewChat() {
        guard let currentConversation else {
            return
        }
        
        if currentConversation.messages.isEmpty {
            isHistoryMenuPresented = false
            isModelPickerPresented = false
            return
        }
        
        let conversation = ConversationState(
            id: UUID(),
            title: "New chat",
            modelID: currentConversation.modelID,
            messages: [],
            updatedAt: .now
        )
        
        conversations.append(conversation)
        selectedConversationID = conversation.id
        isHistoryMenuPresented = false
        isModelPickerPresented = false
        synchronizeActiveModelForCurrentConversation(warmUpIfNeeded: false)
    }
    
    func selectConversation(_ conversationID: UUID) {
        guard conversations.contains(where: { $0.id == conversationID }) else { return }
        selectedConversationID = conversationID
        isHistoryMenuPresented = false
        isModelPickerPresented = false
        synchronizeActiveModelForCurrentConversation(warmUpIfNeeded: true)
    }
    
    func handleModelAction(_ rawModelID: String) {
        guard let modelID = LocalModelID(rawValue: rawModelID) else { return }
        
        if modelID == activeModelDescriptor.id && isModelLoaded(modelID) {
            unloadSelectedModel()
        } else if isModelDownloaded(modelID) {
            applyModelSelection(modelID, warmUpIfNeeded: true)
        } else {
            downloadModel(modelID)
        }
    }

    func deleteModel(_ rawModelID: String) {
        guard let modelID = LocalModelID(rawValue: rawModelID) else { return }
        guard isModelDownloaded(modelID) else { return }
        guard downloadingModelID != modelID else { return }
        guard !isBusy else { return }

        let descriptor = LocalModelCatalog.descriptor(for: modelID)
        let deletingActiveModel = modelID == activeModelDescriptor.id
        let currentClient = deletingActiveModel ? client : nil

        errorMessage = nil

        if deletingActiveModel {
            responseTask?.cancel()
            responseTask = nil
            isLoadingModel = false
            isResponding = false
            loadedConfiguration = nil
            client = nil
            clientConfiguration = nil
            configuration = Self.configuration(for: modelID)
        }

        status = "Deleting \(descriptor.title)..."

        Task {
            do {
                if deletingActiveModel {
                    await currentClient?.unload()
                }

                try await modelDownloader.delete(modelID)

                //await MainActor.run {
                    self.downloadProgress = nil
                    self.downloadingModelID = nil
                    self.status = "Deleted \(descriptor.title). Download it again when ready."
                //}
            } catch {
                //await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.status = "Model delete failed."
                //}
            }
        }
    }
    
    func updateModelSetting(
        rawModelID: String,
        settingID: String,
        value: Double
    ) {
        guard let modelID = LocalModelID(rawValue: rawModelID) else { return }
        guard modelID == .qwen3CoderNext else { return }
        
        switch settingID {
        case ModelSettingID.temperature:
            qwenGenerationOptions.temperature = value
        case ModelSettingID.maxTokens:
            qwenGenerationOptions.maxTokens = Int(value.rounded())
        case ModelSettingID.maxKVSize:
            qwenGenerationOptions.maxKVSize = Int(value.rounded())
        default:
            return
        }
        
        if activeModelDescriptor.id == .qwen3CoderNext {
            status = "Updated Qwen3-Coder-Next limits for the next response."
        }
    }
    
    func warmUpOnLaunchIfNeeded() {
        guard !didAttemptInitialWarmUp else { return }
        guard isModelDownloaded(activeModelDescriptor.id) else { return }
        guard loadedConfiguration == nil else { return }
        
        didAttemptInitialWarmUp = true
        warmUp()
    }
    
    func resumeInterruptedDownloadsOnLaunchIfNeeded() {
        guard !didAttemptAutoResume else { return }
        guard downloadingModelID == nil else { return }
        
        didAttemptAutoResume = true
        
        guard let modelID = LocalModelCatalog.resumableModelID() else {
            return
        }
        
        downloadModel(
            modelID,
            shouldPresentModelPicker: false,
            launchMode: .automaticResume
        )
    }
    
    private func applyModelSelection(_ modelID: LocalModelID, warmUpIfNeeded: Bool) {
        mutateConversation(id: selectedConversationID) { conversation in
            conversation.modelID = modelID
            conversation.updatedAt = .now
        }
        
        isModelPickerPresented = false
        synchronizeActiveModelForCurrentConversation(warmUpIfNeeded: warmUpIfNeeded)
    }
    
    private func synchronizeActiveModelForCurrentConversation(warmUpIfNeeded: Bool) {
        let activeModel = activeModelDescriptor
        configuration = Self.configuration(for: activeModel.id)
        loadedConfiguration = loadedConfiguration == configuration ? loadedConfiguration : nil
        
        if isModelDownloaded(activeModel.id) {
            status = loadedConfiguration == configuration
            ? "Using \(activeModel.title)."
            : "\(activeModel.title) is ready to load."
            
            if warmUpIfNeeded, loadedConfiguration != configuration, !isBusy {
                warmUp()
            }
        } else {
            status = "\(activeModel.title) is selected. Download it from Models to start chatting."
        }
    }
    
    private enum DownloadLaunchMode {
        case manual
        case automaticResume
    }
    
    private func downloadModel(
        _ modelID: LocalModelID,
        shouldPresentModelPicker: Bool = true,
        launchMode: DownloadLaunchMode = .manual
    ) {
        guard downloadingModelID == nil else { return }
        
        let descriptor = LocalModelCatalog.descriptor(for: modelID)
        downloadingModelID = modelID
        downloadProgress = nil
        errorMessage = nil
        status = launchMode == .automaticResume
        ? "Resuming download of \(descriptor.title)..."
        : "Downloading \(descriptor.title)..."
        
        if shouldPresentModelPicker {
            isModelPickerPresented = true
        }
        
        downloadTask?.cancel()
        downloadTask = Task {
            do {
                let stream = await modelDownloader.download(modelID)
                for try await progress in stream {
                    //await MainActor.run {
                        self.downloadProgress = progress
                        self.status = self.downloadStatusText(
                            for: descriptor,
                            progress: progress,
                            launchMode: launchMode
                        )
                    //}
                }
                
                //await MainActor.run {
                    self.downloadingModelID = nil
                    self.downloadProgress = nil
                    self.downloadTask = nil
                    self.applyModelSelection(modelID, warmUpIfNeeded: true)
                //}
            } catch is CancellationError {
                //await MainActor.run {
                    self.downloadingModelID = nil
                    self.downloadProgress = nil
                    self.downloadTask = nil
                    self.status = "Model download cancelled."
                //}
            } catch {
                //await MainActor.run {
                    self.downloadingModelID = nil
                    self.downloadProgress = nil
                    self.downloadTask = nil
                    self.errorMessage = error.localizedDescription
                    self.status = "Model download failed."
                //}
            }
        }
    }
    
    private func client(for configuration: LocalLLMConfiguration) -> LocalLLMClient {
        if let client, clientConfiguration == configuration {
            return client
        }
        
        let client = LocalLLMClient(configuration: configuration)
        self.client = client
        self.clientConfiguration = configuration
        self.loadedConfiguration = nil
        return client
    }
    
    private func unloadSelectedModel() {
        let activeModel = activeModelDescriptor
        let currentClient = client
        
        responseTask?.cancel()
        responseTask = nil
        isLoadingModel = false
        isResponding = false
        errorMessage = nil
        loadedConfiguration = nil
        client = nil
        clientConfiguration = nil
        configuration = Self.configuration(for: activeModel.id)
        status = "Unloaded \(activeModel.title). Adjust limits and load it again when ready."
        
        Task {
            await currentClient?.unload()
        }
    }
    
    private func appendConversationTurn(
        conversationID: UUID,
        userPrompt: String,
        assistantMessageID: UUID
    ) {
        mutateConversation(id: conversationID) { conversation in
            let isFirstTurn = conversation.messages.isEmpty
            
            conversation.messages.append(.init(role: .user, text: userPrompt))
            conversation.messages.append(.init(id: assistantMessageID, role: .assistant, text: ""))
            conversation.updatedAt = .now
            
            if isFirstTurn {
                conversation.title = Self.makeConversationTitle(from: userPrompt)
            }
        }
    }
    
    private func appendAssistantChunk(_ chunk: String, to messageID: UUID, in conversationID: UUID) {
        mutateConversation(id: conversationID) { conversation in
            guard let index = conversation.messages.firstIndex(where: { $0.id == messageID }) else { return }
            conversation.messages[index].text += chunk
            conversation.updatedAt = .now
        }
    }
    
    private func replaceAssistantMessageIfNeeded(
        conversationID: UUID,
        messageID: UUID,
        fallbackText: String
    ) {
        mutateConversation(id: conversationID) { conversation in
            guard let index = conversation.messages.firstIndex(where: { $0.id == messageID }) else { return }
            guard conversation.messages[index].text.isEmpty else { return }
            conversation.messages[index].text = fallbackText
            conversation.updatedAt = .now
        }
    }
    
    private func removeAssistantMessageIfEmpty(
        conversationID: UUID,
        messageID: UUID
    ) {
        mutateConversation(id: conversationID) { conversation in
            guard let index = conversation.messages.firstIndex(where: { $0.id == messageID }) else { return }
            guard conversation.messages[index].text.isEmpty else { return }
            conversation.messages.remove(at: index)
            conversation.updatedAt = .now
        }
    }
    
    private func mutateConversation(
        id conversationID: UUID,
        mutation: (inout ConversationState) -> Void
    ) {
        guard let index = conversations.firstIndex(where: { $0.id == conversationID }) else { return }
        mutation(&conversations[index])
    }
    
    private func conversationTurns(for conversationID: UUID) -> [LocalLLMClient.ConversationTurn] {
        guard let conversation = conversations.first(where: { $0.id == conversationID }) else {
            return []
        }
        
        return conversation.messages.compactMap { message in
            let text = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                return nil
            }
            
            switch message.role {
            case .user:
                return .init(role: .user, content: text)
            case .assistant:
                return .init(role: .assistant, content: text)
            }
        }
    }
    
    private func isModelDownloaded(_ modelID: LocalModelID) -> Bool {
        LocalModelCatalog.isModelDownloaded(modelID)
    }
    
    private func isModelLoaded(_ modelID: LocalModelID) -> Bool {
        loadedConfiguration == Self.configuration(for: modelID)
    }
    
    private func downloadBadgeTitle(for descriptor: LocalModelDescriptor) -> String {
        guard let fraction = downloadProgressValue(for: descriptor) else {
            return "Downloading"
        }
        
        return "\(Int((fraction * 100).rounded()))%"
    }
    
    private func downloadProgressValue(for descriptor: LocalModelDescriptor) -> Double? {
        guard let fraction = downloadProgress?.fractionCompleted else {
            return nil
        }
        
        guard !isModelDownloaded(descriptor.id) else {
            return fraction
        }
        
        return min(fraction, 0.99)
    }
    
    private func downloadProgressLabel(for descriptor: LocalModelDescriptor) -> String? {
        guard let downloadProgress else {
            return nil
        }
        
        let totalText = formattedBytes(descriptor.downloadSizeBytes)
        guard !totalText.isEmpty else {
            return formattedBytes(downloadProgress.downloadedBytes)
        }
        
        return "\(formattedBytes(downloadProgress.downloadedBytes)) of \(totalText)"
    }
    
    private func downloadStatusText(
        for descriptor: LocalModelDescriptor,
        progress: LocalModelDownloadProgress,
        launchMode: DownloadLaunchMode
    ) -> String {
        let verb = launchMode == .automaticResume ? "Resuming" : "Downloading"
        
        guard let fraction = progress.fractionCompleted else {
            return "\(verb) \(descriptor.title)..."
        }
        
        let adjustedFraction = isModelDownloaded(descriptor.id) ? fraction : min(fraction, 0.99)
        let percent = Int((adjustedFraction * 100).rounded())
        return "\(verb) \(descriptor.title) (\(percent)%)."
    }
    
    private func formattedBytes(_ bytes: Int64?) -> String {
        guard let bytes, bytes > 0 else {
            return ""
        }
        
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
    
    private func qwenTuningItems() -> [ChatModelTuningItem] {
        [
            .init(
                id: ModelSettingID.temperature,
                title: "Creativity",
                value: qwenGenerationOptions.temperature,
                valueText: String(format: "%.2f", qwenGenerationOptions.temperature),
                range: 0...0.8,
                step: 0.05
            ),
            .init(
                id: ModelSettingID.maxTokens,
                title: "Response limit",
                value: Double(qwenGenerationOptions.maxTokens ?? 128),
                valueText: "\(qwenGenerationOptions.maxTokens ?? 128) tokens",
                range: 64...512,
                step: 32
            ),
            .init(
                id: ModelSettingID.maxKVSize,
                title: "Memory window",
                value: Double(qwenGenerationOptions.maxKVSize ?? 1024),
                valueText: "\(qwenGenerationOptions.maxKVSize ?? 1024) tokens",
                range: 512...4096,
                step: 256
            ),
        ]
    }
    
    private func generationOptions(for modelID: LocalModelID) -> LocalLLMGenerationOptions {
        switch modelID {
        case .qwen3CoderNext:
            return qwenGenerationOptions
        case .llama32_1b:
            return Self.defaultGenerationOptions
        }
    }
    
    private static func configuration(for modelID: LocalModelID) -> LocalLLMConfiguration {
        LocalLLMConfiguration(
            modelDirectory: LocalModelCatalog.modelDirectoryURL(for: modelID).path(),
            systemPrompt: systemPrompt(for: modelID)
        )
    }
    
    private static func systemPrompt(for modelID: LocalModelID) -> String {
        switch modelID {
        case .qwen3CoderNext:
            return """
            You are a concise, helpful assistant running entirely on-device.
            Reply directly in plain text.
            Do not emit <think> tags or hidden reasoning.
            Keep casual replies short unless the user asks for detail.
            """
        case .llama32_1b:
            return LocalLLMConfiguration.defaultSystemPrompt
        }
    }
    
    private static func makeConversationTitle(from prompt: String) -> String {
        let normalized = prompt
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !normalized.isEmpty else {
            return "New chat"
        }
        
        let limit = 36
        guard normalized.count > limit else {
            return normalized
        }
        
        let index = normalized.index(normalized.startIndex, offsetBy: limit)
        return normalized[..<index].trimmingCharacters(in: .whitespacesAndNewlines) + "..."
    }
    
    private static func previewText(for conversation: ConversationState) -> String {
        let lastMeaningfulText = conversation.messages
            .reversed()
            .first(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })?
            .text
        
        guard let lastMeaningfulText else {
            return "No messages yet"
        }
        
        return lastMeaningfulText
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private static let defaultGenerationOptions = LocalLLMGenerationOptions()
    
    private static let defaultQwenGenerationOptions = LocalLLMGenerationOptions(
        temperature: 0.15,
        maxTokens: 96,
        maxKVSize: 1024,
        kvBits: 4,
        kvGroupSize: 64,
        quantizedKVStart: 0,
        topP: 0.9,
        topK: 40,
        prefillStepSize: 256
    )
}
