import Foundation
import Testing
@testable import TypeMarkCore

struct TypeMarkPathsTests {
    @Test func defaultRootDirectoryUsesTypeMarkWhenItIsNotSourceCheckout() throws {
        let sandbox = try makeSandbox()
        let fileManager = sandbox.fileManager

        let root = TypeMarkPaths.defaultRootDirectory(
            fileManager: fileManager,
            documentsDirectory: sandbox.documents
        )

        #expect(root.path == sandbox.documents.appendingPathComponent("TypeMark", isDirectory: true).path)
    }

    @Test func defaultRootDirectoryAvoidsSourceCheckoutCollision() throws {
        let sandbox = try makeSandbox()
        let fileManager = sandbox.fileManager
        let sourceLikeDirectory = sandbox.documents.appendingPathComponent("TypeMark", isDirectory: true)
        try fileManager.createDirectory(at: sourceLikeDirectory, withIntermediateDirectories: true)
        try "// package".write(
            to: sourceLikeDirectory.appendingPathComponent("Package.swift"),
            atomically: true,
            encoding: .utf8
        )

        let root = TypeMarkPaths.defaultRootDirectory(
            fileManager: fileManager,
            documentsDirectory: sandbox.documents
        )

        #expect(root.path == sandbox.documents.appendingPathComponent("TypeMark Logs", isDirectory: true).path)
    }

    @Test func defaultRootDirectoryUsesEnvironmentOverrideWhenPresent() throws {
        let sandbox = try makeSandbox()
        let override = sandbox.root.appendingPathComponent("Custom Logs", isDirectory: true)

        let root = TypeMarkPaths.defaultRootDirectory(
            environment: ["TYPEMARK_ROOT": override.path],
            fileManager: sandbox.fileManager,
            documentsDirectory: sandbox.documents
        )

        #expect(root.path == override.path)
    }

    private func makeSandbox() throws -> PathSandbox {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let documents = root.appendingPathComponent("Documents", isDirectory: true)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
        return PathSandbox(root: root, documents: documents)
    }
}

private final class PathSandbox: @unchecked Sendable {
    let root: URL
    let documents: URL
    let fileManager: FileManager

    init(root: URL, documents: URL) {
        self.root = root
        self.documents = documents
        self.fileManager = FileManager()
    }
}
