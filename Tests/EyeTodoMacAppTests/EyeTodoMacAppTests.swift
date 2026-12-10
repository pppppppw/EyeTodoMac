import Combine
import Foundation
import Testing
@testable import EyeTodoMacApp

struct EyeTodoMacAppTests {
    @Test
    func taskFilterTitlesHaveStableRawValues() {
        #expect(TaskFilter.all.rawValue == "all")
        #expect(TaskFilter.active.rawValue == "active")
        #expect(TaskFilter.done.rawValue == "done")
    }

    @Test
    func taskOrderingMovesItemsUpAndDownRelativeToTargets() {
        let first = TaskItem(title: "First")
        let second = TaskItem(title: "Second")
        let third = TaskItem(title: "Third")
        let tasks = [first, second, third]

        let movedDown = TaskOrdering.movingTask(first.id, relativeTo: second.id, in: tasks)
        #expect(movedDown.map(\.id) == [second.id, first.id, third.id])

        let movedUp = TaskOrdering.movingTask(third.id, relativeTo: second.id, in: tasks)
        #expect(movedUp.map(\.id) == [first.id, third.id, second.id])

        let movedToEnd = TaskOrdering.movingTask(first.id, relativeTo: third.id, in: tasks)
        #expect(movedToEnd.map(\.id) == [second.id, third.id, first.id])
    }

    @Test
    func taskOrderingIgnoresUnknownOrIdenticalTasks() {
        let first = TaskItem(title: "First")
        let second = TaskItem(title: "Second")
        let tasks = [first, second]

        #expect(TaskOrdering.movingTask(first.id, relativeTo: first.id, in: tasks) == tasks)
        #expect(TaskOrdering.movingTask(UUID(), relativeTo: second.id, in: tasks) == tasks)
        #expect(TaskOrdering.movingTask(first.id, relativeTo: UUID(), in: tasks) == tasks)
    }

    @Test
    func eyeCareSettingsDecodeMissingFieldsWithDefaults() throws {
        let data = #"{"focusMinutes":45}"#.data(using: .utf8)!
        let settings = try JSONDecoder().decode(EyeCareSettings.self, from: data)

        #expect(settings.focusMinutes == 45)
        #expect(settings.microBreakSeconds == 20)
        #expect(settings.overlayFadeSeconds == 2)
        #expect(settings.closeButtonDelaySeconds == 20)
        #expect(settings.warmTheme)
        #expect(settings.soundEnabled)
        #expect(!settings.pauseEyeReminderWhenIdle)
        #expect(settings.overlayImagePath == nil)
    }

    @Test
    @MainActor
    func focusControllerStartsAndStopsSession() {
        let controller = FocusController()
        controller.settingsProvider = {
            var settings = EyeCareSettings()
            settings.focusMinutes = 25
            return settings
        }

        let taskID = UUID()
        controller.startFocus(taskID: taskID)

        #expect(controller.phase == .focusing)
        #expect(controller.secondsRemaining == 25 * 60)
        #expect(controller.linkedTaskID == taskID)
        #expect(!controller.isPaused)

        controller.togglePause()
        #expect(controller.isPaused)

        controller.stop()
        #expect(controller.phase == .idle)
        #expect(controller.secondsRemaining == 0)
        #expect(controller.linkedTaskID == nil)
        #expect(!controller.isPaused)
    }

    @Test
    @MainActor
    func countdownUpdatesIndependentlyAndPauses() async throws {
        let controller = FocusController()
        controller.settingsProvider = { EyeCareSettings() }
        controller.startFocus(taskID: nil)
        defer { controller.stop() }

        let initialSeconds = controller.secondsRemaining
        var sessionUpdates = 0
        let observer = controller.objectWillChange.sink { sessionUpdates += 1 }
        defer { observer.cancel() }

        for _ in 0..<30 where controller.secondsRemaining == initialSeconds {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(controller.secondsRemaining < initialSeconds)
        #expect(sessionUpdates == 0)

        controller.togglePause()
        let pausedSeconds = controller.secondsRemaining
        try await Task.sleep(for: .milliseconds(1_150))
        #expect(controller.secondsRemaining == pausedSeconds)

        controller.togglePause()
        for _ in 0..<30 where controller.secondsRemaining == pausedSeconds {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(controller.secondsRemaining < pausedSeconds)
    }

    @Test
    @MainActor
    func overlayBackgroundReusesTheDecodedImageUntilTheFileChanges() async throws {
        let imageURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("png")
        defer { try? FileManager.default.removeItem(at: imageURL) }
        let png = try #require(Data(base64Encoded:
            "iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAAD0lEQVR4nGP8z8DAwMAAAAYIAQHLR3Z1AAAAAElFTkSuQmCC"
        ))
        try png.write(to: imageURL)

        let cache = OverlayBackgroundCache()
        let initialImage = await cache.load(imageURL)
        let first = try #require(initialImage)
        let repeated = await cache.load(imageURL)
        #expect(repeated === first)

        try FileManager.default.setAttributes(
            [.modificationDate: Date.now.addingTimeInterval(-10)],
            ofItemAtPath: imageURL.path
        )
        let updatedImage = await cache.load(imageURL)
        let updated = try #require(updatedImage)
        #expect(updated !== first)

        cache.invalidate()
        let reloadedImage = await cache.load(imageURL)
        let reloaded = try #require(reloadedImage)
        #expect(reloaded !== updated)
    }
}
