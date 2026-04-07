import Foundation

public enum LocalModelID: String, CaseIterable, Sendable {
    case llama32_1b
    case qwen3CoderNext
}

private struct LocalModelWeightIndex: Decodable {
    struct Metadata: Decodable {
        let totalSize: Int64?
        
        private enum CodingKeys: String, CodingKey {
            case totalSize = "total_size"
        }
    }
    
    let metadata: Metadata?
    let weightMap: [String: String]
    
    private enum CodingKeys: String, CodingKey {
        case metadata
        case weightMap = "weight_map"
    }
}

struct LocalModelManifest: Equatable {
    let requiredWeightFiles: [String]
    let totalWeightBytes: Int64?
}

public struct LocalModelDescriptor: Identifiable, Equatable, Sendable {
    public let id: LocalModelID
    public let title: String
    public let subtitle: String
    public let repo: String
    public let directoryName: String
    public let downloadSizeBytes: Int64?
    public let isDefault: Bool
    
    public init(
        id: LocalModelID,
        title: String,
        subtitle: String,
        repo: String,
        directoryName: String,
        downloadSizeBytes: Int64?,
        isDefault: Bool
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.repo = repo
        self.directoryName = directoryName
        self.downloadSizeBytes = downloadSizeBytes
        self.isDefault = isDefault
    }
}

public enum LocalModelCatalog {
    public static let modelDirectoryEnvironmentKey = "LOCAL_LLM_MODEL_DIR"
    public static let modelsRootEnvironmentKey = "LOCAL_LLM_MODELS_DIR"
    
    public static let models: [LocalModelDescriptor] = [
        .init(
            id: .llama32_1b,
            title: "Llama 3.2 1B Instruct",
            subtitle: "Default MLX starter model. Download it from the app or with make download-model.",
            repo: "mlx-community/Llama-3.2-1B-Instruct-4bit",
            directoryName: "Llama-3.2-1B-Instruct-4bit",
            downloadSizeBytes: 680_000_000,
            isDefault: true
        ),
        .init(
            id: .qwen3CoderNext,
            title: "Qwen3-Coder-Next",
            subtitle: "MLX 4-bit coder model. Download size is about 44.8 GB.",
            repo: "mlx-community/Qwen3-Coder-Next-4bit",
            directoryName: "Qwen3-Coder-Next-4bit",
            downloadSizeBytes: 44_800_000_000,
            isDefault: false
        ),
    ]
    
