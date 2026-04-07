import Testing
@testable import LocalLLMKit

@Test
func responseRejectsBlankPromptBeforeModelLoad() async throws {
    let client = LocalLLMClient(modelDirectory: "/tmp/model")

    do {
        _ = try await client.response(for: "   \n")
        Issue.record("Expected a blank prompt to be rejected before loading the model.")
    } catch let error as LocalLLMError {
        #expect(error == .emptyUserPrompt)
    }
}
