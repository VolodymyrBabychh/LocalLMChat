import Foundation

/// Minimal configuration required to run a local MLX model.
public struct LocalLLMConfiguration: Equatable, Sendable {
    public static let defaultSystemPrompt = "You are a concise, helpful assistant running entirely on-device."
    
    public var modelDirectory: String
    public var systemPrompt: String
    public var temperature: Double
    public var maxTokens: Int?
    public var maxKVSize: Int?
    public var kvBits: Int?
    public var kvGroupSize: Int
    public var quantizedKVStart: Int
    public var topP: Double
    public var topK: Int
    public var prefillStepSize: Int
    
    public init(
        modelDirectory: String,
        systemPrompt: String = Self.defaultSystemPrompt,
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
        self.modelDirectory = modelDirectory
        self.systemPrompt = systemPrompt
        self.temperature = temperature
        self.maxTokens = maxTokens
        self.maxKVSize = maxKVSize
        self.kvBits = kvBits
        self.kvGroupSize = kvGroupSize
        self.quantizedKVStart = quantizedKVStart
        self.topP = topP
        self.topK = topK
        self.prefillStepSize = prefillStepSize
    }
    
    public var normalizedModelDirectory: String {
        modelDirectory.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var normalizedSystemPrompt: String {
        let trimmed = systemPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? Self.defaultSystemPrompt : trimmed
    }
    
    public var generationOptions: LocalLLMGenerationOptions {
        LocalLLMGenerationOptions(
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
    }
}
