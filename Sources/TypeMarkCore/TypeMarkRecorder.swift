import Foundation

public final class TypeMarkRecorder: @unchecked Sendable {
    private let privacyFilter: PrivacyFilter
    private let logWriter: MarkdownLogWriter
    private let statsStore: StatsStore
    private let statsAggregator: StatsAggregator
    private var reconstructor = TextReconstructor()
    private var segments: [TextSegment] = []
    private var pauses: [PauseInterval] = []
    private var currentPauseStart: Date?
    private var currentAppName: String?
    private var currentWindowTitle: String?
    private var currentSegmentStart: Date?
    private var persistedSegmentCountsByDay: [String: Int] = [:]
    private var persistedPauseCountsByDay: [String: Int] = [:]
    private var skippedCountsByDay: [String: Int] = [:]
    private var persistedSkippedCountsByDay: [String: Int] = [:]
    private var currentSkippedContext: SkippedContext?
    private var isPaused = false

    public init(rootDirectory: URL) {
        self.privacyFilter = PrivacyFilter()
        self.logWriter = MarkdownLogWriter(rootDirectory: rootDirectory)
        self.statsStore = StatsStore(rootDirectory: rootDirectory)
        self.statsAggregator = StatsAggregator()
    }

    public var recordedSegments: [TextSegment] {
        segments
    }

    public var recordedPauses: [PauseInterval] {
        pauses
    }

    public func pause(at date: Date = Date()) {
        guard !isPaused else { return }
        flush(at: date)
        isPaused = true
        currentPauseStart = date
    }

    public func resume(at date: Date = Date()) {
        guard isPaused else { return }
        if let currentPauseStart {
            pauses.append(PauseInterval(startedAt: currentPauseStart, endedAt: date))
        }
        currentPauseStart = nil
        isPaused = false
    }

    public func record(_ input: TextInput, appName: String, windowTitle: String?, at date: Date = Date()) {
        guard !isPaused else { return }
        guard !privacyFilter.shouldSkip(appName: appName, windowTitle: windowTitle) else {
            recordSkippedSegmentIfNeeded(appName: appName, windowTitle: windowTitle, at: date)
            return
        }
        currentSkippedContext = nil

        if shouldStartNewSegment(appName: appName, windowTitle: windowTitle, at: date) {
            flush(at: date)
        }

        if currentAppName == nil {
            currentAppName = appName
            currentWindowTitle = windowTitle
            currentSegmentStart = date
        }

        reconstructor.apply(input)
    }

    @discardableResult
    public func flush(at date: Date = Date()) -> TextSegment? {
        let rawText = reconstructor.drain()
        guard !rawText.isEmpty else { return nil }

        let filtered = privacyFilter.filter(rawText)
        guard !filtered.text.isEmpty else { return nil }

        let appName = currentAppName ?? "Unknown"
        let windowTitle = currentWindowTitle
        let startedAt = currentSegmentStart ?? date.addingTimeInterval(-max(1, Double(filtered.text.count)))
        let segment = TextSegment(
            appName: appName,
            windowTitle: windowTitle,
            startedAt: startedAt,
            endedAt: date,
            text: filtered.text,
            filteredCount: filtered.filteredCount
        )
        segments.append(segment)
        currentAppName = nil
        currentWindowTitle = nil
        currentSegmentStart = nil
        return segment
    }

    @discardableResult
    public func persistDay(containing date: Date = Date()) throws -> PersistedDay {
        flush(at: date)
        let daySegments = segments.filter { isSameDay($0.startedAt, as: date) }
        let dayPauses = pauses.filter { isSameDay($0.startedAt, as: date) }
        let dayKey = TypeMarkDateFormatting.dayFormatter.string(from: date)
        let newSegments = Array(daySegments.dropFirst(min(persistedSegmentCountsByDay[dayKey, default: 0], daySegments.count)))
        let newPauses = Array(dayPauses.dropFirst(min(persistedPauseCountsByDay[dayKey, default: 0], dayPauses.count)))
        let skippedCount = skippedCountsByDay[dayKey, default: 0]
        let newSkippedCount = max(0, skippedCount - persistedSkippedCountsByDay[dayKey, default: 0])
        let statsIncrement = statsAggregator.dailyStats(
            for: date,
            segments: newSegments,
            pauses: newPauses,
            skippedSegmentCount: newSkippedCount
        )
        let statsURL = try statsStore.writeMonthlyStats(
            [statsIncrement],
            monthContaining: date,
            mergePolicy: .increment
        )
        let stats = try mergedStats(for: date) ?? statsIncrement
        let markdownURL = try logWriter.writeDailyLog(date: date, segments: newSegments, stats: stats)
        persistedSegmentCountsByDay[dayKey] = daySegments.count
        persistedPauseCountsByDay[dayKey] = dayPauses.count
        persistedSkippedCountsByDay[dayKey] = skippedCount
        return PersistedDay(
            date: date,
            markdownURL: markdownURL,
            statsURL: statsURL,
            stats: stats,
            segmentCount: daySegments.count
        )
    }

    public func writeDiagnosticSample(at date: Date = Date()) throws -> PersistedDay {
        flush(at: date)
        let segment = TextSegment(
            appName: "TypeMark Diagnostics",
            windowTitle: "Diagnostic Write",
            startedAt: date,
            endedAt: date.addingTimeInterval(1),
            text: "TypeMark diagnostic sample",
            filteredCount: 0
        )
        segments.append(segment)
        return try persistDay(containing: date)
    }

    private func isSameDay(_ lhs: Date, as rhs: Date) -> Bool {
        TypeMarkDateFormatting.calendar.isDate(lhs, inSameDayAs: rhs)
    }

    private func mergedStats(for date: Date) throws -> DailyStats? {
        let dayKey = TypeMarkDateFormatting.dayFormatter.string(from: date)
        return try statsStore.readMonthlyStats(monthContaining: date)
            .first { TypeMarkDateFormatting.dayFormatter.string(from: $0.date) == dayKey }
    }

    private func shouldStartNewSegment(appName: String, windowTitle: String?, at date: Date) -> Bool {
        guard let currentAppName else { return false }
        if currentAppName != appName || currentWindowTitle != windowTitle {
            return true
        }
        guard let currentSegmentStart else { return false }
        return !isSameDay(currentSegmentStart, as: date)
    }

    private func recordSkippedSegmentIfNeeded(appName: String, windowTitle: String?, at date: Date) {
        let dayKey = TypeMarkDateFormatting.dayFormatter.string(from: date)
        let context = SkippedContext(dayKey: dayKey, appName: appName, windowTitle: windowTitle)
        guard currentSkippedContext != context else { return }
        currentSkippedContext = context
        skippedCountsByDay[dayKey, default: 0] += 1
    }
}

private struct SkippedContext: Equatable {
    let dayKey: String
    let appName: String
    let windowTitle: String?
}
