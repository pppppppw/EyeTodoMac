import AppKit
import Combine
import SwiftUI

@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private let draft = MenuBarDraft()
    private var makePopoverContent: (() -> NSViewController)?
    private var phaseCancellable: AnyCancellable?
    private var timerCancellable: AnyCancellable?
    private var languageCancellable: AnyCancellable?
    private weak var focusController: FocusController?

    func configure(
        store: AppStore,
        focusController: FocusController,
        launchAtLoginManager: LaunchAtLoginManager,
        onOpenDashboard: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void
    ) {
        self.focusController = focusController
        popover.behavior = .transient
        popover.delegate = self
        makePopoverContent = { [weak self, draft] in
            NSHostingController(
                rootView: MenuBarDashboardView(
                    onOpenDashboard: {
                        self?.closePopover()
                        onOpenDashboard()
                    },
                    onOpenSettings: {
                        self?.closePopover()
                        onOpenSettings()
                    },
                    draft: draft
                )
                .environmentObject(store)
                .environmentObject(focusController)
                .environmentObject(launchAtLoginManager)
            )
        }

        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            button.sendAction(on: [.leftMouseUp])
            button.imagePosition = .imageLeading
            button.imageScaling = .scaleProportionallyUpOrDown
            button.font = .systemFont(ofSize: 12, weight: .semibold)
            button.toolTip = "EyeTodoMac"
        }

        phaseCancellable = focusController.$phase.removeDuplicates().sink { [weak self] phase in
            self?.statusItem.button?.image = EyeTodoIconFactory.statusItemImage(for: phase)
            self?.updateTitle(phase: phase)
        }
        timerCancellable = focusController.countdown.$secondsRemaining.removeDuplicates().sink { [weak self] seconds in
            self?.updateTitle(seconds: seconds)
        }
        languageCancellable = store.$settings.map(\.appLanguage).removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.updateTitle()
        }
    }

    @objc
    private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            closePopover()
        } else {
            popover.contentViewController = makePopoverContent?()
            guard popover.contentViewController != nil else { return }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.becomeKey()
        }
    }

    private func closePopover() {
        popover.performClose(nil)
    }

    func popoverDidClose(_ notification: Notification) {
        popover.contentViewController = nil
    }

    private func updateTitle(phase: FocusPhase? = nil, seconds: Int? = nil) {
        guard let button = statusItem.button, let focusController else { return }
        let title = (phase ?? focusController.phase) == .idle
            ? (L10n.language == .chinese ? "护眼" : "Eye")
            : FocusCountdown.format(seconds ?? focusController.secondsRemaining)
        if button.title != title {
            button.title = title
        }
    }
}

@MainActor
enum EyeTodoIconFactory {
    static func makeAppIcon(size: CGFloat = 512) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()

        let rect = NSRect(x: 0, y: 0, width: size, height: size)
        let base = NSBezierPath(roundedRect: rect, xRadius: size * 0.22, yRadius: size * 0.22)
        NSColor(calibratedRed: 0.95, green: 0.77, blue: 0.45, alpha: 1).setFill()
        base.fill()

        let glowRect = rect.insetBy(dx: size * 0.06, dy: size * 0.06)
        let glow = NSBezierPath(roundedRect: glowRect, xRadius: size * 0.18, yRadius: size * 0.18)
        NSColor(calibratedRed: 1.0, green: 0.94, blue: 0.78, alpha: 0.38).setFill()
        glow.fill()

        let eye = NSBezierPath()
        eye.move(to: NSPoint(x: size * 0.18, y: size * 0.48))
        eye.curve(to: NSPoint(x: size * 0.82, y: size * 0.48),
                  controlPoint1: NSPoint(x: size * 0.30, y: size * 0.72),
                  controlPoint2: NSPoint(x: size * 0.70, y: size * 0.72))
        eye.curve(to: NSPoint(x: size * 0.18, y: size * 0.48),
                  controlPoint1: NSPoint(x: size * 0.70, y: size * 0.24),
                  controlPoint2: NSPoint(x: size * 0.30, y: size * 0.24))
        eye.close()
        NSColor(calibratedRed: 0.28, green: 0.20, blue: 0.11, alpha: 0.94).setFill()
        eye.fill()

        let iris = NSBezierPath(ovalIn: NSRect(x: size * 0.42, y: size * 0.39, width: size * 0.16, height: size * 0.16))
        NSColor(calibratedRed: 1.0, green: 0.95, blue: 0.84, alpha: 1).setFill()
        iris.fill()

