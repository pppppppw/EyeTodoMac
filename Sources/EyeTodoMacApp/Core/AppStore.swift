import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var tasks: [TaskItem]
    @Published private(set) var focusLogs: [FocusLog]
    @Published private(set) var settings: EyeCareSettings
    @Published var filter: TaskFilter {
        didSet {
            if filter != oldValue { save() }
        }
    }
    private(set) var overlayImageURL: URL?
    let overlayBackground = OverlayBackgroundCache()

    init() {
        if let state = Self.loadState() {
            self.tasks = state.tasks
            self.focusLogs = state.focusLogs
            self.settings = state.settings
            self.overlayImageURL = Self.resolvedOverlayImageURL(for: state.settings.overlayImagePath)
            self.filter = state.filter
            L10n.use(state.settings.appLanguage)
        } else {
            self.tasks = [
                TaskItem(title: L10n.reviewTodayPriorities),
                TaskItem(title: L10n.eyeBreakSeedTask)
            ]
            self.focusLogs = []
            self.settings = EyeCareSettings()
            self.filter = .active
            L10n.use(settings.appLanguage)
            save()
        }
    }

    var filteredTasks: [TaskItem] {
        switch filter {
        case .all:
            return tasks
        case .active:
            return tasks.filter { !$0.isDone }
        case .done:
            return tasks.filter { $0.isDone }
        }
    }

    var activeTasks: [TaskItem] {
        tasks.filter { !$0.isDone }
    }

    var completedTaskCount: Int {
        tasks.filter(\.isDone).count
    }

    var focusMinutesToday: Int {
        focusLogs
            .filter { Calendar.current.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.minutes }
    }

    var focusSessionsToday: Int {
        focusLogs.filter { Calendar.current.isDateInToday($0.date) }.count
    }

    var totalFocusMinutes: Int {
        focusLogs.reduce(0) { $0 + $1.minutes }
    }

    var totalFocusSessions: Int {
        focusLogs.count
    }

    var dailySummaries: [DailySummary] {
        let calendar = Calendar.current
        let logGroups = Dictionary(grouping: focusLogs) { calendar.startOfDay(for: $0.date) }
        let completionDates = tasks.compactMap(\.completedAt)
        let completionGroups = Dictionary(grouping: completionDates) { calendar.startOfDay(for: $0) }
        let allDays = Set(logGroups.keys).union(completionGroups.keys)

        return allDays
            .map { day in
                let dayLogs = logGroups[day] ?? []
                let dayCompletions = completionGroups[day] ?? []
                return DailySummary(
                    date: day,
                    focusMinutes: dayLogs.reduce(0) { $0 + $1.minutes },
                    sessionCount: dayLogs.count,
                    completedTaskCount: dayCompletions.count
                )
            }
            .sorted { $0.date > $1.date }
    }

    var recentFocusLogs: [FocusLog] {
        focusLogs.sorted { $0.date > $1.date }
    }

    func addTask(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        tasks.insert(TaskItem(title: trimmed), at: 0)
        save()
    }

    func toggleTask(_ task: TaskItem) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        var updated = tasks[index]
        updated.isDone.toggle()
        updated.completedAt = updated.isDone ? .now : nil
        tasks[index] = updated
        save()
    }

    func deleteTask(_ task: TaskItem) {
        tasks.removeAll { $0.id == task.id }
        save()
    }

    func updateTaskTitle(taskID: UUID, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let index = tasks.firstIndex(where: { $0.id == taskID }) else { return }
        tasks[index].title = trimmed
        save()
    }

    func moveTask(_ taskID: UUID, relativeTo targetID: UUID) {
        let reordered = TaskOrdering.movingTask(taskID, relativeTo: targetID, in: tasks)
        guard reordered != tasks else { return }
        tasks = reordered
        save()
    }

    func updateSettings(_ update: (inout EyeCareSettings) -> Void) {
        var updated = settings
        update(&updated)
        updated.focusMinutes = max(1, min(180, updated.focusMinutes))
        updated.microBreakSeconds = max(5, min(300, updated.microBreakSeconds))
        updated.closeButtonDelaySeconds = max(0, min(300, updated.closeButtonDelaySeconds))
        updated.overlayFadeSeconds = max(0, min(10, updated.overlayFadeSeconds))
        guard updated != settings else { return }
        if updated.overlayImagePath != settings.overlayImagePath {
            overlayBackground.invalidate()
            overlayImageURL = Self.resolvedOverlayImageURL(for: updated.overlayImagePath)
        }
        if updated.appLanguage != settings.appLanguage {
            L10n.use(updated.appLanguage)
        }
        settings = updated
        save()
    }

    func setOverlayImage(from sourceURL: URL) {
        do {
            let previousImagePath = settings.overlayImagePath
            let importedURL = try Self.importOverlayImage(from: sourceURL)
            updateSettings { $0.overlayImagePath = importedURL.lastPathComponent }
            Self.removeImportedOverlayImageIfNeeded(path: previousImagePath)
        } catch {
            print("Failed to import overlay image: \(error)")
        }
    }

    func clearOverlayImage() {
        let previousImagePath = settings.overlayImagePath
        updateSettings { $0.overlayImagePath = nil }
        Self.removeImportedOverlayImageIfNeeded(path: previousImagePath)
    }

    func logFocusSession(minutes: Int, taskID: UUID?) {
        let snapshot = tasks.first(where: { $0.id == taskID })?.title
        focusLogs.insert(
            FocusLog(taskID: taskID, taskTitleSnapshot: snapshot, minutes: minutes),
            at: 0
        )
        save()
    }

    func title(for taskID: UUID?) -> String {
        guard let taskID else { return L10n.quickFocus }
        return tasks.first(where: { $0.id == taskID })?.title ?? L10n.quickFocus
    }

    private func save() {
        let state = PersistedState(
            tasks: tasks,
            focusLogs: focusLogs,
            settings: settings,
            filter: filter
        )

        do {
            let url = try Self.storageURL()
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(state)
            try data.write(to: url, options: .atomic)
        } catch {
            print("Failed to save state: \(error)")
        }
    }

    private static func loadState() -> PersistedState? {
        do {
            let url = try storageURL()
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(PersistedState.self, from: data)
        } catch {
            return nil
        }
    }

    private static func storageDirectoryURL() throws -> URL {
        let fm = FileManager.default
        let base = try fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appendingPathComponent("EyeTodoMac", isDirectory: true)
        try fm.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: nil
        )
        return directory
    }

    private static func storageURL() throws -> URL {
        try storageDirectoryURL().appendingPathComponent("state.json")
    }

    private static func overlayImagesDirectoryURL() throws -> URL {
        let directory = try storageDirectoryURL().appendingPathComponent("OverlayImages", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true,
            attributes: nil
        )
        return directory
    }

    private static func importOverlayImage(from sourceURL: URL) throws -> URL {
        let directory = try overlayImagesDirectoryURL()
        let fileExtension = sourceURL.pathExtension.isEmpty ? "image" : sourceURL.pathExtension
        let targetURL = directory.appendingPathComponent(UUID().uuidString).appendingPathExtension(fileExtension)

        let canAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if canAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        try FileManager.default.copyItem(at: sourceURL, to: targetURL)
        return targetURL
    }

    private static func resolvedOverlayImageURL(for storedPath: String?) -> URL? {
        guard let storedPath, !storedPath.isEmpty else { return nil }

        if storedPath.hasPrefix("/") {
            let legacyURL = URL(fileURLWithPath: storedPath)
            return FileManager.default.fileExists(atPath: legacyURL.path) ? legacyURL : nil
        }

        guard let directory = try? overlayImagesDirectoryURL() else { return nil }
        let url = directory.appendingPathComponent(storedPath)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private static func removeImportedOverlayImageIfNeeded(path: String?) {
        guard let path, !path.isEmpty, !path.hasPrefix("/") else { return }
        guard let directory = try? overlayImagesDirectoryURL() else { return }
        let url = directory.appendingPathComponent(path)
        try? FileManager.default.removeItem(at: url)
    }
}
