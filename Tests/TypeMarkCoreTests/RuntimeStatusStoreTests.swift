import Foundation
import Testing
@testable import TypeMarkCore

struct RuntimeStatusStoreTests {
    @Test func writesAndReadsPrivacySafeRuntimeStatus() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = RuntimeStatusStore(rootDirectory: root)
        let status = RuntimeStatus(
            updatedAt: Date(timeIntervalSince1970: 1_704_067_200),
            isRecording: true,
            hasInputPermission: false,
            lastInputAt: Date(timeIntervalSince1970: 1_704_067_260),
            lastSavedAt: Date(timeIntervalSince1970: 1_704_067_320),
            lastCapturedInputKind: "character",
            lastCapturedAppName: "TextEdit",
            lastCapturedWindowTitle: "Untitled",
            lastErrorMessage: nil
        )

        try store.write(status)
        let readStatus = try store.read()

        #expect(readStatus == status)
    }

    @Test func missingRuntimeStatusReportsNil() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)

        let status = try RuntimeStatusStore(rootDirectory: root).read()

        #expect(status == nil)
    }
}
