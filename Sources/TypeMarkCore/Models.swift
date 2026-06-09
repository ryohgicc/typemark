import Foundation

public struct TextSegment: Codable, Equatable, Sendable {
    public let appName: String
    public let windowTitle: String?
    public let startedAt: Date
    public let endedAt: Date
    public let text: String
    public let filteredCount: Int

    public init(
        appName: String,
        windowTitle: String?,
        startedAt: Date,
        endedAt: Date,
        text: String,
        filteredCount: Int
    ) {
        self.appName = appName
        self.windowTitle = windowTitle
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.text = text
        self.filteredCount = filteredCount
    }
}

public struct PauseInterval: Codable, Equatable, Sendable {
    public let startedAt: Date
    public let endedAt: Date

    public init(startedAt: Date, endedAt: Date) {
        self.startedAt = startedAt
        self.endedAt = endedAt
    }
}

public struct DailyStats: Codable, Equatable, Sendable {
    public let date: Date
    public let wordCount: Int
    public let activeMinutes: Int
    public let appDistribution: [String: Int]
    public let longestInputSessionSeconds: TimeInterval
    public let pauseDurationSeconds: TimeInterval
    public let filteredSegmentCount: Int
    public let skippedSegmentCount: Int

    enum CodingKeys: String, CodingKey {
        case date
        case wordCount
        case activeMinutes
        case appDistribution
        case longestInputSessionSeconds
        case pauseDurationSeconds
        case filteredSegmentCount
        case skippedSegmentCount
    }

    public init(
        date: Date,
        wordCount: Int,
        activeMinutes: Int,
        appDistribution: [String: Int],
        longestInputSessionSeconds: TimeInterval,
        pauseDurationSeconds: TimeInterval,
        filteredSegmentCount: Int,
        skippedSegmentCount: Int = 0
    ) {
        self.date = date
        self.wordCount = wordCount
        self.activeMinutes = activeMinutes
        self.appDistribution = appDistribution
        self.longestInputSessionSeconds = longestInputSessionSeconds
        self.pauseDurationSeconds = pauseDurationSeconds
        self.filteredSegmentCount = filteredSegmentCount
        self.skippedSegmentCount = skippedSegmentCount
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.date = try container.decode(Date.self, forKey: .date)
        self.wordCount = try container.decode(Int.self, forKey: .wordCount)
        self.activeMinutes = try container.decode(Int.self, forKey: .activeMinutes)
        self.appDistribution = try container.decode([String: Int].self, forKey: .appDistribution)
        self.longestInputSessionSeconds = try container.decode(TimeInterval.self, forKey: .longestInputSessionSeconds)
        self.pauseDurationSeconds = try container.decode(TimeInterval.self, forKey: .pauseDurationSeconds)
        self.filteredSegmentCount = try container.decode(Int.self, forKey: .filteredSegmentCount)
        self.skippedSegmentCount = try container.decodeIfPresent(Int.self, forKey: .skippedSegmentCount) ?? 0
    }
}

public struct PersistedDay: Equatable, Sendable {
    public let date: Date
    public let markdownURL: URL
    public let statsURL: URL
    public let stats: DailyStats
    public let segmentCount: Int

    public init(date: Date, markdownURL: URL, statsURL: URL, stats: DailyStats, segmentCount: Int) {
        self.date = date
        self.markdownURL = markdownURL
        self.statsURL = statsURL
        self.stats = stats
        self.segmentCount = segmentCount
    }
}

public struct MonthlyStatsSummary: Equatable, Sendable {
    public let month: String
    public let dayCount: Int
    public let totalWordCount: Int
    public let totalActiveMinutes: Int
    public let totalPauseDurationSeconds: TimeInterval
    public let totalFilteredSegmentCount: Int
    public let totalSkippedSegmentCount: Int
    public let longestInputSessionSeconds: TimeInterval
    public let appDistribution: [String: Int]

    public init(
        month: String,
        dayCount: Int,
        totalWordCount: Int,
        totalActiveMinutes: Int,
        totalPauseDurationSeconds: TimeInterval,
        totalFilteredSegmentCount: Int,
        totalSkippedSegmentCount: Int = 0,
        longestInputSessionSeconds: TimeInterval,
        appDistribution: [String: Int]
    ) {
        self.month = month
        self.dayCount = dayCount
        self.totalWordCount = totalWordCount
        self.totalActiveMinutes = totalActiveMinutes
        self.totalPauseDurationSeconds = totalPauseDurationSeconds
        self.totalFilteredSegmentCount = totalFilteredSegmentCount
        self.totalSkippedSegmentCount = totalSkippedSegmentCount
        self.longestInputSessionSeconds = longestInputSessionSeconds
        self.appDistribution = appDistribution
    }
}
