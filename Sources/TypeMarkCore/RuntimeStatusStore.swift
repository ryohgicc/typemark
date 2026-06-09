import Foundation

public struct RuntimeStatus: Codable, Equatable, Sendable {
    public let updatedAt: Date
    public let isRecording: Bool
    public let hasInputPermission: Bool
    public let lastInputAt: Date?
    public let lastSavedAt: Date?
    public let lastCapturedInputKind: String?
    public let lastCapturedAppName: String?
    public let lastCapturedWindowTitle: String?
    public let lastErrorMessage: String?

    public init(
        updatedAt: Date,
        isRecording: Bool,
        hasInputPermission: Bool,
        lastInputAt: Date?,
        lastSavedAt: Date?,
        lastCapturedInputKind: String?,
        lastCapturedAppName: String?,
        lastCapturedWindowTitle: String?,
        lastErrorMessage: String?
    ) {
        self.updatedAt = updatedAt
        self.isRecording = isRecording
        self.hasInputPermission = hasInputPermission
        self.lastInputAt = lastInputAt
        self.lastSavedAt = lastSavedAt
        self.lastCapturedInputKind = lastCapturedInputKind
        self.lastCapturedAppName = lastCapturedAppName
        self.lastCapturedWindowTitle = lastCapturedWindowTitle
        self.lastErrorMessage = lastErrorMessage
    }
}

public struct RuntimeStatusStore {
    public static let fileName = "runtime-status.json"

    private let rootDirectory: URL
    private let fileManager: FileManager
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(rootDirectory: URL, fileManager: FileManager = .default) {
        self.rootDirectory = rootDirectory
        self.fileManager = fileManager
        self.encoder = JSONEncoder()
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func write(_ status: RuntimeStatus) throws {
        try fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        let data = try encoder.encode(status)
        try data.write(to: statusURL(), options: .atomic)
    }

    public func read() throws -> RuntimeStatus? {
        let url = statusURL()
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        let data = try Data(contentsOf: url)
        return try decoder.decode(RuntimeStatus.self, from: data)
    }

    public func statusURL() -> URL {
        rootDirectory.appendingPathComponent(Self.fileName)
    }
}
