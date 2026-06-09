import Foundation
import Testing
@testable import TypeMarkCore

struct HealthStoreTests {
    @Test func summarizesLocalDataFiles() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let statsDirectory = root.appendingPathComponent("stats", isDirectory: true)
        let exportsDirectory = root.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: statsDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: exportsDirectory, withIntermediateDirectories: true)
        try "older".write(to: root.appendingPathComponent("2024-01-01.md"), atomically: true, encoding: .utf8)
        try "newer".write(to: root.appendingPathComponent("2024-01-02.md"), atomically: true, encoding: .utf8)
        try "{}".write(to: statsDirectory.appendingPathComponent("2024-01.json"), atomically: true, encoding: .utf8)
        try "zip".write(
            to: exportsDirectory.appendingPathComponent("typemark-export-2024-01-01-to-2024-01-02.zip"),
            atomically: true,
            encoding: .utf8
        )
        try "markdown".write(to: exportsDirectory.appendingPathComponent("2024-01-02.md"), atomically: true, encoding: .utf8)

        let summary = try TypeMarkHealthStore(rootDirectory: root).summary()

        #expect(summary.rootDirectory == root)
        #expect(summary.rootExists)
        #expect(summary.logCount == 2)
        #expect(summary.statsCount == 1)
        #expect(summary.exportCount == 2)
        #expect(summary.latestLogName == "2024-01-02.md")
    }

    @Test func missingRootReportsZeroCounts() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)

        let summary = try TypeMarkHealthStore(rootDirectory: root).summary()

        #expect(summary.rootDirectory == root)
        #expect(!summary.rootExists)
        #expect(summary.logCount == 0)
        #expect(summary.statsCount == 0)
        #expect(summary.exportCount == 0)
        #expect(summary.latestLogName == nil)
    }

    @Test func latestLogUsesLogDateRatherThanModificationTime() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let newerLog = root.appendingPathComponent("2024-01-02.md")
        let olderLog = root.appendingPathComponent("2024-01-01.md")
        try "newer by name".write(to: newerLog, atomically: true, encoding: .utf8)
        try "older by name".write(to: olderLog, atomically: true, encoding: .utf8)
        let earlierModificationTime = Date(timeIntervalSince1970: 1_704_067_200)
        let laterModificationTime = Date(timeIntervalSince1970: 1_704_240_000)
        try FileManager.default.setAttributes(
            [.modificationDate: earlierModificationTime],
            ofItemAtPath: newerLog.path
        )
        try FileManager.default.setAttributes(
            [.modificationDate: laterModificationTime],
            ofItemAtPath: olderLog.path
        )

        let summary = try TypeMarkHealthStore(rootDirectory: root).summary()

        #expect(summary.latestLogName == "2024-01-02.md")
    }
}
