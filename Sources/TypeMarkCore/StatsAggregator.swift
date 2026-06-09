import Foundation

public struct StatsAggregator: Sendable {
    public init() {}

    public func dailyStats(
        for date: Date,
        segments: [TextSegment],
        pauses: [PauseInterval],
        skippedSegmentCount: Int = 0
    ) -> DailyStats {
        let wordCount = segments.reduce(0) { total, segment in
            total + segment.text
                .split(whereSeparator: { $0.isWhitespace || $0.isNewline })
                .count
        }

        var appDistribution: [String: Int] = [:]
        var longestInputSessionSeconds: TimeInterval = 0

        for segment in segments {
            let duration = max(0, segment.endedAt.timeIntervalSince(segment.startedAt))
            let minutes = Int(ceil(duration / 60))
            appDistribution[segment.appName, default: 0] += minutes
            longestInputSessionSeconds = max(longestInputSessionSeconds, duration)
        }

        let activeMinutes = appDistribution.values.reduce(0, +)
        let pauseDurationSeconds = pauses.reduce(0) { total, pause in
            total + max(0, pause.endedAt.timeIntervalSince(pause.startedAt))
        }
        let filteredSegmentCount = segments.reduce(0) { $0 + $1.filteredCount }

        return DailyStats(
            date: date,
            wordCount: wordCount,
            activeMinutes: activeMinutes,
            appDistribution: appDistribution,
            longestInputSessionSeconds: longestInputSessionSeconds,
            pauseDurationSeconds: pauseDurationSeconds,
            filteredSegmentCount: filteredSegmentCount,
            skippedSegmentCount: skippedSegmentCount
        )
    }
}

public struct StatsStore: Sendable {
    private let rootDirectory: URL

    public init(rootDirectory: URL) {
        self.rootDirectory = rootDirectory
    }

    public func writeMonthlyStats(
        _ stats: [DailyStats],
        monthContaining date: Date,
        mergePolicy: StatsMergePolicy = .replace
    ) throws -> URL {
        let statsDirectory = rootDirectory.appendingPathComponent("stats", isDirectory: true)
        try FileManager.default.createDirectory(at: statsDirectory, withIntermediateDirectories: true)

        let url = statsDirectory
            .appendingPathComponent(TypeMarkDateFormatting.monthFormatter.string(from: date))
            .appendingPathExtension("json")

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .formatted(TypeMarkDateFormatting.dayFormatter)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(TypeMarkDateFormatting.dayFormatter)

        var statsByDay: [String: DailyStats] = [:]
        if FileManager.default.fileExists(atPath: url.path) {
            let existingData = try Data(contentsOf: url)
            let existingStats = try decoder.decode([DailyStats].self, from: existingData)
            for stat in existingStats {
                statsByDay[TypeMarkDateFormatting.dayFormatter.string(from: stat.date)] = stat
            }
        }

        for stat in stats {
            let day = TypeMarkDateFormatting.dayFormatter.string(from: stat.date)
            if stat.isEmpty, let existing = statsByDay[day], !existing.isEmpty {
                continue
            }
            if mergePolicy == .increment, let existing = statsByDay[day], !existing.isEmpty, !stat.isEmpty {
                statsByDay[day] = existing.mergingIncrement(stat)
                continue
            }
            statsByDay[day] = stat
        }

        let mergedStats = statsByDay
            .keys
            .sorted()
            .compactMap { statsByDay[$0] }

        let data = try encoder.encode(mergedStats)
        try data.write(to: url, options: .atomic)
        return url
    }

    public func readMonthlyStats(monthContaining date: Date) throws -> [DailyStats] {
        let url = rootDirectory
            .appendingPathComponent("stats", isDirectory: true)
            .appendingPathComponent(TypeMarkDateFormatting.monthFormatter.string(from: date))
            .appendingPathExtension("json")

        guard FileManager.default.fileExists(atPath: url.path) else {
            return []
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(TypeMarkDateFormatting.dayFormatter)
        return try decoder.decode([DailyStats].self, from: Data(contentsOf: url))
    }

    public func monthlySummary(monthContaining date: Date) throws -> MonthlyStatsSummary {
        let stats = try readMonthlyStats(monthContaining: date)
        var appDistribution: [String: Int] = [:]
        var longestInputSessionSeconds: TimeInterval = 0

        for stat in stats {
            for (appName, minutes) in stat.appDistribution {
                appDistribution[appName, default: 0] += minutes
            }
            longestInputSessionSeconds = max(longestInputSessionSeconds, stat.longestInputSessionSeconds)
        }

        return MonthlyStatsSummary(
            month: TypeMarkDateFormatting.monthFormatter.string(from: date),
            dayCount: stats.count,
            totalWordCount: stats.reduce(0) { $0 + $1.wordCount },
            totalActiveMinutes: stats.reduce(0) { $0 + $1.activeMinutes },
            totalPauseDurationSeconds: stats.reduce(0) { $0 + $1.pauseDurationSeconds },
            totalFilteredSegmentCount: stats.reduce(0) { $0 + $1.filteredSegmentCount },
            totalSkippedSegmentCount: stats.reduce(0) { $0 + $1.skippedSegmentCount },
            longestInputSessionSeconds: longestInputSessionSeconds,
            appDistribution: appDistribution
        )
    }
}

public enum StatsMergePolicy: Sendable {
    case replace
    case increment
}

private extension DailyStats {
    var isEmpty: Bool {
        wordCount == 0 &&
            activeMinutes == 0 &&
            appDistribution.isEmpty &&
            longestInputSessionSeconds == 0 &&
            pauseDurationSeconds == 0 &&
            filteredSegmentCount == 0 &&
            skippedSegmentCount == 0
    }

    func mergingIncrement(_ increment: DailyStats) -> DailyStats {
        var appDistribution = self.appDistribution
        for (appName, minutes) in increment.appDistribution {
            appDistribution[appName, default: 0] += minutes
        }

        return DailyStats(
            date: date,
            wordCount: wordCount + increment.wordCount,
            activeMinutes: activeMinutes + increment.activeMinutes,
            appDistribution: appDistribution,
            longestInputSessionSeconds: max(longestInputSessionSeconds, increment.longestInputSessionSeconds),
            pauseDurationSeconds: pauseDurationSeconds + increment.pauseDurationSeconds,
            filteredSegmentCount: filteredSegmentCount + increment.filteredSegmentCount,
            skippedSegmentCount: skippedSegmentCount + increment.skippedSegmentCount
        )
    }
}
