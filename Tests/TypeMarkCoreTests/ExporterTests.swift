import Foundation
import Testing
@testable import TypeMarkCore

struct ExporterTests {
    @Test func exportsSelectedDateRangeWithRedaction() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let logsDirectory = temporaryDirectory.appendingPathComponent("logs", isDirectory: true)
        let exportDirectory = temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        try "token sk-1234567890abcdef1234567890abcdef\nkeep this".write(
            to: logsDirectory.appendingPathComponent("2024-01-01.md"),
            atomically: true,
            encoding: .utf8
        )
        try "outside range".write(
            to: logsDirectory.appendingPathComponent("2024-01-03.md"),
            atomically: true,
            encoding: .utf8
        )

        let exporter = MarkdownExporter(logsDirectory: logsDirectory, exportDirectory: exportDirectory)
        let urls = try exporter.export(
            from: Date(timeIntervalSince1970: 1_704_067_200),
            through: Date(timeIntervalSince1970: 1_704_153_600),
            redaction: .basic
        )

        #expect(urls.map(\.lastPathComponent) == ["2024-01-01.md"])
        let exported = try String(contentsOf: urls[0], encoding: .utf8)
        #expect(!exported.contains("sk-1234567890abcdef1234567890abcdef"))
        #expect(exported.contains("[REDACTED:token]"))
        #expect(exported.contains("keep this"))
    }

    @Test func exportResultPreservesSensitiveContentWhenRedactionIsNone() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let logsDirectory = temporaryDirectory.appendingPathComponent("logs", isDirectory: true)
        let exportDirectory = temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        try "token sk-1234567890abcdef1234567890abcdef".write(
            to: logsDirectory.appendingPathComponent("2024-01-01.md"),
            atomically: true,
            encoding: .utf8
        )

        let exporter = MarkdownExporter(logsDirectory: logsDirectory, exportDirectory: exportDirectory)
        let result = try exporter.export(
            from: Date(timeIntervalSince1970: 1_704_067_200),
            through: Date(timeIntervalSince1970: 1_704_067_200),
            format: .markdown,
            redaction: .none
        )

        guard case let .markdown(urls) = result else {
            Issue.record("Expected markdown export")
            return
        }
        let exported = try String(contentsOf: urls[0], encoding: .utf8)
        #expect(exported.contains("sk-1234567890abcdef1234567890abcdef"))
        #expect(!exported.contains("[REDACTED:token]"))
    }

    @Test func exportsSelectedDateRangeAsZipArchive() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let logsDirectory = temporaryDirectory.appendingPathComponent("logs", isDirectory: true)
        let exportDirectory = temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        try "first".write(
            to: logsDirectory.appendingPathComponent("2024-01-01.md"),
            atomically: true,
            encoding: .utf8
        )
        try "second".write(
            to: logsDirectory.appendingPathComponent("2024-01-02.md"),
            atomically: true,
            encoding: .utf8
        )

        let exporter = MarkdownExporter(logsDirectory: logsDirectory, exportDirectory: exportDirectory)
        let zipURL = try exporter.exportZip(
            from: Date(timeIntervalSince1970: 1_704_067_200),
            through: Date(timeIntervalSince1970: 1_704_153_600),
            redaction: .none
        )

        #expect(zipURL.lastPathComponent == "typemark-export-2024-01-01-to-2024-01-02.zip")
        #expect(FileManager.default.fileExists(atPath: zipURL.path))
        #expect((try FileManager.default.attributesOfItem(atPath: zipURL.path)[.size] as? Int ?? 0) > 0)
    }

    @Test func exportsSelectedDateRangeInRequestedMarkdownFormat() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let logsDirectory = temporaryDirectory.appendingPathComponent("logs", isDirectory: true)
        let exportDirectory = temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        try "first".write(
            to: logsDirectory.appendingPathComponent("2024-01-01.md"),
            atomically: true,
            encoding: .utf8
        )
        try "second".write(
            to: logsDirectory.appendingPathComponent("2024-01-02.md"),
            atomically: true,
            encoding: .utf8
        )

        let exporter = MarkdownExporter(logsDirectory: logsDirectory, exportDirectory: exportDirectory)
        let result = try exporter.export(
            from: Date(timeIntervalSince1970: 1_704_067_200),
            through: Date(timeIntervalSince1970: 1_704_153_600),
            format: .markdown,
            redaction: .none
        )

        #expect(result == .markdown([
            exportDirectory.appendingPathComponent("2024-01-01.md"),
            exportDirectory.appendingPathComponent("2024-01-02.md")
        ]))
    }

    @Test func zipExportReportsEmptyDateRange() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let logsDirectory = temporaryDirectory.appendingPathComponent("logs", isDirectory: true)
        let exportDirectory = temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)

        let exporter = MarkdownExporter(logsDirectory: logsDirectory, exportDirectory: exportDirectory)

        #expect(throws: ExportError.noLogsSelected) {
            try exporter.exportZip(
                from: Date(timeIntervalSince1970: 1_704_067_200),
                through: Date(timeIntervalSince1970: 1_704_153_600),
                redaction: .none
            )
        }
    }

    @Test func zipExportCleansStagingDirectoryWhenZipToolCannotLaunch() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let logsDirectory = temporaryDirectory.appendingPathComponent("logs", isDirectory: true)
        let exportDirectory = temporaryDirectory.appendingPathComponent("exports", isDirectory: true)
        try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        try "first".write(
            to: logsDirectory.appendingPathComponent("2024-01-01.md"),
            atomically: true,
            encoding: .utf8
        )

        let exporter = MarkdownExporter(
            logsDirectory: logsDirectory,
            exportDirectory: exportDirectory,
            zipExecutableURL: temporaryDirectory.appendingPathComponent("missing-zip")
        )

        #expect(throws: ExportError.zipLaunchFailed) {
            try exporter.exportZip(
                from: Date(timeIntervalSince1970: 1_704_067_200),
                through: Date(timeIntervalSince1970: 1_704_067_200),
                redaction: .none
            )
        }
        #expect(!FileManager.default.fileExists(atPath: exportDirectory.appendingPathComponent("typemark-export-staging").path))
    }
}
