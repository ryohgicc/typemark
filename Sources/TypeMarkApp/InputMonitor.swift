import AppKit
import ApplicationServices
import Foundation
import TypeMarkCore

struct CapturedInput: Sendable {
    let input: TextInput
    let appName: String
    let windowTitle: String?
}

@MainActor
final class InputMonitor {
    var onInput: (@Sendable (CapturedInput) -> Void)?
    private var monitor: Any?

    static var hasPermission: Bool {
        AXIsProcessTrusted()
    }

    static func requestPermission() {
        let options = [
            "AXTrustedCheckOptionPrompt": true
        ] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let captured = Self.capture(from: event)
            Task { @MainActor in
                self?.onInput?(captured)
            }
        }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }

    private nonisolated static func capture(from event: NSEvent) -> CapturedInput {
        let app = NSWorkspace.shared.frontmostApplication?.localizedName ?? "Unknown"
        let title = frontmostWindowTitle()
        let input = map(event)
        return CapturedInput(input: input, appName: app, windowTitle: title)
    }

    private nonisolated static func map(_ event: NSEvent) -> TextInput {
        let modifiers = event.modifierFlags.intersection([.command, .control, .option])
        if !modifiers.isEmpty {
            return .shortcut(key: event.charactersIgnoringModifiers ?? "")
        }

        switch event.keyCode {
        case 36, 76:
            return .enter
        case 48:
            return .tab
        case 49:
            return .space
        case 51:
            return .backspace
        default:
            guard let characters = event.characters, !characters.isEmpty else {
                return .ignored
            }
            return .character(characters)
        }
    }

    private nonisolated static func frontmostWindowTitle() -> String? {
        guard
            let frontmostApplication = NSWorkspace.shared.frontmostApplication,
            let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]]
        else {
            return nil
        }

        let processIdentifier = frontmostApplication.processIdentifier
        return windows.first { window in
            window[kCGWindowOwnerPID as String] as? pid_t == processIdentifier
        }?[kCGWindowName as String] as? String
    }
}
