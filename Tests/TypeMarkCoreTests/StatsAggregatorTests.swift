import Foundation
import Testing
@testable import TypeMarkCore

struct StatsAggregatorTests {
    @Test func aggregatesProductivityStatsFromSegmentsAndPauses() {
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        let segments = [
            TextSegment(
                appName: "Cursor",
                windowTitle: "Code",
                startedAt: day,
                endedAt: day.addingTimeInterval(600),
                text: "hello world",
                filteredCount: 1
            ),
            TextSegment(
                appName: "Notes",
                windowTitle: "Plan",
                startedAt: day.addingTimeInterval(1_200),
                endedAt: day.addingTimeInterval(1_500),
                text: "one two three",
                filteredCount: 0
            )
        ]

        let stats = StatsAggregator().dailyStats(
            for: day,
            segments: segments,
            pauses: [PauseInterval(startedAt: day.addingTimeInterval(700), endedAt: day.addingTimeInterval(760))],
            skippedSegmentCount: 2
        )

        #expect(stats.wordCount == 5)
        #expect(stats.activeMinutes == 15)
        #expect(stats.appDistribution == ["Cursor": 10, "Notes": 5])
        #expect(stats.longestInputSessionSeconds == 600)
        #expect(stats.pauseDurationSeconds == 60)
        #expect(stats.filteredSegmentCount == 1)
        #expect(stats.skippedSegmentCount == 2)
    }

    @Test func writesMonthlyStatsJson() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = StatsStore(rootDirectory: temporaryDirectory)
        let day = Date(timeIntervalSince1970: 1_704_067_200)
        let stats = DailyStats(
            date: day,
            wordCount: 5,
            activeMinutes: 15,
            appDistribution: ["Cursor": 10, "Notes": 5],
            longestInputSessionSeconds: 600,
            pauseDurationSeconds: 60,
            filteredSegmentCount: 1
        )

        let url = try writer.writeMonthlyStats([stats], monthContaining: day)
        let json = try String(contentsOf: url, encoding: .utf8)

