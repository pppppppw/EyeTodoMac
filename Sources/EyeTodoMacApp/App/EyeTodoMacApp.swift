import AppKit
import Combine
import SwiftUI
#if !SWIFT_PACKAGE
@main
#endif
public struct EyeTodoMacApp: App {
    public init() {}

    @NSApplicationDelegateAdaptor(EyeTodoMacAppDelegate.self) private var appDelegate

    public var body: some Scene {
        Settings { EmptyView() }
            .commands {
                CommandGroup(replacing: .appSettings) {
                    Button(L10n.settingsWindowTitle, action: appDelegate.openSettingsWindow)
                        .keyboardShortcut(",")
                }
                CommandGroup(replacing: .newItem) {
                    Button(L10n.openDashboard, action: appDelegate.openMainWindow)
                        .keyboardShortcut("n")
                }
            }
    }
}

@MainActor
final class EyeTodoMacAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let store: AppStore
    let focusController: FocusController
    let launchAtLoginManager: LaunchAtLoginManager

    private let statusBarController = StatusBarController()
    private var focusAlertCancellable: AnyCancellable?
    private var dashboardWindow: NSWindow?
    private var settingsWindow: NSWindow?

    override init() {
        store = AppStore()
        focusController = FocusController()
        launchAtLoginManager = LaunchAtLoginManager()
        super.init()

        focusController.settingsProvider = { [weak self] in
            self?.store.settings ?? EyeCareSettings()
        }
        focusController.focusCompletionHandler = { [weak self] minutes, taskID in
            self?.store.logFocusSession(minutes: minutes, taskID: taskID)
        }
        focusController.notificationHandler = { title, message, soundEnabled in
            NotificationManager.shared.send(
                title: title,
                body: message,
                sound: soundEnabled
            )
        }
        focusAlertCancellable = focusController.$activeAlert.sink { [weak self] reminder in
            Task { @MainActor in
                self?.syncBreakOverlay(reminder)
            }
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationManager.shared.requestAuthorizationIfNeeded()
        NSApp.setActivationPolicy(.regular)
        #if SWIFT_PACKAGE
        NSApp.applicationIconImage = EyeTodoIconFactory.makeAppIcon()
        #endif
        statusBarController.configure(
            store: store,
            focusController: focusController,
            launchAtLoginManager: launchAtLoginManager,
            onOpenDashboard: { [weak self] in self?.openMainWindow() },
            onOpenSettings: { [weak self] in self?.openSettingsWindow() }
        )
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if dashboardWindow?.isVisible != true || dashboardWindow?.isMiniaturized == true {
            openMainWindow()
            return false
        }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        window.contentViewController = nil
        if window === dashboardWindow {
            dashboardWindow = nil
        } else if window === settingsWindow {
            settingsWindow = nil
        }
    }

    fileprivate func openMainWindow() {
        if let dashboardWindow {
            if dashboardWindow.isMiniaturized {
                dashboardWindow.deminiaturize(nil)
            }
            dashboardWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1180, height: 820),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "EyeTodoMac"
        let initialFrame = window.frame
        window.contentMinSize = NSSize(width: 720, height: 560)
        window.isReleasedWhenClosed = false
        window.delegate = self
        let controller = NSHostingController(
            rootView: ContentView()
                .environmentObject(store)
                .environmentObject(focusController)
        )
        controller.sizingOptions = []
        window.contentViewController = controller
        window.setFrame(initialFrame, display: false)
        window.center()
        window.setFrameUsingName("EyeTodoDashboard")
        window.setFrameAutosaveName("EyeTodoDashboard")
        dashboardWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    fileprivate func openSettingsWindow() {
        if let settingsWindow {
            settingsWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 540, height: 600),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = L10n.settingsWindowTitle
        let initialFrame = window.frame
        window.contentMinSize = NSSize(width: 460, height: 520)
        window.isReleasedWhenClosed = false
        window.delegate = self
        let controller = NSHostingController(
            rootView: SettingsWindowView()
                .environmentObject(store)
                .environmentObject(focusController)
                .environmentObject(launchAtLoginManager)
        )
        controller.sizingOptions = []
        window.contentViewController = controller
        window.setFrame(initialFrame, display: false)
        window.center()
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func syncBreakOverlay(_ reminder: FocusAlertMessage?) {
        guard let reminder else {
            BreakOverlayManager.shared.close()
            if focusController.phase == .idle {
                store.overlayBackground.invalidate()
            }
            return
        }

        BreakOverlayManager.shared.show(fadeSeconds: store.settings.overlayFadeSeconds) {
            BreakOverlayView(reminder: reminder)
                .environmentObject(store)
                .environmentObject(focusController)
                .preferredColorScheme(store.settings.preferredColorScheme)
        }
    }
}
