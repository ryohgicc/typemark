import Foundation

public enum ExportRedaction: Sendable {
    case none
    case basic
    case strong
}

public enum ExportFormat: Sendable {
    case markdown
    case zip
}

public enum ExportResult: Equatable, Sendable {
    case markdown([URL])
    case zip(URL)
}

public struct MarkdownExporter: Sendable {
    private let logsDirectory: URL
    private let exportDirectory: URL
    private let privacyFilter: PrivacyFilter
    private let zipExecutableURL: URL

    public init(
        logsDirectory: URL,
        exportDirectory: URL,
        privacyFilter: PrivacyFilter = PrivacyFilter(),
        zipExecutableURL: URL = URL(fileURLWithPath: "/usr/bin/zip")
    ) {
        self.logsDirectory = logsDirectory
        self.exportDirectory = exportDirectory
        self.privacyFilter = privacyFilter
        self.zipExecutableURL = zipExecutableURL
    }

    public func export(from startDate: Date, through endDate: Date, redaction: ExportRedaction) throws -> [URL] {
        try FileManager.default.createDirectory(at: exportDirectory, withIntermediateDirectories: true)
        let sourceURLs = try selectedLogURLs(from: startDate, through: endDate)
        var exportedURLs: [URL] = []

        for sourceURL in sourceURLs {
            var text = try String(contentsOf: sourceURL, encoding: .utf8)
            if redaction != .none {
                text = privacyFilter.filter(text).text
            }

            let destination = exportDirectory.appendingPathComponent(sourceURL.lastPathComponent)
            try text.write(to: destination, atomically: true, encoding: .utf8)
            exportedURLs.append(destination)
        }

        return exportedURLs
    }

    public func export(
        from startDate: Date,
        through endDate: Date,
        format: ExportFormat,
        redaction: ExportRedaction
    ) throws -> ExportResult {
        switch format {
        case .markdown:
            let urls = try export(from: startDate, through: endDate, redaction: redaction)
            guard !urls.isEmpty else {
                throw ExportError.noLogsSelected
            }
            return .markdown(urls)
        case .zip:
            return .zip(try exportZip(from: startDate, through: endDate, redaction: redaction))
        }
    }

    public func exportZip(from startDate: Date, through endDate: Date, redaction: ExportRedaction) throws -> URL {
        let stagedDirectory = exportDirectory.appendingPathComponent("typemark-export-staging", isDirectory: true)
        if FileManager.default.fileExists(atPath: stagedDirectory.path) {
            try FileManager.default.removeItem(at: stagedDirectory)
        }
        try FileManager.default.createDirectory(at: stagedDirectory, withIntermediateDirectories: true)
        var shouldRemoveStagingDirectory = true
        defer {
            if shouldRemoveStagingDirectory, FileManager.default.fileExists(atPath: stagedDirectory.path) {
                try? FileManager.default.removeItem(at: stagedDirectory)
            }
        }

        let stagedExporter = MarkdownExporter(
            logsDirectory: logsDirectory,
            exportDirectory: stagedDirectory,
            privacyFilter: privacyFilter,
            zipExecutableURL: zipExecutableURL
        )
        let stagedURLs = try stagedExporter.export(from: startDate, through: endDate, redaction: redaction)
        guard !stagedURLs.isEmpty else {
            throw ExportError.noLogsSelected
        }

        try FileManager.default.createDirectory(at: exportDirectory, withIntermediateDirectories: true)
        let zipName = "typemark-export-\(TypeMarkDateFormatting.dayFormatter.string(from: startDate))-to-\(TypeMarkDateFormatting.dayFormatter.string(from: endDate)).zip"
        let zipURL = exportDirectory.appendingPathComponent(zipName)
        if FileManager.default.fileExists(atPath: zipURL.path) {
            try FileManager.default.removeItem(at: zipURL)
        }

        let process = Process()
        process.executableURL = zipExecutableURL
        process.currentDirectoryURL = stagedDirectory
        process.arguments = ["-qr", zipURL.path, "."]
        do {
            try process.run()
        } catch {
            throw ExportError.zipLaunchFailed
        }
        process.waitUntilExit()

        try FileManager.default.removeItem(at: stagedDirectory)
        shouldRemoveStagingDirectory = false

        if process.terminationStatus != 0 {
            throw ExportError.zipFailed(status: process.terminationStatus)
        }

        return zipURL
    }

    private func selectedLogURLs(from startDate: Date, through endDate: Date) throws -> [URL] {
        guard FileManager.default.fileExists(atPath: logsDirectory.path) else {
            return []
        }

        let start = TypeMarkDateFormatting.dayFormatter.string(from: startDate)
        let end = TypeMarkDateFormatting.dayFormatter.string(from: endDate)

        return try FileManager.default.contentsOfDirectory(
            at: logsDirectory,
            includingPropertiesForKeys: nil
        )
        .filter { $0.pathExtension == "md" }
        .filter { url in
            let day = url.deletingPathExtension().lastPathComponent
            return day >= start && day <= end
        }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}

public enum ExportError: Error, Equatable, Sendable {
    case noLogsSelected
    case zipLaunchFailed
    case zipFailed(status: Int32)
}
