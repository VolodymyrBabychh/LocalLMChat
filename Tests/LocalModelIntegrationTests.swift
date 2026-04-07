import XCTest
import LocalLLMKit

final class LocalModelIntegrationTests: XCTestCase {
    func testLocalModelWarmUpSucceeds() async throws {
        let modelDirectory = ModelTestSupport.modelDirectoryURL()
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: modelDirectory.path()),
            "Expected downloaded model directory at \(modelDirectory.path())."
        )

        let client = LocalLLMClient(configuration: ModelTestSupport.modelConfiguration())
        try await client.warmUp()
    }

    func testLocalModelAnswersKnownPrompt() async throws {
        let modelDirectory = ModelTestSupport.modelDirectoryURL()
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: modelDirectory.path()),
            "Expected downloaded model directory at \(modelDirectory.path())."
        )

        let client = LocalLLMClient(
            configuration: ModelTestSupport.modelConfiguration(
                systemPrompt: "Answer with one short sentence.",
                temperature: 0
            )
        )

        let response = try await client.response(for: "What is the capital of France?")
        let normalizedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)

        XCTAssertFalse(normalizedResponse.isEmpty, "Expected the model to produce a non-empty answer.")
        XCTAssertTrue(
            normalizedResponse.localizedCaseInsensitiveContains("paris"),
            "Expected the model to mention Paris for a known factual prompt, got: \(response)"
        )
    }

    func testLocalModelStreamsKnownPrompt() async throws {
        let modelDirectory = ModelTestSupport.modelDirectoryURL()
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: modelDirectory.path()),
            "Expected downloaded model directory at \(modelDirectory.path())."
        )

        let client = LocalLLMClient(
            configuration: ModelTestSupport.modelConfiguration(
                systemPrompt: "Answer with one short sentence.",
                temperature: 0
            )
        )

        let stream = try await client.responseStream(to: "What is the capital of France?")
        var response = ""

        for try await chunk in stream {
            response += chunk
        }

        let normalizedResponse = response.trimmingCharacters(in: .whitespacesAndNewlines)
        XCTAssertFalse(normalizedResponse.isEmpty, "Expected the model stream to produce a non-empty answer.")
        XCTAssertTrue(
            normalizedResponse.localizedCaseInsensitiveContains("paris"),
            "Expected the streamed response to mention Paris for a known factual prompt, got: \(response)"
        )
    }
}
