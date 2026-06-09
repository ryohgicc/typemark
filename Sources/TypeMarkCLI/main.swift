import Foundation
import TypeMarkCore

enum TypeMarkCLI {
    static func main() throws {
        var arguments = Array(CommandLine.arguments.dropFirst())

        guard let command = arguments.first else {
            printUsage()
            return
        }
        arguments.removeFirst()

        switch command {
        case "export":
            try export(arguments)
        case "diagnose":
            try diagnose()
        case "cleanup":
            try cleanup(arguments)
        case "stats":
            try stats(arguments)
        case "health":
            try health()
        case "runtime-status":
            try runtimeStatus()
        case "doctor":
            try doctor()
        case "logs":
            print(defaultRootDirectory().path)
        default:
            printUsage()
            throw CLIError.unknownCommand(command)
        }
    }

    private static func export(_ arguments: [String]) throws {
        let options = parse(arguments)

        guard
            let fromValue = options["--from"],
            let throughValue = options["--through"]
        else {
            print("Missing or invalid --from/--through dates. Use yyyy-MM-dd.")
            printUsage()
            throw CLIError.invalidArguments
        }

        let dateRange: TypeMarkDateRange
        do {
            dateRange = try TypeMarkDateRange(from: fromValue, through: throughValue)
        } catch {
            print("Invalid date range: \(error.localizedDescription)")
            printUsage()
            throw CLIError.invalidArguments
        }

        let root = defaultRootDirectory()
        let exports = root.appendingPathComponent("exports", isDirectory: true)
        let redaction: ExportRedaction = options["--redaction"] == "none" ? .none : .basic
        let format: ExportFormat
        switch options["--format"] ?? "zip" {
        case "markdown", "md":
            format = .markdown
        case "zip":
            format = .zip
        default:
            print("Invalid --format value. Use markdown or zip.")
            printUsage()
            throw CLIError.invalidArguments
        }

        let exporter = MarkdownExporter(logsDirectory: root, exportDirectory: exports)
        let result = try exporter.export(from: dateRange.startDate, through: dateRange.endDate, format: format, redaction: redaction)
        switch result {
        case let .markdown(urls):
            for url in urls {
                print(url.path)
            }
        case let .zip(url):
            print(url.path)
        }
    }

    private static func diagnose() throws {
        let root = defaultRootDirectory()
        let recorder = TypeMarkRecorder(rootDirectory: root)
        let result = try recorder.writeDiagnosticSample()
        print(result.markdownURL.path)
    }

    private static func cleanup(_ arguments: [String]) throws {
        let options = parse(arguments)
        let cutoff: Date

        if let before = options["--before"], let date = dayFormatter().date(from: before) {
            cutoff = date
        } else if let keepDays = options["--keep-days"], let days = Int(keepDays), days >= 0 {
            cutoff = Calendar(identifier: .gregorian).date(byAdding: .day, value: -days, to: Date()) ?? Date()
        } else {
            print("Missing cleanup cutoff. Use --before yyyy-MM-dd or --keep-days N.")
            printUsage()
            throw CLIError.invalidArguments
        }

        let dryRun = options["--dry-run"] != nil
        let result = try LogRetentionManager(rootDirectory: defaultRootDirectory()).cleanup(before: cutoff, dryRun: dryRun)
        print("dryRun=\(dryRun) logs=\(result.deletedLogCount) stats=\(result.deletedStatsCount) exports=\(result.deletedExportCount)")
    }

    private static func stats(_ arguments: [String]) throws {
        let options = parse(arguments)
        let monthValue = options["--month"] ?? monthFormatter().string(from: Date())
        guard let monthDate = monthFormatter().date(from: monthValue) else {
            print("Invalid --month value. Use yyyy-MM.")
            printUsage()
            throw CLIError.invalidArguments
        }

        let summary = try StatsStore(rootDirectory: defaultRootDirectory()).monthlySummary(monthContaining: monthDate)
        print("""
        month=\(summary.month)
        days=\(summary.dayCount)
        words=\(summary.totalWordCount)
        activeMinutes=\(summary.totalActiveMinutes)
        pauseSeconds=\(Int(summary.totalPauseDurationSeconds))
        filteredSegments=\(summary.totalFilteredSegmentCount)
        skippedSegments=\(summary.totalSkippedSegmentCount)
        longestSessionSeconds=\(Int(summary.longestInputSessionSeconds))
        apps=\(format(summary.appDistribution))
        """)
    }

