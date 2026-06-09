import Foundation

public enum DoctorCheckResult: String, Codable, Equatable, Sendable {
    case pass
    case warning
    case actionRequired
}

public struct DoctorCheck: Codable, Equatable, Sendable {
    public let id: String
    public let result: DoctorCheckResult
    public let message: String

    public init(id: String, result: DoctorCheckResult, message: String) {
        self.id = id
        self.result = result
        self.message = message
    }
}

public struct DoctorReport: Codable, Equatable, Sendable {
    public let isReadyForCapture: Bool
    public let checks: [DoctorCheck]

    public init(isReadyForCapture: Bool, checks: [DoctorCheck]) {
        self.isReadyForCapture = isReadyForCapture
        self.checks = checks
    }
}

public struct TypeMarkDoctor {
    public init() {}

    public func report(health: TypeMarkHealthSummary, runtimeStatus: RuntimeStatus?) -> DoctorReport {
        var checks: [DoctorCheck] = [
            DoctorCheck(
                id: "data-root",
                result: health.rootExists ? .pass : .warning,
                message: health.rootExists
                    ? "Data directory exists at \(health.rootDirectory.path)."
                    : "Data directory has not been created yet."
            )
        ]

        guard let runtimeStatus else {
            checks.append(
                DoctorCheck(
                    id: "runtime-status",
                    result: .warning,
                    message: "Launch TypeMark to write runtime status before capture testing."
                )
            )
            return DoctorReport(isReadyForCapture: false, checks: checks)
        }

        checks.append(
            DoctorCheck(
                id: "runtime-status",
                result: .pass,
                message: "Runtime status updated at \(runtimeStatus.updatedAt)."
            )
        )

        checks.append(
            DoctorCheck(
                id: "recording",
                result: runtimeStatus.isRecording ? .pass : .warning,
                message: runtimeStatus.isRecording
                    ? "Recording is enabled."
                    : "Recording is paused; resume TypeMark before capture testing."
            )
        )

        checks.append(
            DoctorCheck(
                id: "accessibility",
                result: runtimeStatus.hasInputPermission ? .pass : .actionRequired,
                message: runtimeStatus.hasInputPermission
                    ? "Accessibility permission is granted."
                    : "Grant TypeMark permission in Privacy & Security > Accessibility, then rerun capture smoke."
            )
        )

        checks.append(
            DoctorCheck(
                id: "last-input",
                result: runtimeStatus.lastInputAt == nil ? .warning : .pass,
                message: runtimeStatus.lastInputAt == nil
                    ? "No captured input has been observed yet."
                    : "Last captured input kind: \(runtimeStatus.lastCapturedInputKind ?? "unknown")."
            )
        )

        if let message = runtimeStatus.lastErrorMessage {
            checks.append(DoctorCheck(id: "last-error", result: .warning, message: message))
        }

        return DoctorReport(
            isReadyForCapture: runtimeStatus.isRecording &&
                runtimeStatus.hasInputPermission &&
                runtimeStatus.lastInputAt != nil &&
                runtimeStatus.lastErrorMessage == nil,
            checks: checks
        )
    }
}
