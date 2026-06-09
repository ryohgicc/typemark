import Foundation

public struct TypeMarkHealthSummary: Equatable, Sendable {
    public let rootDirectory: URL
    public let rootExists: Bool
    public let logCount: Int
    public let statsCount: Int
    public let exportCount: Int
    public let latestLogName: String?

    public init(
        rootDirectory: URL,
        rootExists: Bool,
        logCount: Int,
        statsCount: Int,
        exportCount: Int,
        latestLogName: String?
    ) {
        self.rootDirectory = rootDirectory
        self.rootExists = rootExists
        self.logCount = logCount
        self.statsCount = statsCount
        self.exportCount = exportCount
        self.latestLogName = latestLogName
    }
}

public struct TypeMarkHealthStore {
    private let rootDirectory: URL
    private let fileManager: FileManager

    public init(rootDirectory: URL, fileManager: FileManager = .default) {
        self.rootDirectory = rootDirectory
        self.fileManager = fileManager
    }

    public func summary() throws -> TypeMarkHealthSummary {
        let statsDirectory = rootDirectory.appendingPathComponent("stats", isDirectory: true)
        let exportsDirectory = rootDirectory.appendingPathComponent("exports", isDirectory: true)

        return TypeMarkHealthSummary(
            rootDirectory: rootDirectory,
            rootExists: fileManager.fileExists(atPath: rootDirectory.path),
            logCount: try countFiles(in: rootDirectory, where: { $0.pathExtension == "md" }),
            statsCount: try countFiles(in: statsDirectory, where: { $0.pathExtension == "json" }),
            exportCount: try countFiles(in: exportsDirectory, where: { $0.pathExtension == "zip" || $0.pathExtension == "md" }),
            latestLogName: try latestLog()?.lastPathComponent
        )
    }

    private func countFiles(in directory: URL, where shouldCount: (URL) -> Bool) throws -> Int {
        guard fileManager.fileExists(atPath: directory.path) else { return 0 }
        return try fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter(shouldCount)
            .count
    }

    private func latestLog() throws -> URL? {
        guard fileManager.fileExists(atPath: rootDirectory.path) else { return nil }
        return try fileManager.contentsOfDirectory(
            at: rootDirectory,
            includingPropertiesForKeys: [.contentModificationDateKey]
        )
        .filter { $0.pathExtension == "md" }
        .max { lhs, rhs in
            let lhsDate = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let rhsDate = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return lhsDate < rhsDate
        }
    }
}
