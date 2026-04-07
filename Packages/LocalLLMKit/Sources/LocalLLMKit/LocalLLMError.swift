import Foundation

enum LocalLLMError: Error, LocalizedError, Equatable {
    case missingModelDirectory
    case emptyUserPrompt
    
    var errorDescription: String? {
        switch self {
        case .missingModelDirectory:
            "Enter the path to a local MLX model directory before loading the model."
        case .emptyUserPrompt:
            "Enter a prompt before requesting a response."
        }
    }
}
