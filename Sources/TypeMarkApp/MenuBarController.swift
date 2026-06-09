import AppKit
import Foundation
import SwiftUI
import TypeMarkCore

@MainActor
final class MenuBarController: ObservableObject {
    @Published private(set) var isRecording = true
    @Published private(set) var hasInputPermission = InputMonitor.hasPermission
    @Published private(set) var lastInputAt: Date?
    @Published private(set) var lastSavedAt: Date?
    @Published private(set) var lastSavedMarkdownURL: URL?
    @Published private(set) var lastSavedWordCount: Int?
    @Published private(set) var lastErrorMessage: String?
    @Published private(set) var healthSummary: TypeMarkHealthSummary?
    @Published private(set) var currentMonthSummary: MonthlyStatsSummary?
    @Published private(set) var isRefreshingHealth = false
    @Published private(set) var lastExportSummary: ExportSummary?
    @Published private(set) var lastCleanupSummary: RetentionCleanupResult?
    @Published private(set) var lastCapturedInputKind: String?
    @Published private(set) var lastCapturedAppName: String?
    @Published private(set) var lastCapturedWindowTitle: String?
    @Published private(set) var doctorReport: DoctorReport?

    let rootDirectory: URL
    private let recorder: TypeMarkRecorder
    private let inputMonitor: InputMonitor
    private let runtimeStatusStore: RuntimeStatusStore
    private var autosaveTimer: Timer?
    private var healthRefreshTask: Task<Void, Never>?
    private var settingsWindowController: NSWindowController?

    init() {
        self.rootDirectory = TypeMarkPaths.defaultRootDirectory()
        self.recorder = TypeMarkRecorder(rootDirectory: rootDirectory)
        self.inputMonitor = InputMonitor()
        self.runtimeStatusStore = RuntimeStatusStore(rootDirectory: rootDirectory)

        inputMonitor.onInput = { [weak self] input in
            Task { @MainActor in
                self?.handle(input)
            }
        }

        if hasInputPermission {
            inputMonitor.start()
        }
        startAutosaveTimer()
        updateRuntimeStatus()
    }

    var statusTitle: String {
        if !hasInputPermission {
            return "TypeMark Needs Permission"
        }
        return isRecording ? "TypeMark Recording" : "TypeMark Paused"
    }

    var statusSystemImage: String {
        if !hasInputPermission {
            return "exclamationmark.triangle"
        }
        return isRecording ? "keyboard" : "pause.circle"
    }

    func toggleRecording() {
        isRecording.toggle()
        if isRecording {
            recorder.resume()
            inputMonitor.start()
            startAutosaveTimer()
        } else {
            recorder.pause()
            inputMonitor.stop()
            stopAutosaveTimer()
            persistCurrentDay()
        }
        updateRuntimeStatus()
    }

    func openTodayLog() {
        persistCurrentDay()
        if let lastSavedMarkdownURL {
            NSWorkspace.shared.open(lastSavedMarkdownURL)
            return
        }

        let today = Date()
        let day = TypeMarkAppDateFormatting.dayFormatter.string(from: today)
        let url = rootDirectory.appendingPathComponent(day).appendingPathExtension("md")
        do {
            try FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
            if !FileManager.default.fileExists(atPath: url.path) {
                let emptyStats = DailyStats(
                    date: today,
                    wordCount: 0,
                    activeMinutes: 0,
                    appDistribution: [:],
                    longestInputSessionSeconds: 0,
                    pauseDurationSeconds: 0,
                    filteredSegmentCount: 0,
                    skippedSegmentCount: 0
                )
                _ = try MarkdownLogWriter(rootDirectory: rootDirectory)
                    .writeDailyLog(date: today, segments: [], stats: emptyStats)
            }
            NSWorkspace.shared.open(url)
        } catch {
            recordError("Open today failed: \(error.localizedDescription)")
        }
    }

    func openLogsFolder() {
        try? FileManager.default.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        NSWorkspace.shared.open(rootDirectory)
    }