    private static func health() throws {
        let summary = try TypeMarkHealthStore(rootDirectory: defaultRootDirectory()).summary()

        print("""
        root=\(summary.rootDirectory.path)
        rootExists=\(summary.rootExists)
        logs=\(summary.logCount)
        stats=\(summary.statsCount)
        exports=\(summary.exportCount)
        latestLog=\(summary.latestLogName ?? "none")
        """)
    }

    private static func runtimeStatus() throws {
        guard let status = try RuntimeStatusStore(rootDirectory: defaultRootDirectory()).read() else {
            print("runtimeStatus=missing")
            return
        }

        print("""
        runtimeStatus=present
        updatedAt=\(format(status.updatedAt))
        isRecording=\(status.isRecording)
        hasInputPermission=\(status.hasInputPermission)
        lastInputAt=\(formatOptional(status.lastInputAt))
        lastSavedAt=\(formatOptional(status.lastSavedAt))
        lastCapturedInputKind=\(status.lastCapturedInputKind ?? "none")
        lastCapturedAppName=\(status.lastCapturedAppName ?? "none")
        lastCapturedWindowTitle=\(status.lastCapturedWindowTitle ?? "none")
        lastErrorMessage=\(status.lastErrorMessage ?? "none")
        """)
    }

    private static func doctor() throws {
        let root = defaultRootDirectory()
        let health = try TypeMarkHealthStore(rootDirectory: root).summary()
        let runtimeStatus = try RuntimeStatusStore(rootDirectory: root).read()
        let report = TypeMarkDoctor().report(health: health, runtimeStatus: runtimeStatus)

        print("summary=\(report.summary)")
        print("readyForCapture=\(report.isReadyForCapture)")
        for check in report.checks {
            print("\(check.id)=\(check.result.rawValue) \(check.message)")
        }
    }

    private static func parse(_ arguments: [String]) -> [String: String] {
        var values: [String: String] = [:]
        var index = 0
        while index < arguments.count {
            let key = arguments[index]
            if key.hasPrefix("--"), index + 1 < arguments.count, !arguments[index + 1].hasPrefix("--") {
                values[key] = arguments[index + 1]
                index += 2
            } else if key.hasPrefix("--") {
                values[key] = "true"
                index += 1
            } else {
                index += 1
            }
        }
        return values
    }

    private static func defaultRootDirectory() -> URL {
        TypeMarkPaths.defaultRootDirectory()
    }

    private static func dayFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    private static func monthFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }

    private static func format(_ appDistribution: [String: Int]) -> String {
        guard !appDistribution.isEmpty else { return "none" }
        return appDistribution
            .sorted { lhs, rhs in
                if lhs.value == rhs.value {
                    return lhs.key < rhs.key
                }
                return lhs.value > rhs.value
            }
            .map { "\($0.key):\($0.value)" }
            .joined(separator: ",")
    }

    private static func format(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }

    private static func formatOptional(_ date: Date?) -> String {
        guard let date else { return "none" }
        return format(date)
    }

    private static func printUsage() {
        print("""
        TypeMark CLI

        Commands:
          typemark logs
          typemark health
          typemark runtime-status
          typemark doctor
          typemark diagnose
          typemark export --from yyyy-MM-dd --through yyyy-MM-dd [--format zip|markdown] [--redaction basic|none]
          typemark cleanup --before yyyy-MM-dd
          typemark cleanup --keep-days N [--dry-run]
          typemark stats [--month yyyy-MM]
        """)
    }
}

enum CLIError: Error {
    case unknownCommand(String)
    case invalidArguments
}

do {
    try TypeMarkCLI.main()
} catch {
    fputs("typemark: \(error)\n", stderr)
    exit(1)
}
