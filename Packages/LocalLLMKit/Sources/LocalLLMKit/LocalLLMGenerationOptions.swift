import Foundation

public struct LocalLLMGenerationOptions: Equatable, Sendable {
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
}
