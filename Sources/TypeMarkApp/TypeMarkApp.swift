import SwiftUI
import TypeMarkCore

@main
struct TypeMarkApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var controller = MenuBarController()

    var body: some Scene {
        MenuBarExtra(controller.statusTitle, systemImage: controller.statusSystemImage) {
            if let lastInput = controller.lastInputAt {
                Text("Last input: \(lastInput.formatted(date: .omitted, time: .standard))")
            } else {
                Text("Last input: None")
            }

            if let lastSaved = controller.lastSavedAt {
                Text("Last save: \(lastSaved.formatted(date: .omitted, time: .standard))")
            } else {
                Text("Last save: None")
            }

            if let wordCount = controller.lastSavedWordCount {
                Text("Saved words today: \(wordCount)")
            }

            if let error = controller.lastErrorMessage {
                Text(error)
            }

            if !controller.hasInputPermission {
                Divider()

                Button("Request Permission") {
                    controller.requestInputPermission()
                }

                Button("Open Privacy Settings") {
                    controller.openPrivacySettings()
                }
            }

            Divider()

            Button(controller.isRecording ? "Pause Recording" : "Resume Recording") {
                controller.toggleRecording()
            }

            Button("Open Today's Log") {
                controller.openTodayLog()
            }

            Button("Open Logs Folder") {
                controller.openLogsFolder()
            }

            Button("Export Last 7 Days") {
                controller.exportLastSevenDays()
            }

            Button("Write Diagnostic Sample") {
                controller.writeDiagnosticSample()
            }

            Button("Settings") {
                controller.openSettings()
            }

            Divider()

            Button("Quit") {
                controller.quit()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                controller.refreshPermissionState()
            }
        }
    }
}
