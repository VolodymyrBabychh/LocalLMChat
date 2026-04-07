import Testing
@testable import LocalLLMModelDownloader
import Foundation

@Test
func initialModelIDUsesEnvironmentOverrideWhenDirectoryMatchesKnownModel() {
    let environment = [
        LocalModelCatalog.modelDirectoryEnvironmentKey: "/tmp/Models/Qwen3-Coder-Next-4bit"
    ]
    
    #expect(LocalModelCatalog.initialModelID(environment: environment) == .qwen3CoderNext)
}

@Test
func preferredModelDirectoryURLPointsIntoUserDocumentsFolder() {
    let url = LocalModelCatalog.preferredModelDirectoryURL(for: .llama32_1b)
    
    #expect(url.path().contains("/Documents/LocalLMChat/Models/Llama-3.2-1B-Instruct-4bit"))
}

@Test
func modelDirectoryIsIncompleteWhenIndexedShardFilesAreMissing() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("LocalModelCatalogTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    
    try Data("{}".utf8).write(to: directory.appendingPathComponent("config.json"))
    try Data(
        """
    {
      "metadata": {
        "total_size": 6
      },
      "weight_map": {
        "a": "model-00001-of-00002.safetensors",
        "b": "model-00002-of-00002.safetensors"
      }
    }
    """.utf8
    ).write(to: directory.appendingPathComponent("model.safetensors.index.json"))
    try Data(repeating: 1, count: 3).write(to: directory.appendingPathComponent("model-00001-of-00002.safetensors"))
    
    #expect(LocalModelCatalog.isModelDirectoryComplete(at: directory) == false)
    #expect(LocalModelCatalog.manifest(at: directory)?.totalWeightBytes == 6)
    
    try Data(repeating: 1, count: 3).write(to: directory.appendingPathComponent("model-00002-of-00002.safetensors"))
    
    #expect(LocalModelCatalog.isModelDirectoryComplete(at: directory) == true)
}

@Test
func modelDirectoryIsCompleteWhenShardFilesAreSymlinksToHuggingFaceCache() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("LocalModelCatalogTests-\(UUID().uuidString)", isDirectory: true)
    let cacheDirectory = directory
        .appendingPathComponent(".cache", isDirectory: true)
        .appendingPathComponent("huggingface", isDirectory: true)
        .appendingPathComponent("download", isDirectory: true)
    
    try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    
    try Data("{}".utf8).write(to: directory.appendingPathComponent("config.json"))
    try Data(
        """
    {
      "metadata": {
        "total_size": 6
      },
      "weight_map": {
        "a": "model-00001-of-00002.safetensors",
        "b": "model-00002-of-00002.safetensors"
      }
    }
    """.utf8
    ).write(to: directory.appendingPathComponent("model.safetensors.index.json"))
    
    let firstBlob = cacheDirectory.appendingPathComponent("first-blob")
    let secondBlob = cacheDirectory.appendingPathComponent("second-blob")
    try Data(repeating: 1, count: 3).write(to: firstBlob)
    try Data(repeating: 2, count: 3).write(to: secondBlob)
    
    try FileManager.default.createSymbolicLink(
        at: directory.appendingPathComponent("model-00001-of-00002.safetensors"),
        withDestinationURL: firstBlob
    )
    try FileManager.default.createSymbolicLink(
        at: directory.appendingPathComponent("model-00002-of-00002.safetensors"),
        withDestinationURL: secondBlob
    )
    
    #expect(LocalModelCatalog.isModelDirectoryComplete(at: directory) == true)
}

@Test
func hasPartialDownloadFindsIncompleteFilesInsideHuggingFaceCache() throws {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("LocalModelCatalogTests-\(UUID().uuidString)", isDirectory: true)
    let cacheDirectory = directory
        .appendingPathComponent(".cache", isDirectory: true)
        .appendingPathComponent("huggingface", isDirectory: true)
        .appendingPathComponent("download", isDirectory: true)
    
    try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    
    try Data().write(to: cacheDirectory.appendingPathComponent("chunk.incomplete"))
    
    #expect(LocalModelCatalog.hasPartialDownloadArtifacts(at: directory) == true)
}