        let pupil = NSBezierPath(ovalIn: NSRect(x: size * 0.458, y: size * 0.428, width: size * 0.084, height: size * 0.084))
        NSColor(calibratedRed: 0.28, green: 0.20, blue: 0.11, alpha: 1).setFill()
        pupil.fill()

        let sheetRect = NSRect(x: size * 0.56, y: size * 0.56, width: size * 0.20, height: size * 0.18)
        let sheet = NSBezierPath(roundedRect: sheetRect, xRadius: size * 0.04, yRadius: size * 0.04)
        NSColor.white.withAlphaComponent(0.94).setFill()
        sheet.fill()

        let check = NSBezierPath()
        check.lineWidth = max(size * 0.024, 6)
        check.lineCapStyle = .round
        check.lineJoinStyle = .round
        check.move(to: NSPoint(x: size * 0.60, y: size * 0.62))
        check.line(to: NSPoint(x: size * 0.64, y: size * 0.58))
        check.line(to: NSPoint(x: size * 0.71, y: size * 0.67))
        NSColor(calibratedRed: 0.17, green: 0.49, blue: 0.35, alpha: 1).setStroke()
        check.stroke()

        image.unlockFocus()
        return image
    }

    private static let idleImage = makeStatusItemImage(for: .idle)
    private static let focusImage = makeStatusItemImage(for: .focusing)
    private static let restImage = makeStatusItemImage(for: .resting)

    static func statusItemImage(for phase: FocusPhase) -> NSImage {
        switch phase {
        case .idle: idleImage
        case .focusing: focusImage
        case .resting: restImage
        }
    }

    private static func makeStatusItemImage(for phase: FocusPhase) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()

        let bounds = NSRect(origin: .zero, size: size)
        let badgeRect = bounds.insetBy(dx: 1, dy: 1)

        let fillColor: NSColor
        switch phase {
        case .idle:
            fillColor = NSColor(calibratedRed: 0.22, green: 0.56, blue: 0.92, alpha: 1)
        case .focusing:
            fillColor = NSColor(calibratedRed: 0.95, green: 0.56, blue: 0.16, alpha: 1)
        case .resting:
            fillColor = NSColor(calibratedRed: 0.25, green: 0.68, blue: 0.46, alpha: 1)
        }

        let badge = NSBezierPath(roundedRect: badgeRect, xRadius: 5, yRadius: 5)
        fillColor.setFill()
        badge.fill()

        NSColor.white.setStroke()
        NSColor.white.setFill()

        switch phase {
        case .idle:
            for offset in [5.0, 8.5, 12.0] {
                let line = NSBezierPath()
                line.lineWidth = 1.6
                line.lineCapStyle = .round
                line.move(to: NSPoint(x: 5, y: offset))
                line.line(to: NSPoint(x: 13, y: offset))
                line.stroke()
            }
        case .focusing:
            let ring = NSBezierPath(ovalIn: NSRect(x: 4.5, y: 4.5, width: 9, height: 9))
            ring.lineWidth = 1.6
            ring.stroke()

            let minuteHand = NSBezierPath()
            minuteHand.lineWidth = 1.5
            minuteHand.lineCapStyle = .round
            minuteHand.move(to: NSPoint(x: 9, y: 9))
            minuteHand.line(to: NSPoint(x: 9, y: 12))
            minuteHand.stroke()

            let hourHand = NSBezierPath()
            hourHand.lineWidth = 1.5
            hourHand.lineCapStyle = .round
            hourHand.move(to: NSPoint(x: 9, y: 9))
            hourHand.line(to: NSPoint(x: 11.5, y: 7.5))
            hourHand.stroke()
        case .resting:
            let eye = NSBezierPath()
            eye.lineWidth = 1.6
            eye.move(to: NSPoint(x: 3.5, y: 9))
            eye.curve(to: NSPoint(x: 14.5, y: 9),
                      controlPoint1: NSPoint(x: 6.0, y: 13.0),
                      controlPoint2: NSPoint(x: 12.0, y: 13.0))
            eye.curve(to: NSPoint(x: 3.5, y: 9),
                      controlPoint1: NSPoint(x: 12.0, y: 5.0),
                      controlPoint2: NSPoint(x: 6.0, y: 5.0))
            eye.stroke()

            let pupil = NSBezierPath(ovalIn: NSRect(x: 7.0, y: 7.0, width: 4, height: 4))
            pupil.fill()
        }

        image.unlockFocus()
        image.isTemplate = false
        return image
    }
}
