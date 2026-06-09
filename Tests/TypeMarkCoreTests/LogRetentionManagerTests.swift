import Foundation
import Testing
@testable import TypeMarkCore

struct LogRetentionManagerTests {
    @Test func cleanupDeletesLogsStatsAndExportsOlderThanCutoff() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("stats", isDirectory: true), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("exports", isDirectory: true), withIntermediateDirectories: true)

        try "old log".write(to: root.appendingPathComponent("2024-01-01.md"), atomically: true, encoding: .utf8)
        try "new log".write(to: root.appendingPathComponent("2024-02-01.md"), atomically: true, encoding: .utf8)
        try "old stats".write(to: root.appendingPathComponent("stats/2024-01.json"), atomically: true, encoding: .utf8)
        try "new stats".write(to: root.appendingPathComponent("stats/2024-02.json"), atomically: true, encoding: .utf8)
        try "old export".write(
            to: root.appendingPathComponent("exports/typemark-export-2024-01-01-to-2024-01-07.zip"),
            atomically: true,
            encoding: .utf8
        )
        try "old markdown export".write(
            to: root.appendingPathComponent("exports/2024-01-01.md"),
            atomically: true,
            encoding: .utf8
        )
        try "new export".write(
            to: root.appendingPathComponent("exports/typemark-export-2024-02-01-to-2024-02-07.zip"),
            atomically: true,
            encoding: .utf8
        )

        let manager = LogRetentionManager(rootDirectory: root)
        let result = try manager.cleanup(before: Date(timeIntervalSince1970: 1_706_745_600))

        #expect(result.deletedLogCount == 1)
        #expect(result.deletedStatsCount == 1)
        #expect(result.deletedExportCount == 2)
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("2024-01-01.md").path))
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("2024-02-01.md").path))
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("stats/2024-01.json").path))
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("stats/2024-02.json").path))
        #expect(!FileManager.default.fileExists(atPath: root.appendingPathComponent("exports/2024-01-01.md").path))
    }

    @Test func cleanupIgnoresNonTypeMarkFiles() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try "notes".write(to: root.appendingPathComponent("notes.md"), atomically: true, encoding: .utf8)

        let result = try LogRetentionManager(rootDirectory: root)
            .cleanup(before: Date(timeIntervalSince1970: 1_706_745_600))

        #expect(result.deletedLogCount == 0)
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("notes.md").path))
    }

    @Test func dryRunCountsMatchingFilesWithoutDeletingThem() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("stats", isDirectory: true), withIntermediateDirectories: true)
        try "old log".write(to: root.appendingPathComponent("2024-01-01.md"), atomically: true, encoding: .utf8)
        try "old stats".write(to: root.appendingPathComponent("stats/2024-01.json"), atomically: true, encoding: .utf8)

        let result = try LogRetentionManager(rootDirectory: root)
            .cleanup(before: Date(timeIntervalSince1970: 1_706_745_600), dryRun: true)

        #expect(result.deletedLogCount == 1)
        #expect(result.deletedStatsCount == 1)
        #expect(result.deletedExportCount == 0)
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("2024-01-01.md").path))
        #expect(FileManager.default.fileExists(atPath: root.appendingPathComponent("stats/2024-01.json").path))
    }
}
