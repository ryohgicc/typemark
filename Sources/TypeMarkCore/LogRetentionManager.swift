import Foundation

public struct RetentionCleanupResult: Equatable, Sendable {
    public let deletedLogCount: Int
    public let deletedStatsCount: Int
    public let deletedExportCount: Int

    public init(deletedLogCount: Int, deletedStatsCount: Int, deletedExportCount: Int) {
        self.deletedLogCount = deletedLogCount
        self.deletedStatsCount = deletedStatsCount
        self.deletedExportCount = deletedExportCount
    }
}

public struct LogRetentionManager {
    private let rootDirectory: URL
    private let fileManager: FileManager

    public init(rootDirectory: URL, fileManager: FileManager = .default) {
        self.rootDirectory = rootDirectory
        self.fileManager = fileManager
    }

    public func cleanup(before cutoff: Date, dryRun: Bool = false) throws -> RetentionCleanupResult {
        let deletedLogs = try deleteDailyLogs(before: cutoff, dryRun: dryRun)
        let deletedStats = try deleteMonthlyStats(before: cutoff, dryRun: dryRun)
        let deletedExports = try deleteExports(before: cutoff, dryRun: dryRun)

        return RetentionCleanupResult(
            deletedLogCount: deletedLogs,
            deletedStatsCount: deletedStats,
            deletedExportCount: deletedExports
        )
    }

    private func deleteDailyLogs(before cutoff: Date, dryRun: Bool) throws -> Int {
        guard fileManager.fileExists(atPath: rootDirectory.path) else { return 0 }
        let urls = try fileManager.contentsOfDirectory(at: rootDirectory, includingPropertiesForKeys: nil)
        return try delete(urls: urls, dryRun: dryRun) { url in
            guard url.pathExtension == "md" else { return false }
            guard let date = TypeMarkDateFormatting.dayFormatter.date(from: url.deletingPathExtension().lastPathComponent) else {
                return false
            }
            return date < cutoff
        }
    }

    private func deleteMonthlyStats(before cutoff: Date, dryRun: Bool) throws -> Int {
        let statsDirectory = rootDirectory.appendingPathComponent("stats", isDirectory: true)
        guard fileManager.fileExists(atPath: statsDirectory.path) else { return 0 }
        let urls = try fileManager.contentsOfDirectory(at: statsDirectory, includingPropertiesForKeys: nil)
        return try delete(urls: urls, dryRun: dryRun) { url in
            guard url.pathExtension == "json" else { return false }
            guard let month = TypeMarkDateFormatting.monthFormatter.date(from: url.deletingPathExtension().lastPathComponent) else {
                return false
            }
            guard let nextMonth = TypeMarkDateFormatting.calendar.date(byAdding: .month, value: 1, to: month) else {
                return false
            }
            return nextMonth <= cutoff
        }
    }

    private func deleteExports(before cutoff: Date, dryRun: Bool) throws -> Int {
        let exportsDirectory = rootDirectory.appendingPathComponent("exports", isDirectory: true)
        guard fileManager.fileExists(atPath: exportsDirectory.path) else { return 0 }
        let urls = try fileManager.contentsOfDirectory(at: exportsDirectory, includingPropertiesForKeys: nil)
        return try delete(urls: urls, dryRun: dryRun) { url in
            if url.pathExtension == "md" {
                guard let date = TypeMarkDateFormatting.dayFormatter.date(from: url.deletingPathExtension().lastPathComponent) else {
                    return false
                }
                return date < cutoff
            }

            guard url.pathExtension == "zip" else { return false }
            let name = url.deletingPathExtension().lastPathComponent
            guard name.hasPrefix("typemark-export-") else { return false }
            let start = name.index(name.startIndex, offsetBy: "typemark-export-".count)
            let end = name.index(start, offsetBy: 10, limitedBy: name.endIndex) ?? name.endIndex
            guard end <= name.endIndex else { return false }
            let day = String(name[start..<end])
            guard let date = TypeMarkDateFormatting.dayFormatter.date(from: day) else {
                return false
            }
            return date < cutoff
        }
    }

    private func delete(urls: [URL], dryRun: Bool, shouldDelete: (URL) -> Bool) throws -> Int {
        var deleted = 0
        for url in urls where shouldDelete(url) {
            if !dryRun {
                try fileManager.removeItem(at: url)
            }
            deleted += 1
        }
        return deleted
    }
}
