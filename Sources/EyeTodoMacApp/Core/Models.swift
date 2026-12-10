import Foundation
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system:
            return L10n.followSystem
        case .light:
            return L10n.lightMode
        case .dark:
            return L10n.darkMode
        }
    }
}

enum TaskFilter: String, CaseIterable, Identifiable, Codable {
    case all
    case active
    case done

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:
            return L10n.all
        case .active:
            return L10n.active
        case .done:
            return L10n.done
        }
    }
}

struct TaskItem: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var isDone: Bool
    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        isDone: Bool = false,
        createdAt: Date = .now,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}

enum TaskOrdering {
    static func movingTask(
        _ taskID: UUID,
        relativeTo targetID: UUID,
        in tasks: [TaskItem]
    ) -> [TaskItem] {
        guard taskID != targetID,
              let sourceIndex = tasks.firstIndex(where: { $0.id == taskID }),
              let targetIndex = tasks.firstIndex(where: { $0.id == targetID })
        else {
            return tasks
        }

        var reordered = tasks
        let task = reordered.remove(at: sourceIndex)
        guard let targetIndexAfterRemoval = reordered.firstIndex(where: { $0.id == targetID }) else {
            return tasks
        }

        let insertionIndex = sourceIndex < targetIndex
            ? targetIndexAfterRemoval + 1
            : targetIndexAfterRemoval
        reordered.insert(task, at: insertionIndex)
        return reordered
    }
}

struct FocusLog: Identifiable, Codable, Equatable {
    var id: UUID
    var taskID: UUID?
    var taskTitleSnapshot: String?
    var minutes: Int
    var date: Date

    init(
        id: UUID = UUID(),
        taskID: UUID?,
        taskTitleSnapshot: String?,
        minutes: Int,
        date: Date = .now
    ) {
        self.id = id
        self.taskID = taskID
        self.taskTitleSnapshot = taskTitleSnapshot
        self.minutes = minutes
        self.date = date
    }
}

struct EyeCareSettings: Codable, Equatable {
    var focusMinutes: Int = 20
    var microBreakSeconds: Int = 20
    var overlayFadeSeconds: Int = 2
    var closeButtonDelaySeconds: Int = 20
    var warmTheme: Bool = true
    var appAppearance: AppAppearance = .system
    var appLanguage: AppLanguage = .systemDefault
    var soundEnabled: Bool = true
    var pauseEyeReminderWhenIdle: Bool = false
    var overlayImagePath: String? = nil

    enum CodingKeys: String, CodingKey {
        case focusMinutes
        case microBreakSeconds
        case overlayFadeSeconds
        case closeButtonDelaySeconds
        case warmTheme
        case appAppearance
        case appLanguage
        case soundEnabled
        case pauseEyeReminderWhenIdle
        case overlayImagePath
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        focusMinutes = try container.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? 20
        microBreakSeconds = try container.decodeIfPresent(Int.self, forKey: .microBreakSeconds) ?? 20
        overlayFadeSeconds = try container.decodeIfPresent(Int.self, forKey: .overlayFadeSeconds) ?? 2
        closeButtonDelaySeconds = try container.decodeIfPresent(Int.self, forKey: .closeButtonDelaySeconds) ?? 20
        warmTheme = try container.decodeIfPresent(Bool.self, forKey: .warmTheme) ?? true
        appAppearance = try container.decodeIfPresent(AppAppearance.self, forKey: .appAppearance) ?? .system
        appLanguage = try container.decodeIfPresent(AppLanguage.self, forKey: .appLanguage) ?? .systemDefault
        soundEnabled = try container.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? true
        pauseEyeReminderWhenIdle = try container.decodeIfPresent(Bool.self, forKey: .pauseEyeReminderWhenIdle) ?? false
        overlayImagePath = try container.decodeIfPresent(String.self, forKey: .overlayImagePath)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(focusMinutes, forKey: .focusMinutes)
        try container.encode(microBreakSeconds, forKey: .microBreakSeconds)
        try container.encode(overlayFadeSeconds, forKey: .overlayFadeSeconds)
        try container.encode(closeButtonDelaySeconds, forKey: .closeButtonDelaySeconds)
        try container.encode(warmTheme, forKey: .warmTheme)
        try container.encode(appAppearance, forKey: .appAppearance)
        try container.encode(appLanguage, forKey: .appLanguage)
        try container.encode(soundEnabled, forKey: .soundEnabled)
        try container.encode(pauseEyeReminderWhenIdle, forKey: .pauseEyeReminderWhenIdle)
        try container.encodeIfPresent(overlayImagePath, forKey: .overlayImagePath)
    }
}

extension EyeCareSettings {
    var preferredColorScheme: ColorScheme? {
        switch appAppearance {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }
}

struct PersistedState: Codable {
    var tasks: [TaskItem]
    var focusLogs: [FocusLog]
    var settings: EyeCareSettings
    var filter: TaskFilter
}

struct DailySummary: Identifiable, Equatable {
    let date: Date
    let focusMinutes: Int
    let sessionCount: Int
    let completedTaskCount: Int

    var id: Date { date }
}

enum FocusPhase: String {
    case idle
    case focusing
    case resting

    var title: String {
        switch self {
        case .idle:
            return L10n.ready
        case .focusing:
            return L10n.focus
        case .resting:
            return L10n.rest
        }
    }
}

struct FocusAlertMessage: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let countdownSeconds: Int
    let closeButtonDelaySeconds: Int
    let distancePrompt: String
}
