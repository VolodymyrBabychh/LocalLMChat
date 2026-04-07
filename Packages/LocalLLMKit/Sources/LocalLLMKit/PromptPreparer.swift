import Foundation

struct PromptPreparer: Sendable {
    let configuration: LocalLLMConfiguration
    
    func preparedInstructions() -> String {
        configuration.normalizedSystemPrompt
    }
    
    func prepareUserPrompt(_ text: String) throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw LocalLLMError.emptyUserPrompt
        }
        return trimmed
    }
    
    func validateModelDirectory() throws -> URL {
        let trimmed = configuration.normalizedModelDirectory
        guard !trimmed.isEmpty else {
            throw LocalLLMError.missingModelDirectory
        }
        return URL(filePath: trimmed)
    }
}
