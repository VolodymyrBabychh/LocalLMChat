import Foundation
import MLX
import MLXLLM
import MLXLMCommon
import MLXLMTokenizers

public actor LocalLLMClient {
    public struct ConversationTurn: Sendable, Equatable {
        public enum Role: Sendable {
            case user
            case assistant
            case system
        }
        
        public let role: Role
        public let content: String
        
        public init(role: Role, content: String) {
            self.role = role
            self.content = content
        }
    }
    
    enum ModelState {
        case idle
        case loading(Task<Void, Error>)
        case loaded(ModelContainer)
    }
    
    enum GenerationAccessResult {
        case granted
        case cancelled
    }
    
    enum ModelAccessError: LocalizedError {
        case modelUnavailable
        
        var errorDescription: String? {
            "The model is unavailable. Try loading it again."
        }
    }
    
    private let configuration: LocalLLMConfiguration
    private let promptPreparer: PromptPreparer
    private var modelState: ModelState = .idle
    private var isGenerating = false
    private var generationQueue: [UUID] = []
    private var generationContinuations: [UUID: CheckedContinuation<GenerationAccessResult, Never>] = [:]
    
    public init(configuration: LocalLLMConfiguration) {
        self.configuration = configuration
        self.promptPreparer = PromptPreparer(configuration: configuration)
    }
    
    public init(
        modelDirectory: String,
        systemPrompt: String = LocalLLMConfiguration.defaultSystemPrompt,
        temperature: Double = 0.5,
        maxTokens: Int? = nil,
        maxKVSize: Int? = nil,
        kvBits: Int? = nil,
        kvGroupSize: Int = 64,
        quantizedKVStart: Int = 0,
        topP: Double = 1,
        topK: Int = 0,
        prefillStepSize: Int = 512
    ) {
        self.init(
            configuration: LocalLLMConfiguration(
                modelDirectory: modelDirectory,
                systemPrompt: systemPrompt,
                temperature: temperature,
                maxTokens: maxTokens,
                maxKVSize: maxKVSize,
                kvBits: kvBits,
                kvGroupSize: kvGroupSize,
                quantizedKVStart: quantizedKVStart,
                topP: topP,
                topK: topK,
                prefillStepSize: prefillStepSize
            )
        )
    }
    
    public init(
        modelDirectory: URL,
        systemPrompt: String = LocalLLMConfiguration.defaultSystemPrompt,
        temperature: Double = 0.5,
        maxTokens: Int? = nil,
        maxKVSize: Int? = nil,
        kvBits: Int? = nil,
        kvGroupSize: Int = 64,
        quantizedKVStart: Int = 0,
        topP: Double = 1,
        topK: Int = 0,
        prefillStepSize: Int = 512
    ) {
        self.init(
            configuration: LocalLLMConfiguration(
                modelDirectory: modelDirectory.path(),
                systemPrompt: systemPrompt,
                temperature: temperature,
                maxTokens: maxTokens,
                maxKVSize: maxKVSize,
                kvBits: kvBits,
                kvGroupSize: kvGroupSize,
                quantizedKVStart: quantizedKVStart,
                topP: topP,
                topK: topK,
                prefillStepSize: prefillStepSize
            )
        )
    }
    
    public func warmUp() async throws {
        try await ensureModelLoaded()
    }
    
    public func unload() {
        if case .loading(let task) = modelState {
            task.cancel()
        }
        
        modelState = .idle
        isGenerating = false
        
        for requestID in generationQueue {
            generationContinuations.removeValue(forKey: requestID)?.resume(returning: .cancelled)
        }
        
        generationQueue.removeAll()
        generationContinuations.removeAll()
        Memory.clearCache()
    }
    
    public func response(
        for prompt: String,
        conversationHistory: [ConversationTurn] = [],
        generationOptions: LocalLLMGenerationOptions? = nil
    ) async throws -> String {
        let preparedPrompt = try promptPreparer.prepareUserPrompt(prompt)
        return try await generateResponse(
            to: preparedPrompt,
            conversationHistory: conversationHistory,
            generationOptions: generationOptions ?? configuration.generationOptions,
            onChunk: nil
        )
    }
    
    public func responseStream(
        to prompt: String,
        conversationHistory: [ConversationTurn] = [],
        generationOptions: LocalLLMGenerationOptions? = nil
    ) throws -> AsyncThrowingStream<String, Error> {
        let preparedPrompt = try promptPreparer.prepareUserPrompt(prompt)
        let resolvedGenerationOptions = generationOptions ?? configuration.generationOptions
        
        return AsyncThrowingStream { continuation in
            let generationTask = Task {
                do {
                    _ = try await self.generateResponse(
                        to: preparedPrompt,
                        conversationHistory: conversationHistory,
                        generationOptions: resolvedGenerationOptions
                    ) { chunk in
                        continuation.yield(chunk)
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            
            continuation.onTermination = { _ in
                generationTask.cancel()
            }
        }
    }
    
    private func generateResponse(
        to prompt: String,
        conversationHistory: [ConversationTurn],
        generationOptions: LocalLLMGenerationOptions,
        onChunk: (@Sendable (String) -> Void)?
    ) async throws -> String {
        try await ensureModelLoaded()
        try await acquireGenerationAccess()
        defer { releaseGenerationAccess() }
        
        let model = try loadedModel()
        let conversation = conversation(for: prompt, history: conversationHistory)
        let userInput = Self.makeUserInput(from: conversation)
        let preparedInput = try await model.prepare(input: userInput)
        let generation = try await model.generate(
            input: preparedInput,
            parameters: generationParameters(generationOptions)
        )
        
        var response = ""
        
        for await event in generation {
            try Task.checkCancellation()
            
            guard case .chunk(let chunk) = event else {
                continue
            }
            
            response += chunk
            onChunk?(chunk)
        }
        
        return response
    }
    
    private func ensureModelLoaded() async throws {
        switch modelState {
        case .idle:
            let task = Task {
                do {
                    let model = try await Self.makeModel(
                        configuration: configuration,
                        promptPreparer: promptPreparer
                    )
                    modelState = .loaded(model)
                } catch {
                    modelState = .idle
                    throw error
                }
            }
            
            modelState = .loading(task)
            try await task.value
            
        case .loading(let task):
            try await task.value
            
        case .loaded:
            return
        }
    }
    
    private func loadedModel() throws -> ModelContainer {
        guard case .loaded(let model) = modelState else {
            throw ModelAccessError.modelUnavailable
        }
        
        return model
    }
    
    private func conversation(
        for prompt: String,
        history: [ConversationTurn]
    ) -> [ConversationTurn] {
        baseConversation() + history + [.init(role: .user, content: prompt)]
    }
    
    private func baseConversation() -> [ConversationTurn] {
        let instructions = promptPreparer.preparedInstructions()
        guard !instructions.isEmpty else {
            return []
        }
        
        return [.init(role: .system, content: instructions)]
    }
    
    private func generationParameters(_ options: LocalLLMGenerationOptions) -> GenerateParameters {
        GenerateParameters(
            maxTokens: options.maxTokens,
            maxKVSize: options.maxKVSize,
            kvBits: options.kvBits,
            kvGroupSize: options.kvGroupSize,
            quantizedKVStart: options.quantizedKVStart,
            temperature: Float(options.temperature),
            topP: Float(options.topP),
            topK: options.topK,
            prefillStepSize: options.prefillStepSize
        )
    }
    
    private func acquireGenerationAccess() async throws {
        try Task.checkCancellation()
        
        guard !isGenerating else {
            let requestID = UUID()
            let waitResult = await withTaskCancellationHandler(
                operation: {
                    await withCheckedContinuation { continuation in
                        generationQueue.append(requestID)
                        generationContinuations[requestID] = continuation
                    }
                },
                onCancel: {
                    Task {
                        await self.cancelQueuedGeneration(requestID)
                    }
                }
            )
            
            switch waitResult {
            case .granted:
                if Task.isCancelled {
                    releaseGenerationAccess()
                    throw CancellationError()
                }
                
            case .cancelled:
                throw CancellationError()
            }
            
            return
        }
        
        isGenerating = true
        if Task.isCancelled {
            releaseGenerationAccess()
            throw CancellationError()
        }
    }
    
    private func releaseGenerationAccess() {
        while let requestID = generationQueue.first {
            generationQueue.removeFirst()
            
            guard let continuation = generationContinuations.removeValue(forKey: requestID) else {
                continue
            }
            
            continuation.resume(returning: .granted)
            return
        }
        
        isGenerating = false
    }
    
    private func cancelQueuedGeneration(_ requestID: UUID) {
        guard let continuation = generationContinuations.removeValue(forKey: requestID) else {
            return
        }
        
        generationQueue.removeAll { $0 == requestID }
        continuation.resume(returning: .cancelled)
    }
    
    private static func makeModel(
        configuration: LocalLLMConfiguration,
        promptPreparer: PromptPreparer
    ) async throws -> ModelContainer {
        let modelDirectory = try promptPreparer.validateModelDirectory()
        return try await loadModelContainer(
            from: modelDirectory,
            using: TokenizersLoader()
        )
    }
    
    nonisolated private static func makeUserInput(from conversation: [ConversationTurn]) -> UserInput {
        UserInput(chat: conversation.map { turn in
            switch turn.role {
            case .user:
                    .user(turn.content)
            case .assistant:
                    .assistant(turn.content)
            case .system:
                    .system(turn.content)
            }
        })
    }
}
