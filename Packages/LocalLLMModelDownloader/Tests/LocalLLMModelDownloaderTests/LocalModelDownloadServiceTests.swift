import Foundation
import Testing
@testable import LocalLLMModelDownloader

@Test
func directorySizeIncludesFilesInsideHiddenFolders() throws {
    let temporaryRoot = FileManager.default.temporaryDirectory
        .appendingPathComponent("LocalLLMModelDownloaderTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: temporaryRoot, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: temporaryRoot) }
    
    let hiddenDirectory = temporaryRoot.appendingPathComponent(".cache", isDirectory: true)
    try FileManager.default.createDirectory(at: hiddenDirectory, withIntermediateDirectories: true)
    
    let fileURL = hiddenDirectory.appendingPathComponent("chunk.bin", isDirectory: false)
    let data = Data(repeating: 7, count: 4_096)
    try data.write(to: fileURL)
    
    #expect(LocalModelDownloadService.directorySize(at: temporaryRoot) == 4_096)
}

@Test
func deleteRemovesExistingModelDirectories() async throws {
    let fileManager = FileManager.default
    let modelID = LocalModelID.llama32_1b
    let temporaryRoot = FileManager.default.temporaryDirectory
        .appendingPathComponent("LocalLLMModelDownloaderDeleteTests-\(UUID().uuidString)", isDirectory: true)
    let environment = [
        LocalModelCatalog.modelsRootEnvironmentKey: temporaryRoot.path()
    ]
    let service = LocalModelDownloadService(environment: environment)

    defer { try? fileManager.removeItem(at: temporaryRoot) }

    for directoryURL in LocalModelCatalog.candidateModelDirectoryURLs(for: modelID, environment: environment) {
        if directoryURL.path().hasPrefix(temporaryRoot.path()) {
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
            try Data("{}".utf8).write(to: directoryURL.appendingPathComponent("config.json"))
        }
    }

    try await service.delete(modelID)

    for directoryURL in LocalModelCatalog.candidateModelDirectoryURLs(for: modelID, environment: environment) {
        if directoryURL.path().hasPrefix(temporaryRoot.path()) {
            #expect(fileManager.fileExists(atPath: directoryURL.path()) == false)
        }
    }
}