        #expect(url.lastPathComponent == "2024-01.json")
        #expect(json.contains("\"wordCount\" : 5"))
        #expect(json.contains("\"Cursor\" : 10"))
    }

    @Test func monthlyStatsPreservesExistingDaysAndReplacesMatchingDay() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = StatsStore(rootDirectory: temporaryDirectory)
        let januaryFirst = Date(timeIntervalSince1970: 1_704_067_200)
        let januarySecond = januaryFirst.addingTimeInterval(86_400)

        _ = try writer.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 1,
                activeMinutes: 1,
                appDistribution: ["Notes": 1],
                longestInputSessionSeconds: 60,
                pauseDurationSeconds: 0,
                filteredSegmentCount: 0
            )
        ], monthContaining: januaryFirst)

        _ = try writer.writeMonthlyStats([
            DailyStats(
                date: januarySecond,
                wordCount: 2,
                activeMinutes: 2,
                appDistribution: ["Cursor": 2],
                longestInputSessionSeconds: 120,
                pauseDurationSeconds: 0,
                filteredSegmentCount: 0
            )
        ], monthContaining: januarySecond)

        let url = try writer.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 3,
                activeMinutes: 3,
                appDistribution: ["Notes": 3],
                longestInputSessionSeconds: 180,
                pauseDurationSeconds: 0,
                filteredSegmentCount: 0
            )
        ], monthContaining: januarySecond)

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(TypeMarkDateFormatting.dayFormatter)
        let stats = try decoder.decode([DailyStats].self, from: data)

        #expect(stats.map { TypeMarkDateFormatting.dayFormatter.string(from: $0.date) } == [
            "2024-01-01",
            "2024-01-02"
        ])
        #expect(stats.map(\.wordCount) == [3, 2])
    }

    @Test func emptyStatsDoesNotReplaceExistingSameDayStats() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = StatsStore(rootDirectory: temporaryDirectory)
        let januaryFirst = Date(timeIntervalSince1970: 1_704_067_200)

        _ = try writer.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 9,
                activeMinutes: 9,
                appDistribution: ["Notes": 9],
                longestInputSessionSeconds: 540,
                pauseDurationSeconds: 0,
                filteredSegmentCount: 0
            )
        ], monthContaining: januaryFirst)

        let url = try writer.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 0,
                activeMinutes: 0,
                appDistribution: [:],
                longestInputSessionSeconds: 0,
                pauseDurationSeconds: 0,
                filteredSegmentCount: 0
            )
        ], monthContaining: januaryFirst)

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(TypeMarkDateFormatting.dayFormatter)
        let stats = try decoder.decode([DailyStats].self, from: data)

        #expect(stats.count == 1)
        #expect(stats[0].wordCount == 9)
        #expect(stats[0].activeMinutes == 9)
    }

    @Test func sameDayStatsMergeAsIncrementWhenBothExistingAndNewAreNonEmpty() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let writer = StatsStore(rootDirectory: temporaryDirectory)
        let januaryFirst = Date(timeIntervalSince1970: 1_704_067_200)

        _ = try writer.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 2,
                activeMinutes: 1,
                appDistribution: ["Notes": 1],
                longestInputSessionSeconds: 60,
                pauseDurationSeconds: 5,
                filteredSegmentCount: 1
            )
        ], monthContaining: januaryFirst)

        let url = try writer.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 3,
                activeMinutes: 2,
                appDistribution: ["Cursor": 2],
                longestInputSessionSeconds: 120,
                pauseDurationSeconds: 7,
                filteredSegmentCount: 2
            )
        ], monthContaining: januaryFirst, mergePolicy: .increment)

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(TypeMarkDateFormatting.dayFormatter)
        let stats = try decoder.decode([DailyStats].self, from: data)

        #expect(stats.count == 1)
        #expect(stats[0].wordCount == 5)
        #expect(stats[0].activeMinutes == 3)
        #expect(stats[0].appDistribution == ["Notes": 1, "Cursor": 2])
        #expect(stats[0].longestInputSessionSeconds == 120)
        #expect(stats[0].pauseDurationSeconds == 12)
        #expect(stats[0].filteredSegmentCount == 3)
    }

    @Test func readsMonthlyProductivitySummary() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = StatsStore(rootDirectory: temporaryDirectory)
        let januaryFirst = Date(timeIntervalSince1970: 1_704_067_200)
        let januarySecond = januaryFirst.addingTimeInterval(86_400)

        _ = try store.writeMonthlyStats([
            DailyStats(
                date: januaryFirst,
                wordCount: 10,
                activeMinutes: 5,
                appDistribution: ["Notes": 3, "Cursor": 2],
                longestInputSessionSeconds: 120,
                pauseDurationSeconds: 30,
                filteredSegmentCount: 1,
                skippedSegmentCount: 4
            ),
            DailyStats(
                date: januarySecond,
                wordCount: 20,
                activeMinutes: 7,
                appDistribution: ["Cursor": 7],
                longestInputSessionSeconds: 300,
                pauseDurationSeconds: 45,
                filteredSegmentCount: 2,
                skippedSegmentCount: 5
            )
        ], monthContaining: januaryFirst)

        let summary = try store.monthlySummary(monthContaining: januaryFirst)

        #expect(summary.month == "2024-01")
        #expect(summary.dayCount == 2)
        #expect(summary.totalWordCount == 30)
        #expect(summary.totalActiveMinutes == 12)
        #expect(summary.totalPauseDurationSeconds == 75)
        #expect(summary.totalFilteredSegmentCount == 3)
        #expect(summary.totalSkippedSegmentCount == 9)
        #expect(summary.longestInputSessionSeconds == 300)
        #expect(summary.appDistribution == ["Notes": 3, "Cursor": 9])
    }

    @Test func readsLegacyMonthlyStatsWithoutSkippedSegmentCount() throws {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let statsDirectory = temporaryDirectory.appendingPathComponent("stats", isDirectory: true)
        try FileManager.default.createDirectory(at: statsDirectory, withIntermediateDirectories: true)
        try """
        [
          {
            "activeMinutes" : 5,
            "appDistribution" : {
              "Notes" : 5
            },
            "date" : "2024-01-01",
            "filteredSegmentCount" : 1,
            "longestInputSessionSeconds" : 120,
            "pauseDurationSeconds" : 30,
            "wordCount" : 10
          }
        ]
        """.write(
            to: statsDirectory.appendingPathComponent("2024-01.json"),
            atomically: true,
            encoding: .utf8
        )

        let summary = try StatsStore(rootDirectory: temporaryDirectory)
            .monthlySummary(monthContaining: Date(timeIntervalSince1970: 1_704_067_200))

        #expect(summary.totalWordCount == 10)
        #expect(summary.totalFilteredSegmentCount == 1)
        #expect(summary.totalSkippedSegmentCount == 0)
    }
}
