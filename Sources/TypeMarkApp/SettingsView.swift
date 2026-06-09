import SwiftUI
import TypeMarkCore

struct SettingsView: View {
    @ObservedObject var controller: MenuBarController
    @AppStorage("exportFormat") private var exportFormat = ExportFormatSelection.zip.rawValue
    @AppStorage("exportRedaction") private var exportRedaction = ExportRedactionSelection.basic.rawValue
    @State private var exportStartDate = Self.defaultExportStartDate
    @State private var exportEndDate = Self.defaultExportEndDate
    @State private var exportRangeError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("TypeMark Settings")
                    .font(.title2)
                    .fontWeight(.semibold)

                HStack {
                    Label(
                        controller.hasInputPermission ? "Input permission granted" : "Input permission needed",
                        systemImage: controller.hasInputPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(controller.hasInputPermission ? .green : .orange)

                    Spacer()

                    Button("Refresh") {
                        controller.refreshPermissionState()
                        controller.refreshHealthSummary()
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Log Directory")
                        .font(.headline)
                    Text(controller.rootDirectory.path)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Runtime Status")
                        .font(.headline)
                    Text("Last input: \(format(controller.lastInputAt))")
                    Text("Last save: \(format(controller.lastSavedAt))")
                    Text("Last saved words: \(controller.lastSavedWordCount.map(String.init) ?? "None")")
                    if let url = controller.lastSavedMarkdownURL {
                        Text(url.path)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    if let error = controller.lastErrorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Capture Test")
                        .font(.headline)
                    Text("Last captured input type: \(controller.lastCapturedInputKind ?? "None")")
                    Text("Last captured app: \(controller.lastCapturedAppName ?? "None")")
                    Text("Last captured window: \(controller.lastCapturedWindowTitle ?? "None")")
                        .lineLimit(2)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Readiness Doctor")
                        .font(.headline)
                    if let report = controller.doctorReport {
                        Label(
                            report.summary,
                            systemImage: report.isReadyForCapture ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                        )
                        .foregroundStyle(report.isReadyForCapture ? .green : .orange)

                        ForEach(report.checks, id: \.id) { check in
                            Text("\(check.id): \(check.result.rawValue) - \(check.message)")
                                .font(.caption)
                                .foregroundStyle(check.result == .actionRequired ? .orange : .secondary)
                        }
                    } else {
                        Text("Run Refresh to load readiness checks")
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Local Data")
                        .font(.headline)
                    if controller.isRefreshingHealth {
                        Text("Refreshing...")
                            .foregroundStyle(.secondary)
                    }
                    if let health = controller.healthSummary {
                        Text("Root exists: \(health.rootExists ? "Yes" : "No")")
                        Text("Logs: \(health.logCount)")
                        Text("Stats files: \(health.statsCount)")
                        Text("Exports: \(health.exportCount)")
                        Text("Latest log: \(health.latestLogName ?? "None")")
                    } else {
                        Text("Health summary not loaded")
                            .foregroundStyle(.secondary)
                    }
                    if let cleanup = controller.lastCleanupSummary {
                        Text("Last cleanup: \(cleanup.deletedLogCount) logs, \(cleanup.deletedStatsCount) stats, \(cleanup.deletedExportCount) exports")
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Current Month")
                        .font(.headline)
                    if let summary = controller.currentMonthSummary {
                        Text("Days: \(summary.dayCount)")
                        Text("Words: \(summary.totalWordCount)")
                        Text("Active minutes: \(summary.totalActiveMinutes)")
                        Text("Filtered segments: \(summary.totalFilteredSegmentCount)")
                        Text("Skipped segments: \(summary.totalSkippedSegmentCount)")
                    } else {
                        Text("Stats summary not loaded")
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Last Operations")
                        .font(.headline)
                    if let export = controller.lastExportSummary {
                        Text("Export: \(export.format), \(export.redaction), \(export.fileCount) file\(export.fileCount == 1 ? "" : "s")")
                        if let url = export.firstURL {
                            Text(url.path)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                                .lineLimit(2)
                        }
                    } else {
                        Text("Export: None")
                            .foregroundStyle(.secondary)
                    }

                    if let cleanup = controller.lastCleanupSummary {
                        Text("Cleanup: \(cleanup.deletedLogCount) logs, \(cleanup.deletedStatsCount) stats, \(cleanup.deletedExportCount) exports")
                    } else {
                        Text("Cleanup: None")
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Button("Request Permission") {
                        controller.requestInputPermission()
                    }

                    Button("Open Privacy Settings") {
                        controller.openPrivacySettings()
                    }

                    Button("Open Logs Folder") {
                        controller.openLogsFolder()
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Export")
                        .font(.headline)

                    HStack {
                        Picker("Export Format", selection: $exportFormat) {
                            ForEach(ExportFormatSelection.allCases) { format in
                                Text(format.label).tag(format.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 210)

                        Picker("Redaction", selection: $exportRedaction) {
                            ForEach(ExportRedactionSelection.allCases) { redaction in
                                Text(redaction.label).tag(redaction.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 210)

                        Button("Export Last 7 Days") {
                            controller.exportLastSevenDays(
                                format: selectedExportFormat.coreFormat,
                                redaction: selectedExportRedaction.coreRedaction
                            )
                        }

                        Spacer()
                    }

                    HStack {
                        TextField("From", text: $exportStartDate)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)

                        TextField("Through", text: $exportEndDate)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)

                        Button("Export Range") {
                            exportSelectedRange()
                        }

                        Spacer()
                    }
                }

                HStack {
                    Button("Clean Up Older Than 90 Days") {
                        controller.cleanupKeepingLastNinetyDays()
                    }

                    Button("Write Diagnostic Sample") {
                        controller.writeDiagnosticSample()
                    }

                    Spacer()
                }

                if let exportRangeError {
                    Text(exportRangeError)
                        .foregroundStyle(.red)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 860, height: 780)
    }

    private func format(_ date: Date?) -> String {
        guard let date else { return "None" }
        return date.formatted(date: .abbreviated, time: .standard)
    }

    private var selectedExportFormat: ExportFormatSelection {
        ExportFormatSelection(rawValue: exportFormat) ?? .zip
    }

    private var selectedExportRedaction: ExportRedactionSelection {
        ExportRedactionSelection(rawValue: exportRedaction) ?? .basic
    }

    private func exportSelectedRange() {
        do {
            let range = try TypeMarkDateRange(from: exportStartDate, through: exportEndDate)
            exportRangeError = nil
            controller.export(
                from: range.startDate,
                through: range.endDate,
                format: selectedExportFormat.coreFormat,
                redaction: selectedExportRedaction.coreRedaction
            )
        } catch {
            exportRangeError = error.localizedDescription
        }
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static var defaultExportEndDate: String {
        dayFormatter.string(from: Date())
    }

    private static var defaultExportStartDate: String {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Date()) ?? Date()
        return dayFormatter.string(from: start)
    }
}

private enum ExportFormatSelection: String, CaseIterable, Identifiable {
    case zip
    case markdown

    var id: String { rawValue }

    var label: String {
        switch self {
        case .zip:
            return "ZIP"
        case .markdown:
            return "Markdown"
        }
    }

    var coreFormat: ExportFormat {
        switch self {
        case .zip:
            return .zip
        case .markdown:
            return .markdown
        }
    }
}

private enum ExportRedactionSelection: String, CaseIterable, Identifiable {
    case basic
    case none

    var id: String { rawValue }

    var label: String {
        switch self {
        case .basic:
            return "Redacted"
        case .none:
            return "Original"
        }
    }

    var coreRedaction: ExportRedaction {
        switch self {
        case .basic:
            return .basic
        case .none:
            return .none
        }
    }
}