    private static let sourceFileURL = URL(fileURLWithPath: #filePath)
    
    public static func descriptor(for id: LocalModelID) -> LocalModelDescriptor {
        models.first(where: { $0.id == id }) ?? models[0]
    }
    
    public static func initialModelID(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> LocalModelID {
        if let overridePath = environment[modelDirectoryEnvironmentKey]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !overridePath.isEmpty {
            let directoryName = URL(filePath: overridePath).lastPathComponent
            if let descriptor = models.first(where: { $0.directoryName == directoryName }) {
                return descriptor.id
            }
        }
        
        if let defaultModel = models.first(where: { $0.isDefault }),
           isModelDownloaded(defaultModel.id) {
            return defaultModel.id
        }
        
        if let firstInstalledModel = models.first(where: { isModelDownloaded($0.id) }) {
            return firstInstalledModel.id
        }
        
        return .llama32_1b
    }
    
    public static func isModelDownloaded(
        _ id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Bool {
        candidateModelDirectoryURLs(for: id, environment: environment).contains(where: isModelDirectoryComplete(at:))
    }

    public static func expectedDownloadedBytes(
        for id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Int64? {
        manifest(at: resolvedModelDirectoryURL(for: id, environment: environment))?.totalWeightBytes
            ?? descriptor(for: id).downloadSizeBytes
    }

    public static func hasPartialDownload(
        _ id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> Bool {
        candidateModelDirectoryURLs(for: id, environment: environment).contains(where: hasPartialDownloadArtifacts(at:))
    }

    public static func resumableModelID(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> LocalModelID? {
        models
            .map(\.id)
            .first(where: { hasPartialDownload($0, environment: environment) })
    }

    public static func modelsRootURL(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        if let overriddenPath = environment[modelsRootEnvironmentKey]?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !overriddenPath.isEmpty {
            return URL(filePath: overriddenPath)
        }

        return (
            FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
                .appendingPathComponent("LocalLMChat", isDirectory: true)
                .appendingPathComponent("Models", isDirectory: true)
            ?? projectRootURL()
                .appendingPathComponent("Models", isDirectory: true)
        )
    }

    public static func modelDirectoryURL(
        for id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        resolvedModelDirectoryURL(for: id, environment: environment)
    }

    public static func preferredModelDirectoryURL(
        for id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        modelsRootURL(environment: environment)
            .appendingPathComponent(descriptor(for: id).directoryName, isDirectory: true)
    }

    static func projectRootURL() -> URL {
        var candidate = sourceFileURL.deletingLastPathComponent()
        
        while candidate.path != "/" {
            if FileManager.default.fileExists(
                atPath: candidate.appendingPathComponent("Project.swift", isDirectory: false).path
            ) {
                return candidate
            }
            
            candidate.deleteLastPathComponent()
        }
        
        return sourceFileURL.deletingLastPathComponent()
    }

    static func legacyProjectModelDirectoryURL(for id: LocalModelID) -> URL {
        projectRootURL()
            .appendingPathComponent("Models", isDirectory: true)
            .appendingPathComponent(descriptor(for: id).directoryName, isDirectory: true)
    }

    static func resolvedModelDirectoryURL(
        for id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> URL {
        let candidates = candidateModelDirectoryURLs(for: id, environment: environment)

        if let existingDirectory = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path()) }) {
            return existingDirectory
        }

        return preferredModelDirectoryURL(for: id, environment: environment)
    }

    static func candidateModelDirectoryURLs(
        for id: LocalModelID,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> [URL] {
        let preferred = preferredModelDirectoryURL(for: id, environment: environment)
        let legacy = legacyProjectModelDirectoryURL(for: id)

        if preferred.standardizedFileURL == legacy.standardizedFileURL {
            return [preferred]
        }

        return [preferred, legacy]
    }
    
    static func isModelDirectoryComplete(at directoryURL: URL) -> Bool {
        guard FileManager.default.fileExists(
            atPath: directoryURL.appendingPathComponent("config.json", isDirectory: false).path()
        ) else {
            return false
        }
        
        if let manifest = manifest(at: directoryURL) {
            let requiredFilesExist = manifest.requiredWeightFiles.allSatisfy { fileName in
                FileManager.default.fileExists(
                    atPath: directoryURL.appendingPathComponent(fileName, isDirectory: false).path()
                )
            }
            
            guard requiredFilesExist else {
                return false
            }
            
            if let totalWeightBytes = manifest.totalWeightBytes {
                let downloadedWeightBytes = manifest.requiredWeightFiles.reduce(into: Int64(0)) { partialResult, fileName in
                    let fileURL = directoryURL.appendingPathComponent(fileName, isDirectory: false)
                    guard let fileSize = resolvedFileSize(at: fileURL)
                    else {
                        return
                    }
                    
                    partialResult += fileSize
                }
                
                return downloadedWeightBytes >= totalWeightBytes
            }
            
            return true
        }
        
        return FileManager.default.fileExists(
            atPath: directoryURL.appendingPathComponent("model.safetensors", isDirectory: false).path()
        )
    }
    
    static func resolvedFileSize(at fileURL: URL) -> Int64? {
        let resolvedURL = fileURL.resolvingSymlinksInPath()
        
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: resolvedURL.path()),
              let size = attributes[.size] as? NSNumber
        else {
            return nil
        }
        
        return size.int64Value
    }
    
    static func manifest(at directoryURL: URL) -> LocalModelManifest? {
        let indexURL = directoryURL.appendingPathComponent("model.safetensors.index.json", isDirectory: false)
        guard let data = try? Data(contentsOf: indexURL) else {
            return nil
        }
        
        guard let index = try? JSONDecoder().decode(LocalModelWeightIndex.self, from: data) else {
            return nil
        }
        
        let requiredWeightFiles = Array(Set(index.weightMap.values)).sorted()
        return LocalModelManifest(
            requiredWeightFiles: requiredWeightFiles,
            totalWeightBytes: index.metadata?.totalSize
        )
    }
    
    static func hasPartialDownloadArtifacts(at directoryURL: URL) -> Bool {
        guard !isModelDirectoryComplete(at: directoryURL) else {
            return false
        }
        
        guard FileManager.default.fileExists(atPath: directoryURL.path()) else {
            return false
        }
        
        let downloadDirectory = directoryURL
            .appendingPathComponent(".cache", isDirectory: true)
            .appendingPathComponent("huggingface", isDirectory: true)
            .appendingPathComponent("download", isDirectory: true)
        
        if FileManager.default.fileExists(atPath: downloadDirectory.path()),
           let enumerator = FileManager.default.enumerator(at: downloadDirectory, includingPropertiesForKeys: nil) {
            for case let fileURL as URL in enumerator {
                let name = fileURL.lastPathComponent
                if name.hasSuffix(".incomplete") || name.hasSuffix(".lock") {
                    return true
                }
            }
        }
        
        if let manifest = manifest(at: directoryURL) {
            return manifest.requiredWeightFiles.contains { fileName in
                FileManager.default.fileExists(
                    atPath: directoryURL.appendingPathComponent(fileName, isDirectory: false).path()
                )
            }
        }
        
        return FileManager.default.fileExists(
            atPath: directoryURL.appendingPathComponent("model.safetensors", isDirectory: false).path()
        )
    }
}
