import Foundation
import SwiftUI

@MainActor
final class FocusCountdown: ObservableObject {
    @Published private(set) var secondsRemaining = 0
    private var duration = 0

    var formattedRemaining: String {
        Self.format(secondsRemaining)
    }

    var progress: Double {
        guard duration > 0 else { return 0 }
        return 1 - Double(secondsRemaining) / Double(duration)
    }

    func nextEyeBreakText(for phase: FocusPhase) -> String {
        switch phase {
        case .idle:
            return L10n.noReminderScheduled
        case .focusing:
            return L10n.nextEyeBreak(minutes: secondsRemaining / 60, seconds: secondsRemaining % 60)
        case .resting:
            return L10n.microBreakDueNow
        }
    }

    func update(remaining: Int, duration: Int) {
        guard remaining != secondsRemaining || duration != self.duration else { return }
        self.duration = duration
        secondsRemaining = remaining
    }

    static func format(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

@MainActor
final class FocusController: ObservableObject {
    @Published private(set) var phase: FocusPhase = .idle
    @Published private(set) var linkedTaskID: UUID?
    @Published private(set) var isPaused = false
    @Published var activeAlert: FocusAlertMessage?

    let countdown = FocusCountdown()
    var settingsProvider: (() -> EyeCareSettings)?
    var focusCompletionHandler: ((Int, UUID?) -> Void)?
    var notificationHandler: ((String, String, Bool) -> Void)?

    private var timer: Timer?
    private var deadline: TimeInterval?
    private var pausedRemaining: TimeInterval = 0
    private var activePhaseDuration = 0
    private var completedFocusMinutes = 0

    var phaseTitle: String { phase.title }
    var secondsRemaining: Int { countdown.secondsRemaining }

    func startFocus(taskID: UUID?) {
        guard let settings = settingsProvider?() else { return }
        linkedTaskID = taskID
        beginFocus(settings: settings)
    }

    func togglePause() {
        guard phase != .idle else { return }
        if let deadline {
            let remaining = deadline - ProcessInfo.processInfo.systemUptime
            guard remaining > 0 else {
                advancePhase()
                return
            }
            pausedRemaining = remaining
            self.deadline = nil
            stopTicker()
            isPaused = true
            updateCountdown(remaining: remaining)
        } else {
            isPaused = false
            runCountdown(remaining: pausedRemaining)
        }
    }

    func stop() {
        stopTicker()
        deadline = nil
        phase = .idle
        linkedTaskID = nil
        isPaused = false
        activePhaseDuration = 0
        updateCountdown(remaining: 0)
        activeAlert = nil
    }

    func skipCurrentBreak() {
        guard phase == .resting, let settings = settingsProvider?() else { return }
        beginFocus(settings: settings)
    }

    func extendCurrentBreak(by seconds: Int) {
        guard phase == .resting, seconds > 0 else { return }
        let extensionDuration = Double(seconds)
        activePhaseDuration += seconds
        if let deadline {
            let remaining = max(0, deadline - ProcessInfo.processInfo.systemUptime)
            runCountdown(remaining: remaining + extensionDuration)
        } else {
            pausedRemaining += extensionDuration
            updateCountdown(remaining: pausedRemaining)
        }
    }

    private func beginFocus(settings: EyeCareSettings) {
        activeAlert = nil
        completedFocusMinutes = min(max(settings.focusMinutes, 1), 180)
        beginPhase(.focusing, duration: completedFocusMinutes * 60)
    }

    private func beginPhase(_ phase: FocusPhase, duration: Int) {
        self.phase = phase
        isPaused = false
        activePhaseDuration = duration
        runCountdown(remaining: Double(duration))
    }

    private func runCountdown(remaining: TimeInterval) {
        stopTicker()
        deadline = ProcessInfo.processInfo.systemUptime + remaining
        updateCountdown(remaining: remaining)

        // Align the first fire with the next displayed second, including after resume.
        let firstDelay = remaining - ceil(remaining) + 1
        let timer = Timer(fire: Date(timeIntervalSinceNow: firstDelay), interval: 1, repeats: true) { [weak self] timer in
            let hasController = MainActor.assumeIsolated {
                guard let self else { return false }
                self.tick()
                return true
            }
            if !hasController {
                timer.invalidate()
            }
        }
        timer.tolerance = 0.1
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopTicker() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard let deadline else { return }
        let remaining = deadline - ProcessInfo.processInfo.systemUptime
        if remaining <= 0 {
            advancePhase()
        } else {
            updateCountdown(remaining: remaining)
        }
    }

    private func updateCountdown(remaining: TimeInterval) {
        countdown.update(remaining: Int(ceil(remaining)), duration: activePhaseDuration)
    }

    private func advancePhase() {
        guard let settings = settingsProvider?() else {
            stop()
            return
        }

        switch phase {
        case .focusing:
            let breakSeconds = min(max(settings.microBreakSeconds, 5), 300)
            beginPhase(.resting, duration: breakSeconds)
            let breakDisplay = breakSeconds >= 60
                ? "\(breakSeconds / 60) \(L10n.minuteUnit)"
                : "\(breakSeconds) \(L10n.secondUnit)"
            let message = L10n.focusCompleteRestMessage(display: breakDisplay)
            activeAlert = FocusAlertMessage(
                title: L10n.sessionDoneTitle,
                message: message,
                countdownSeconds: breakSeconds,
                closeButtonDelaySeconds: min(settings.closeButtonDelaySeconds, breakSeconds),
                distancePrompt: L10n.longBreakPrompt
            )
            focusCompletionHandler?(completedFocusMinutes, linkedTaskID)
            notificationHandler?(L10n.sessionDoneTitle, message, settings.soundEnabled)
        case .resting:
            beginFocus(settings: settings)
            notificationHandler?(L10n.breakCompleteTitle, L10n.breakCompleteMessage, settings.soundEnabled)
        case .idle:
            break
        }
    }
}