    func openSettings() {
        hasInputPermission = InputMonitor.hasPermission
        refreshHealthSummary()
        if settingsWindowController == nil {
            let view = SettingsView(controller: self)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 860, height: 780),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "TypeMark Settings"
            window.center()
            window.contentView = NSHostingView(rootView: view)
            settingsWindowController = NSWindowController(window: window)
        }
        settingsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func requestInputPermission() {
        InputMonitor.requestPermission()
        refreshPermissionState()
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshPermissionState() {
        hasInputPermission = InputMonitor.hasPermission
        if hasInputPermission && isRecording {
            inputMonitor.start()
        }
        updateRuntimeStatus()
    }

    func exportLastSevenDays(format: ExportFormat = .zip, redaction: ExportRedaction = .basic) {
        let end = Date()
        let start = Calendar.current.date(byAdding: .day, value: -6, to: end) ?? end
        export(from: start, through: end, format: format, redaction: redaction)
    }

    func export(
        from startDate: Date,
        through endDate: Date,
        format: ExportFormat = .zip,
        redaction: ExportRedaction = .basic
    ) {
        do {
            persistCurrentDay()
            let exportsDirectory = rootDirectory.appendingPathComponent("exports", isDirectory: true)
            let exporter = MarkdownExporter(logsDirectory: rootDirectory, exportDirectory: exportsDirectory)
            let result = try exporter.export(from: startDate, through: endDate, format: format, redaction: redaction)
            switch result {
            case let .markdown(urls):
                NSWorkspace.shared.activateFileViewerSelecting(urls)
                lastExportSummary = ExportSummary(
                    format: "Markdown",
                    redaction: redaction.summaryLabel,
                    fileCount: urls.count,
                    firstURL: urls.first
                )
            case let .zip(url):
                NSWorkspace.shared.activateFileViewerSelecting([url])
                lastExportSummary = ExportSummary(
                    format: "ZIP",
                    redaction: redaction.summaryLabel,
                    fileCount: 1,
                    firstURL: url
                )
            }
            lastErrorMessage = nil
            refreshHealthSummary()
        } catch {
            recordError("Export failed: \(error.localizedDescription)")
        }
    }

    func writeDiagnosticSample() {
        do {
            updateSavedState(try recorder.writeDiagnosticSample())
            refreshHealthSummary()
            openTodayLog()
        } catch {
            recordError("Diagnostic write failed: \(error.localizedDescription)")
        }
    }

    func refreshHealthSummary() {
        guard healthRefreshTask == nil else { return }
        isRefreshingHealth = true
        let rootDirectory = rootDirectory
        healthRefreshTask = Task {
            do {
                let health = try await Task.detached {
                    try TypeMarkHealthStore(rootDirectory: rootDirectory).summary()
                }.value
                let monthlySummary = try await Task.detached {
                    try StatsStore(rootDirectory: rootDirectory).monthlySummary(monthContaining: Date())
                }.value
                guard !Task.isCancelled else { return }
                healthSummary = health
                currentMonthSummary = monthlySummary
                doctorReport = try? TypeMarkDoctor().report(
                    health: health,
                    runtimeStatus: runtimeStatusStore.read()
                )
                lastErrorMessage = nil
            } catch {
                guard !Task.isCancelled else { return }
                recordError("Health refresh failed: \(error.localizedDescription)")
            }
            isRefreshingHealth = false
            healthRefreshTask = nil
        }
    }

    private func cancelHealthRefresh() {
        healthRefreshTask?.cancel()
        healthRefreshTask = nil
        isRefreshingHealth = false
    }

    func cleanupKeepingLastNinetyDays() {
        do {
            let cutoff = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
            lastCleanupSummary = try LogRetentionManager(rootDirectory: rootDirectory).cleanup(before: cutoff)
            refreshHealthSummary()
        } catch {
            recordError("Cleanup failed: \(error.localizedDescription)")
        }
    }

    func quit() {
        stopAutosaveTimer()
        cancelHealthRefresh()
        inputMonitor.stop()
        persistCurrentDay()
        NSApplication.shared.terminate(nil)
    }

    private func handle(_ capturedInput: CapturedInput) {
        guard isRecording else { return }
        lastInputAt = Date()
        lastCapturedInputKind = capturedInput.input.diagnosticKind
        lastCapturedAppName = capturedInput.appName
        lastCapturedWindowTitle = capturedInput.windowTitle
        updateRuntimeStatus()
        recorder.record(
            capturedInput.input,
            appName: capturedInput.appName,
            windowTitle: capturedInput.windowTitle
        )
    }

    private func startAutosaveTimer() {
        stopAutosaveTimer()
        autosaveTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isRecording else { return }
                self.refreshPermissionState()
                self.persistCurrentDay()
            }
        }
    }

    private func stopAutosaveTimer() {
        autosaveTimer?.invalidate()
        autosaveTimer = nil
    }

    private func persistCurrentDay() {
        do {
            updateSavedState(try recorder.persistDay())
        } catch {
            recordError("Save failed: \(error.localizedDescription)")
        }
    }

    private func updateSavedState(_ persistedDay: PersistedDay) {
        lastSavedAt = Date()
        lastSavedMarkdownURL = persistedDay.markdownURL
        lastSavedWordCount = persistedDay.stats.wordCount
        lastErrorMessage = nil
        updateRuntimeStatus()
        refreshHealthSummary()
    }

    private func recordError(_ message: String) {
        lastErrorMessage = message
        updateRuntimeStatus()
        NSLog("TypeMark: \(message)")
    }

    private func updateRuntimeStatus() {
        let status = RuntimeStatus(
            updatedAt: Date(),
            isRecording: isRecording,
            hasInputPermission: hasInputPermission,
            lastInputAt: lastInputAt,
            lastSavedAt: lastSavedAt,
            lastCapturedInputKind: lastCapturedInputKind,
            lastCapturedAppName: lastCapturedAppName,
            lastCapturedWindowTitle: lastCapturedWindowTitle,
            lastErrorMessage: lastErrorMessage
        )

        do {
            try runtimeStatusStore.write(status)
        } catch {
            NSLog("TypeMark: Runtime status write failed: \(error.localizedDescription)")
        }
    }
}

private enum TypeMarkAppDateFormatting {
    static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

struct ExportSummary: Equatable {
    let format: String
    let redaction: String
    let fileCount: Int
    let firstURL: URL?
}

private extension ExportRedaction {
    var summaryLabel: String {
        switch self {
        case .none:
            return "Original"
        case .basic:
            return "Redacted"
        case .strong:
            return "Strong Redaction"
        }
    }
}
