import Foundation

public enum TypeMarkPaths {
    public static func defaultRootDirectory(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        fileManager: FileManager = .default,
        documentsDirectory: URL? = nil
    ) -> URL {
        if let override = environment["TYPEMARK_ROOT"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true).standardizedFileURL
        }

        let documents = documentsDirectory
            ?? fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Documents", isDirectory: true)
        let preferred = documents.appendingPathComponent("TypeMark", isDirectory: true)

        if isSourceCheckout(preferred, fileManager: fileManager) {
            return documents.appendingPathComponent("TypeMark Logs", isDirectory: true)
        }

        return preferred
    }

    private static func isSourceCheckout(_ url: URL, fileManager: FileManager) -> Bool {
        let packageFile = url.appendingPathComponent("Package.swift").path
        let gitDirectory = url.appendingPathComponent(".git", isDirectory: true).path
        return fileManager.fileExists(atPath: packageFile) || fileManager.fileExists(atPath: gitDirectory)
    }
}
