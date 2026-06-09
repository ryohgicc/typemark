import Foundation
import Testing
@testable import TypeMarkCore

struct TypeMarkRecorderTests {
    @Test func appChangesCreateSeparateSegments() {
        let recorder = TypeMarkRecorder(rootDirectory: temporaryDirectory())
        let start = Date(timeIntervalSince1970: 1_704_067_200)

        recorder.record(.character("h"), appName: "Cursor", windowTitle: "Code", at: start)
        recorder.record(.character("e"), appName: "Cursor", windowTitle: "Code", at: start.addingTimeInterval(1))
        recorder.record(.character("x"), appName: "Notes", windowTitle: "Plan", at: start.addingTimeInterval(2))
        recorder.flush(at: start.addingTimeInterval(3))

        #expect(recorder.recordedSegments.map(\.appName) == ["Cursor", "Notes"])
        #expect(recorder.recordedSegments.map(\.text) == ["he", "x"])
    }

    @Test func dayChangesCreateSeparateSegmentsInSameAppAndWindow() {
        let recorder = TypeMarkRecorder(rootDirectory: temporaryDirectory())
        let januaryFirstLate = Date(timeIntervalSince1970: 1_704_153_599)
        let januarySecondEarly = Date(timeIntervalSince1970: 1_704_153_600)

        recorder.record(.character("a"), appName: "Notes", windowTitle: "Daily", at: januaryFirstLate)
        recorder.record(.character("b"), appName: "Notes", windowTitle: "Daily", at: januarySecondEarly)
        recorder.flush(at: januarySecondEarly.addingTimeInterval(1))

        #expect(recorder.recordedSegments.map(\.text) == ["a", "b"])
        #expect(recorder.recordedSegments.map { TypeMarkDateFormatting.dayFormatter.string(from: $0.startedAt) } == [
            "2024-01-01",
            "2024-01-02"
        ])
    }

    @Test func pausingPreventsNewTextFromBeingRecorded() {
        let recorder = TypeMarkRecorder(rootDirectory: temporaryDirectory())
        let start = Date(timeIntervalSince1970: 1_704_067_200)

        recorder.record(.character("a"), appName: "Notes", windowTitle: "Daily", at: start)
        recorder.pause(at: start.addingTimeInterval(1))
        recorder.record(.character("b"), appName: "Notes", windowTitle: "Daily", at: start.addingTimeInterval(2))
        recorder.resume(at: start.addingTimeInterval(62))
        recorder.record(.character("c"), appName: "Notes", windowTitle: "Daily", at: start.addingTimeInterval(63))
        recorder.flush(at: start.addingTimeInterval(64))

        #expect(recorder.recordedSegments.map(\.text) == ["a", "c"])
        #expect(recorder.recordedPauses == [
            PauseInterval(startedAt: start.addingTimeInterval(1), endedAt: start.addingTimeInterval(62))
        ])
    }

    @Test func persistDayFlushesCurrentSegmentBeforeWritingFiles() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)

        recorder.record(.character("h"), appName: "Notes", windowTitle: "Daily", at: day)
        recorder.record(.character("i"), appName: "Notes", windowTitle: "Daily", at: day.addingTimeInterval(1))

        let result = try recorder.persistDay(containing: day)

        let markdownURL = rootDirectory.appendingPathComponent("2024-01-01.md")
        let statsURL = rootDirectory.appendingPathComponent("stats/2024-01.json")
        let markdown = try String(contentsOf: markdownURL, encoding: .utf8)
        let stats = try String(contentsOf: statsURL, encoding: .utf8)

        #expect(result.markdownURL == markdownURL)
        #expect(result.statsURL == statsURL)
        #expect(result.stats.wordCount == 1)
        #expect(markdown.contains("hi"))
        #expect(stats.contains("\"wordCount\" : 1"))
    }

    @Test func persistDayWritesOnlySegmentsForRequestedDay() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let januaryFirst = Date(timeIntervalSince1970: 1_704_067_200)
        let januarySecond = januaryFirst.addingTimeInterval(86_400)

        recorder.record(.character("a"), appName: "Notes", windowTitle: "One", at: januaryFirst)
        recorder.flush(at: januaryFirst.addingTimeInterval(1))
        recorder.record(.character("b"), appName: "Notes", windowTitle: "Two", at: januarySecond)
        recorder.flush(at: januarySecond.addingTimeInterval(1))

        try recorder.persistDay(containing: januaryFirst)
        try recorder.persistDay(containing: januarySecond)

        let firstMarkdown = try String(
            contentsOf: rootDirectory.appendingPathComponent("2024-01-01.md"),
            encoding: .utf8
        )
        let secondMarkdown = try String(
            contentsOf: rootDirectory.appendingPathComponent("2024-01-02.md"),
            encoding: .utf8
        )

        #expect(firstMarkdown.contains("\na\n"))
        #expect(!firstMarkdown.contains("\nb\n"))
        #expect(secondMarkdown.contains("\nb\n"))
        #expect(!secondMarkdown.contains("\na\n"))
    }

    @Test func persistDayFiltersPausesToRequestedDayStats() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let januaryFirst = Date(timeIntervalSince1970: 1_704_067_200)
        let januarySecond = januaryFirst.addingTimeInterval(86_400)

        recorder.pause(at: januaryFirst.addingTimeInterval(10))
        recorder.resume(at: januaryFirst.addingTimeInterval(70))
        recorder.pause(at: januarySecond.addingTimeInterval(10))
        recorder.resume(at: januarySecond.addingTimeInterval(130))

        try recorder.persistDay(containing: januaryFirst)

        let stats = try String(
            contentsOf: rootDirectory.appendingPathComponent("stats/2024-01.json"),
            encoding: .utf8
        )

        #expect(stats.contains("\"pauseDurationSeconds\" : 60"))
        #expect(!stats.contains("\"pauseDurationSeconds\" : 180"))
    }

    @Test func diagnosticSampleWritesMarkdownAndStatsImmediately() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)

        let result = try recorder.writeDiagnosticSample(at: day)

        let markdown = try String(
            contentsOf: rootDirectory.appendingPathComponent("2024-01-01.md"),
            encoding: .utf8
        )
        let stats = try String(
            contentsOf: rootDirectory.appendingPathComponent("stats/2024-01.json"),
            encoding: .utf8
        )

        #expect(markdown.contains("TypeMark diagnostic sample"))
        #expect(markdown.contains("## 00:00-00:00 - TypeMark Diagnostics"))
        #expect(stats.contains("\"wordCount\" : 3"))
        #expect(result.stats.wordCount == 3)
    }

    @Test func skippedHighRiskInputCountsWithoutPersistingContent() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)

        recorder.record(.character("hunter2"), appName: "1Password", windowTitle: "Login", at: day)

        let result = try recorder.persistDay(containing: day)
        let markdown = try String(
            contentsOf: rootDirectory.appendingPathComponent("2024-01-01.md"),
            encoding: .utf8
        )
        let stats = try String(
            contentsOf: rootDirectory.appendingPathComponent("stats/2024-01.json"),
            encoding: .utf8
        )

        #expect(result.stats.skippedSegmentCount == 1)
        #expect(markdown.contains("skippedSegmentCount: 1"))
        #expect(stats.contains("\"skippedSegmentCount\" : 1"))
        #expect(!markdown.contains("hunter2"))
        #expect(!stats.contains("hunter2"))
    }

    @Test func skippedHighRiskInputCountsSegmentsNotKeypresses() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)

        recorder.record(.character("h"), appName: "1Password", windowTitle: "Login", at: day)
        recorder.record(.character("u"), appName: "1Password", windowTitle: "Login", at: day.addingTimeInterval(1))
        recorder.record(.character("x"), appName: "Bitwarden", windowTitle: "Vault", at: day.addingTimeInterval(2))

        let result = try recorder.persistDay(containing: day)
        let markdown = try String(
            contentsOf: rootDirectory.appendingPathComponent("2024-01-01.md"),
            encoding: .utf8
        )

        #expect(result.stats.skippedSegmentCount == 2)
        #expect(markdown.contains("skippedSegmentCount: 2"))
        #expect(!markdown.contains("hu"))
        #expect(!markdown.contains("x"))
    }

    @Test func skippedHighRiskInputCountsSeparateSegmentsAcrossDays() throws {
        let rootDirectory = temporaryDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        let januaryFirstLate = Date(timeIntervalSince1970: 1_704_153_599)
        let januarySecondEarly = Date(timeIntervalSince1970: 1_704_153_600)

        recorder.record(.character("a"), appName: "1Password", windowTitle: "Login", at: januaryFirstLate)
        recorder.record(.character("b"), appName: "1Password", windowTitle: "Login", at: januarySecondEarly)

        let first = try recorder.persistDay(containing: januaryFirstLate)
        let second = try recorder.persistDay(containing: januarySecondEarly)

        #expect(first.stats.skippedSegmentCount == 1)
        #expect(second.stats.skippedSegmentCount == 1)
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }
}
