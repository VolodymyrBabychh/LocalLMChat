import Foundation
import LocalLLMKit

enum ModelTestSupport {
    private static let defaultModelName = "Llama-3.2-1B-Instruct-4bit"
    private static let modelDirectoryEnvironmentKey = "LOCAL_LLM_MODEL_DIR"

    static func modelDirectoryURL(filePath: StaticString = #filePath) -> URL {
        if let overriddenPath = ProcessInfo.processInfo.environment[modelDirectoryEnvironmentKey],
           !overriddenPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return URL(filePath: overriddenPath)
        }

        if let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let preferredURL = documentsDirectory
                .appendingPathComponent("LocalLMChat", isDirectory: true)
                .appendingPathComponent("Models", isDirectory: true)
                .appendingPathComponent(defaultModelName, isDirectory: true)

            if FileManager.default.fileExists(atPath: preferredURL.path()) {
                return preferredURL
            }
        }

        var projectRoot = URL(fileURLWithPath: "\(filePath)")
        for _ in 0..<2 {
            projectRoot.deleteLastPathComponent()
        }

        return projectRoot
            .appendingPathComponent("Models", isDirectory: true)
            .appendingPathComponent(defaultModelName, isDirectory: true)
    }

    static func modelConfiguration(
        filePath: StaticString = #filePath,
        systemPrompt: String = LocalLLMConfiguration.defaultSystemPrompt,
        temperature: Double = 0.5
    ) -> LocalLLMConfiguration {
        LocalLLMConfiguration(
            modelDirectory: modelDirectoryURL(filePath: filePath).path(),
            systemPrompt: systemPrompt,
            temperature: temperature
        )
    }
}
