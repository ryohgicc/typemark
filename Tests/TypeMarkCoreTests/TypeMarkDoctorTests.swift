import Foundation
import Testing
@testable import TypeMarkCore

struct TypeMarkDoctorTests {
    @Test func missingRuntimeStatusAsksUserToLaunchTheApp() {
        let health = TypeMarkHealthSummary(
            rootDirectory: URL(fileURLWithPath: "/tmp/typemark"),
            rootExists: true,
            logCount: 1,
            statsCount: 1,
            exportCount: 0,
            latestLogName: "2026-06-10.md"
        )

        let report = TypeMarkDoctor().report(health: health, runtimeStatus: nil)

        #expect(!report.isReadyForCapture)
        #expect(report.summary == "Launch TypeMark to continue setup.")
        #expect(report.checks.contains {
            $0.id == "runtime-status" &&
                $0.result == .warning &&
                $0.message.contains("Launch TypeMark")
        })
    }

    @Test func deniedAccessibilityPermissionBlocksCaptureReadiness() {
        let health = TypeMarkHealthSummary(
            rootDirectory: URL(fileURLWithPath: "/tmp/typemark"),
            rootExists: true,
            logCount: 1,
            statsCount: 1,
            exportCount: 0,
            latestLogName: "2026-06-10.md"
        )
        let status = RuntimeStatus(
            updatedAt: Date(timeIntervalSince1970: 1_704_067_200),
            isRecording: true,
            hasInputPermission: false,
            lastInputAt: nil,
            lastSavedAt: nil,
            lastCapturedInputKind: nil,
            lastCapturedAppName: nil,
            lastCapturedWindowTitle: nil,
            lastErrorMessage: nil
        )

        let report = TypeMarkDoctor().report(health: health, runtimeStatus: status)

        #expect(!report.isReadyForCapture)
        #expect(report.summary == "Grant Accessibility permission to enable capture.")
        #expect(report.checks.contains {
            $0.id == "accessibility" &&
                $0.result == .actionRequired &&
                $0.message.contains("Privacy & Security > Accessibility")
        })
    }

    @Test func grantedPermissionAndRecentInputAreReadyForCapture() {
        let health = TypeMarkHealthSummary(
            rootDirectory: URL(fileURLWithPath: "/tmp/typemark"),
            rootExists: true,
            logCount: 1,
            statsCount: 1,
            exportCount: 0,
            latestLogName: "2026-06-10.md"
        )
        let status = RuntimeStatus(
            updatedAt: Date(timeIntervalSince1970: 1_704_067_200),
            isRecording: true,
            hasInputPermission: true,
            lastInputAt: Date(timeIntervalSince1970: 1_704_067_260),
            lastSavedAt: Date(timeIntervalSince1970: 1_704_067_320),
            lastCapturedInputKind: "character",
            lastCapturedAppName: "TextEdit",
            lastCapturedWindowTitle: "Untitled",
            lastErrorMessage: nil
        )

        let report = TypeMarkDoctor().report(health: health, runtimeStatus: status)

        #expect(report.isReadyForCapture)
        #expect(report.summary == "TypeMark is ready for capture.")
        #expect(report.checks.allSatisfy { $0.result != .actionRequired })
    }
}
