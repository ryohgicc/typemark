import Foundation

public struct MarkdownLogWriter: Sendable {
    private let rootDirectory: URL

    public init(rootDirectory: URL) {
        self.rootDirectory = rootDirectory
    }

    public func writeDailyLog(date: Date, segments: [TextSegment], stats: DailyStats) throws -> URL {
        try FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)

        let url = rootDirectory
            .appendingPathComponent(TypeMarkDateFormatting.dayFormatter.string(from: date))
            .appendingPathExtension("md")

        if segments.isEmpty && FileManager.default.fileExists(atPath: url.path) {
            return url
        }

        let markdown: String
        if FileManager.default.fileExists(atPath: url.path) {
            let existing = try String(contentsOf: url, encoding: .utf8)
            markdown = merge(existing: existing, date: date, newSegments: segments, stats: stats)
        } else {
            markdown = render(date: date, segments: segments, stats: stats)
        }
        try markdown.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private func merge(existing: String, date: Date, newSegments: [TextSegment], stats: DailyStats) -> String {
        let body = stripFrontMatter(from: existing).trimmingCharacters(in: .whitespacesAndNewlines)
        let newBody = renderBody(segments: newSegments).trimmingCharacters(in: .whitespacesAndNewlines)
        let frontMatter = renderFrontMatter(date: date, stats: stats)

        if body.isEmpty {
            return [frontMatter, newBody].filter { !$0.isEmpty }.joined(separator: "\n\n")
        }
        if newBody.isEmpty {
            return [frontMatter, body].joined(separator: "\n\n")
        }
        return [frontMatter, body, newBody].joined(separator: "\n\n")
    }

    private func stripFrontMatter(from markdown: String) -> String {
        guard markdown.hasPrefix("---\n") else {
            return markdown
        }
        let remaining = markdown.dropFirst(4)
        guard let endRange = remaining.range(of: "\n---\n") else {
            return markdown
        }
        return String(remaining[endRange.upperBound...])
    }

    private func render(date: Date, segments: [TextSegment], stats: DailyStats) -> String {
        [renderFrontMatter(date: date, stats: stats), renderBody(segments: segments)]
            .filter { !$0.isEmpty }
            .joined(separator: "\n\n")
    }

    private func renderFrontMatter(date: Date, stats: DailyStats) -> String {
        var lines: [String] = [
            "---",
            "date: \(TypeMarkDateFormatting.dayFormatter.string(from: date))",
            "wordCount: \(stats.wordCount)",
            "activeMinutes: \(stats.activeMinutes)",
            "filteredSegmentCount: \(stats.filteredSegmentCount)",
            "skippedSegmentCount: \(stats.skippedSegmentCount)",
            "longestInputSessionSeconds: \(Int(stats.longestInputSessionSeconds))",
            "pauseDurationSeconds: \(Int(stats.pauseDurationSeconds))",
            "appDistribution:"
        ]

        for app in stats.appDistribution.keys.sorted() {
            lines.append("  \(yamlQuoted(app)): \(stats.appDistribution[app, default: 0])")
        }

        lines.append("---")
        return lines.joined(separator: "\n")
    }

    private func yamlQuoted(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    private func renderBody(segments: [TextSegment]) -> String {
        var lines: [String] = []
        for segment in segments {
            let start = TypeMarkDateFormatting.timeFormatter.string(from: segment.startedAt)
            let end = TypeMarkDateFormatting.timeFormatter.string(from: segment.endedAt)
            lines.append("## \(start)-\(end) - \(segment.appName)")
            if let windowTitle = segment.windowTitle, !windowTitle.isEmpty {
                lines.append("_\(windowTitle)_")
            }
            if segment.filteredCount > 0 {
                lines.append("_Filtered segments: \(segment.filteredCount)_")
            }
            lines.append("")
            lines.append(segment.text)
            lines.append("")
        }

        return lines.joined(separator: "\n")
    }
}
