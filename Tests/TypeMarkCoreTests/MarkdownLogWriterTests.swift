import Foundation
import Testing
@testable import TypeMarkCore

struct MarkdownLogWriterTests {
    @Test func dailyMarkdownIncludesFrontMatterAndAppSections() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = MarkdownLogWriter(rootDirectory: temporaryDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        let segment = TextSegment(
            appName: "Cursor",
            windowTitle: "TypeMark",
            startedAt: day,
            endedAt: day.addingTimeInterval(600),
            text: "hello world",
            filteredCount: 1
        )
        let stats = DailyStats(
            date: day,
            wordCount: 2,
            activeMinutes: 10,
            appDistribution: ["Cursor": 10],
            longestInputSessionSeconds: 600,
            pauseDurationSeconds: 0,
            filteredSegmentCount: 1
        )

        let url = try writer.writeDailyLog(date: day, segments: [segment], stats: stats)
        let markdown = try String(contentsOf: url, encoding: .utf8)

        #expect(url.lastPathComponent == "2024-01-01.md")
        #expect(markdown.contains("date: 2024-01-01"))
        #expect(markdown.contains("wordCount: 2"))
        #expect(markdown.contains("activeMinutes: 10"))
        #expect(markdown.contains("filteredSegmentCount: 1"))
        #expect(markdown.contains("## 00:00-00:10 - Cursor"))
        #expect(markdown.contains("hello world"))
    }

    @Test func dailyMarkdownQuotesAppDistributionKeys() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = MarkdownLogWriter(rootDirectory: temporaryDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        let stats = DailyStats(
            date: day,
            wordCount: 0,
            activeMinutes: 3,
            appDistribution: [
                "Visual Studio Code": 2,
                "Foo: Bar": 1
            ],
            longestInputSessionSeconds: 60,
            pauseDurationSeconds: 0,
            filteredSegmentCount: 0
        )

        let url = try writer.writeDailyLog(date: day, segments: [], stats: stats)
        let markdown = try String(contentsOf: url, encoding: .utf8)

        #expect(markdown.contains("  \"Visual Studio Code\": 2"))
        #expect(markdown.contains("  \"Foo: Bar\": 1"))
        #expect(!markdown.contains("  Visual Studio Code: 2"))
        #expect(!markdown.contains("  Foo: Bar: 1"))
    }

    @Test func dailyMarkdownEscapesQuotedAppDistributionKeys() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = MarkdownLogWriter(rootDirectory: temporaryDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        let stats = DailyStats(
            date: day,
            wordCount: 0,
            activeMinutes: 1,
            appDistribution: [
                #"Dev "Preview" \ Beta"#: 1
            ],
            longestInputSessionSeconds: 60,
            pauseDurationSeconds: 0,
            filteredSegmentCount: 0
        )

        let url = try writer.writeDailyLog(date: day, segments: [], stats: stats)
        let markdown = try String(contentsOf: url, encoding: .utf8)

        #expect(markdown.contains(#"  "Dev \"Preview\" \\ Beta": 1"#))
    }

    @Test func emptySegmentWritePreservesExistingDailyMarkdown() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = MarkdownLogWriter(rootDirectory: temporaryDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
        let existingURL = temporaryDirectory.appendingPathComponent("2024-01-01.md")
        let existingMarkdown = "existing words must stay"
        try existingMarkdown.write(to: existingURL, atomically: true, encoding: .utf8)
        let emptyStats = DailyStats(
            date: day,
            wordCount: 0,
            activeMinutes: 0,
            appDistribution: [:],
            longestInputSessionSeconds: 0,
            pauseDurationSeconds: 0,
            filteredSegmentCount: 0
        )

        let url = try writer.writeDailyLog(date: day, segments: [], stats: emptyStats)
        let markdown = try String(contentsOf: url, encoding: .utf8)

        #expect(markdown == existingMarkdown)
    }

    @Test func nonEmptySegmentWriteAppendsToExistingDailyMarkdown() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = MarkdownLogWriter(rootDirectory: temporaryDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        let existingSegment = TextSegment(
            appName: "Notes",
            windowTitle: "Morning",
            startedAt: day,
            endedAt: day.addingTimeInterval(60),
            text: "first words",
            filteredCount: 0
        )
        let existingStats = DailyStats(
            date: day,
            wordCount: 2,
            activeMinutes: 1,
            appDistribution: ["Notes": 1],
            longestInputSessionSeconds: 60,
            pauseDurationSeconds: 0,
            filteredSegmentCount: 0
        )
        let newSegment = TextSegment(
            appName: "Cursor",
            windowTitle: "Evening",
            startedAt: day.addingTimeInterval(3_600),
            endedAt: day.addingTimeInterval(3_660),
            text: "second words",
            filteredCount: 0
        )
        let combinedStats = DailyStats(
            date: day,
            wordCount: 4,
            activeMinutes: 2,
            appDistribution: ["Notes": 1, "Cursor": 1],
            longestInputSessionSeconds: 60,
            pauseDurationSeconds: 0,
            filteredSegmentCount: 0
        )

        _ = try writer.writeDailyLog(date: day, segments: [existingSegment], stats: existingStats)
        let url = try writer.writeDailyLog(date: day, segments: [newSegment], stats: combinedStats)
        let markdown = try String(contentsOf: url, encoding: .utf8)

        #expect(markdown.contains("first words"))
        #expect(markdown.contains("second words"))
        #expect(markdown.contains("wordCount: 4"))
    }
}
