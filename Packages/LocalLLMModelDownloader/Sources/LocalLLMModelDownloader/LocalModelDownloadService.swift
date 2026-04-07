import Darwin
import Foundation

public enum LocalModelDownloadError: LocalizedError {
    case projectRootUnavailable
    case alreadyInProgress(String)
    case commandFailed(String)
    
    public var errorDescription: String? {
        switch self {
        case .projectRootUnavailable:
            "Unable to resolve the project root for model downloads."
        case .alreadyInProgress(let message):
            message
        case .commandFailed(let message):
            message
        }
    }
}

public struct LocalModelDownloadProgress: Equatable, Sendable {
    public let downloadedBytes: Int64
    public let totalBytes: Int64?
    
    public init(downloadedBytes: Int64, totalBytes: Int64?) {
        self.downloadedBytes = downloadedBytes
        self.totalBytes = totalBytes
    }
    
    public var fractionCompleted: Double? {
        guard let totalBytes, totalBytes > 0 else {
            return nil
        }
        
        let fraction = Double(downloadedBytes) / Double(totalBytes)
        return min(max(fraction, 0), 1)
    }
}

public actor LocalModelDownloadService {
    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        self.environment = environment
    }

    public func download(_ modelID: LocalModelID) -> AsyncThrowingStream<LocalModelDownloadProgress, Error> {
        let descriptor = LocalModelCatalog.descriptor(for: modelID)
        let projectRoot = LocalModelCatalog.projectRootURL()
        let environment = self.environment

        return AsyncThrowingStream { continuation in
            let worker = Task {
                do {
                    try await Self.runDownload(
                        descriptor: descriptor,
                        projectRoot: projectRoot,
                        environment: environment,
                        continuation: continuation
                    )
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            
            continuation.onTermination = { _ in
                worker.cancel()
            }
        }
    }

    public func delete(_ modelID: LocalModelID) throws {
        let fileManager = FileManager.default

        for directoryURL in LocalModelCatalog.candidateModelDirectoryURLs(for: modelID, environment: environment) {
            guard fileManager.fileExists(atPath: directoryURL.path()) else {
                continue
            }

            try fileManager.removeItem(at: directoryURL)
        }
    }

    private static func runDownload(
        descriptor: LocalModelDescriptor,
        projectRoot: URL,
        environment: [String: String],
        continuation: AsyncThrowingStream<LocalModelDownloadProgress, Error>.Continuation
    ) async throws {
        guard FileManager.default.fileExists(atPath: projectRoot.path()) else {
            throw LocalModelDownloadError.projectRootUnavailable
        }
        
        let modelDirectory = LocalModelCatalog.preferredModelDirectoryURL(for: descriptor.id, environment: environment)
        let modelsDirectory = modelDirectory.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: modelsDirectory, withIntermediateDirectories: true)
        let logsDirectory = projectRoot.appendingPathComponent(".logs", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        let lockFileDescriptor = try acquireDownloadLock(
            for: descriptor,
            logsDirectory: logsDirectory
        )
        defer {
            flock(lockFileDescriptor, LOCK_UN)
            close(lockFileDescriptor)
        }
        
        continuation.yield(
            Self.makeProgress(
                descriptor: descriptor,
                environment: environment,
                downloadedBytes: directorySize(at: modelDirectory)
            )
        )
        
        let logURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalLMChat-download-\(UUID().uuidString).log")
        FileManager.default.createFile(atPath: logURL.path(), contents: nil)
        let logHandle = try FileHandle(forWritingTo: logURL)
        defer {
            try? logHandle.close()
            try? FileManager.default.removeItem(at: logURL)
        }
        
        let process = Process()
        process.currentDirectoryURL = projectRoot
        process.executableURL = URL(fileURLWithPath: "/usr/bin/make")
        process.arguments = [
            "download-model",
            "MODEL_REPO=\(descriptor.repo)",
            "MODELS_DIR=\(LocalModelCatalog.modelsRootURL(environment: environment).path())",
        ]
        process.standardOutput = logHandle
        process.standardError = logHandle
        
        try process.run()
        
        do {
            while process.isRunning {
                continuation.yield(
                    Self.makeProgress(
                        descriptor: descriptor,
                        environment: environment,
                        downloadedBytes: directorySize(at: modelDirectory)
                    )
                )
                
                try await Task.sleep(for: .milliseconds(500))
                if Task.isCancelled {
                    process.terminate()
                    throw CancellationError()
                }
            }
        } catch is CancellationError {
            if process.isRunning {
                process.terminate()
            }
            throw CancellationError()
        }
        
        let output = try Self.readLogOutput(logURL: logURL)
        
        if process.terminationStatus == 0 {
            guard LocalModelCatalog.isModelDownloaded(descriptor.id, environment: environment) else {
                throw LocalModelDownloadError.commandFailed(
                    "Download finished for \(descriptor.title), but the model files are still incomplete."
                )
            }
            
            continuation.yield(
                Self.makeProgress(
                    descriptor: descriptor,
                    environment: environment,
                    downloadedBytes: descriptor.downloadSizeBytes ?? directorySize(at: modelDirectory),
                    forceComplete: true
                )
            )
            return
        }
        
        throw LocalModelDownloadError.commandFailed(
            output.isEmpty
            ? "make download-model failed for \(descriptor.title)."
            : output
        )
    }
    
    private static func makeProgress(
        descriptor: LocalModelDescriptor,
        environment: [String: String],
        downloadedBytes: Int64,
        forceComplete: Bool = false
    ) -> LocalModelDownloadProgress {
        let totalBytes = LocalModelCatalog.expectedDownloadedBytes(for: descriptor.id, environment: environment)
            ?? descriptor.downloadSizeBytes
        let progressBytes = forceComplete
        ? (totalBytes ?? downloadedBytes)
        : downloadedBytes
        
        return LocalModelDownloadProgress(
            downloadedBytes: progressBytes,
            totalBytes: totalBytes
        )
    }
    
    private static func acquireDownloadLock(
        for descriptor: LocalModelDescriptor,
        logsDirectory: URL
    ) throws -> Int32 {
        let lockURL = logsDirectory
            .appendingPathComponent("download-\(descriptor.id.rawValue)", isDirectory: false)
            .appendingPathExtension("lock")
        let descriptorHandle = open(lockURL.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        
        guard descriptorHandle != -1 else {
            throw LocalModelDownloadError.commandFailed(
                "Unable to create a lock file for \(descriptor.title)."
            )
        }
        
        guard flock(descriptorHandle, LOCK_EX | LOCK_NB) == 0 else {
            close(descriptorHandle)
            throw LocalModelDownloadError.alreadyInProgress(
                "Download already in progress for \(descriptor.title)."
            )
        }
        
        return descriptorHandle
    }
    
    private static func readLogOutput(logURL: URL) throws -> String {
        let data = try Data(contentsOf: logURL)
        return String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    static func directorySize(at url: URL) -> Int64 {
        guard FileManager.default.fileExists(atPath: url.path()) else {
            return 0
        }
        
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [],
            errorHandler: nil
        ) else {
            return 0
        }
        
        var size: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  values.isRegularFile == true,
                  let fileSize = values.fileSize
            else {
                continue
            }
            
            size += Int64(fileSize)
        }
        
        return size
    }
}
