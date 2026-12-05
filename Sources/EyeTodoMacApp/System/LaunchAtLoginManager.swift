import Foundation
import ServiceManagement

@MainActor
final class LaunchAtLoginManager: ObservableObject {
    @Published private(set) var isEnabled = false

    init() {
        refresh()
    }

    var isAvailable: Bool {
        #if os(macOS)
        if #available(macOS 13.0, *) {
            return Bundle.main.bundleURL.pathExtension == "app"
        }
        #endif
        return false
    }

    func refresh() {
        guard isAvailable else {
            isEnabled = false
            return
        }

        if #available(macOS 13.0, *) {
            let status = SMAppService.mainApp.status
            isEnabled = status == .enabled || status == .requiresApproval
        }
    }

    func setEnabled(_ enabled: Bool) {
        guard isAvailable else {
            isEnabled = false
            return
        }

        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
                refresh()
            } catch {
                refresh()
                print("Launch at login update failed: \(error)")
            }
        }
    }
}
