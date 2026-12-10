import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case systemDefault
    case chinese
    case english

    var id: String { rawValue }

    static var current: AppLanguage {
        systemLanguage
    }

    static var systemLanguage: AppLanguage {
        let identifier = Locale.preferredLanguages.first?.lowercased() ?? "en"
        return identifier.hasPrefix("zh") ? .chinese : .english
    }

    var resolved: AppLanguage {
        self == .systemDefault ? Self.systemLanguage : self
    }

    var title: String {
        switch self {
        case .systemDefault:
            return L10n.followSystem
        case .chinese:
            return "中文"
        case .english:
            return "English"
        }
    }
}

enum L10n {
    nonisolated(unsafe) private static var overrideLanguage: AppLanguage?

    static var language: AppLanguage {
        (overrideLanguage ?? .systemDefault).resolved
    }

    static func use(_ language: AppLanguage) {
        overrideLanguage = language
    }

    static var all: String { text(zh: "全部", en: "All") }
    static var active: String { text(zh: "进行中", en: "Active") }
    static var done: String { text(zh: "已完成", en: "Done") }

    static var ready: String { text(zh: "待开始", en: "Ready") }
    static var focus: String { text(zh: "专注中", en: "Focus") }
    static var rest: String { text(zh: "休息中", en: "Break") }

    static var reviewTodayPriorities: String { text(zh: "看看今天最重要的事", en: "Review today priorities") }
    static var eyeBreakSeedTask: String { text(zh: "做一次 20 秒远眺休息", en: "Take a 20 second eye break") }
    static var quickFocus: String { text(zh: "快速专注", en: "Quick focus") }

    static var tasks: String { text(zh: "任务", en: "Tasks") }
    static var addTaskPlaceholder: String { text(zh: "添加一个任务", en: "Add a task") }
    static var add: String { text(zh: "添加", en: "Add") }
    static var filter: String { text(zh: "筛选", en: "Filter") }
    static var selected: String { text(zh: "已选中", en: "Selected") }
    static var useTask: String { text(zh: "选用", en: "Use") }
    static var focusTask: String { text(zh: "专注", en: "Focus") }
    static var dragToReorder: String { text(zh: "拖动排序", en: "Drag to reorder") }

    static var focusPanelTitle: String { text(zh: "护眼专注", en: "Focus") }
    static var linkedTask: String { text(zh: "关联任务", en: "Linked task") }
    static var noReminderScheduled: String { text(zh: "暂无提醒", en: "No reminder scheduled") }
    static var microBreakDueNow: String { text(zh: "现在该休息一下了", en: "Micro-break due now") }
    static var startSession: String { text(zh: "开始专注", en: "Start Session") }
    static var pause: String { text(zh: "暂停", en: "Pause") }
    static var resume: String { text(zh: "继续", en: "Resume") }
    static var stop: String { text(zh: "结束", en: "Stop") }
    static var noTaskRequiredHint: String { text(zh: "没有任务也可以直接开启护眼专注，默认就是快速专注模式。", en: "No active task is required. Eye-care sessions work in Quick focus mode.") }

    static var today: String { text(zh: "今天", en: "Today") }
    static var focusMinutes: String { text(zh: "专注分钟", en: "Focus mins") }
    static var sessions: String { text(zh: "次数", en: "Sessions") }
    static var doneTasks: String { text(zh: "完成任务", en: "Done tasks") }

    static var eyeCareSettings: String { text(zh: "护眼设置", en: "Eye Care Settings") }
    static var eyeCareStrategyHint: String { text(zh: "默认采用 20-20-20 法则：每 20 分钟，看向约 20 英尺外至少 20 秒。长休息时长可单独配置。", en: "Default strategy: 20-20-20. Every 20 minutes, look 20 feet away for 20 seconds. Long breaks stay separate and configurable.") }
    static var focusLength: String { text(zh: "专注时长", en: "Focus length") }
    static var longBreakLength: String { text(zh: "长休息时长", en: "Long break length") }
    static var eyeBreakInterval: String { text(zh: "护眼提醒间隔", en: "Eye break interval") }
    static var microBreakLength: String { text(zh: "微休息时长", en: "Micro-break length") }
    static var closeButtonDelay: String { text(zh: "关闭按钮延迟", en: "Close button delay") }
    static var fadeDuration: String { text(zh: "淡入淡出时长", en: "Fade duration") }
    static var warmTheme: String { text(zh: "暖色护眼主题", en: "Warm theme") }
    static var notificationSounds: String { text(zh: "提醒音效", en: "Notification sounds") }
    static var displayLanguage: String { text(zh: "显示语言", en: "Display Language") }
    static var appearanceMode: String { text(zh: "外观模式", en: "Appearance Mode") }
    static var followSystem: String { text(zh: "跟随系统", en: "System") }
    static var lightMode: String { text(zh: "白天模式", en: "Light") }
    static var darkMode: String { text(zh: "黑夜模式", en: "Dark") }
    static var minuteUnit: String { text(zh: "分钟", en: "min") }
    static var secondUnit: String { text(zh: "秒", en: "sec") }

    static var eyeBreakTitle: String { text(zh: "20-20-20 护眼提醒", en: "20-20-20 Eye Break") }
    static var eyeBreakMessage: String { text(zh: "请看向大约 20 英尺外的地方，慢慢眨眼，让眼睛放松一下。", en: "Look at something about 20 feet away, blink slowly, and let your eyes reset.") }
    static var eyeBreakDistancePrompt: String { text(zh: "20 英尺外", en: "20 feet away") }
    static var sessionDoneTitle: String { text(zh: "本轮专注结束", en: "Session done") }
    static var breakCompleteTitle: String { text(zh: "休息结束", en: "Break complete") }
    static var breakCompleteMessage: String { text(zh: "可以回到工作状态了。", en: "Break complete. You can get back to work.") }
    static var breakCompletePrompt: String { text(zh: "准备好了就继续", en: "Ready when you are") }
    static var longBreakPrompt: String { text(zh: "站起来活动一下，顺便让眼睛休息", en: "Stand up and relax your eyes") }

    static var eyeCareIndependent: String { text(zh: "护眼模式和任务是独立的。", en: "Eye-care mode is independent from tasks.") }
    static var closeBreakScreen: String { text(zh: "关闭护眼全屏", en: "Close Break Screen") }
    static var addTenSeconds: String { text(zh: "+10 秒", en: "+10s") }
    static var startQuickFocus: String { text(zh: "开始快速专注", en: "Start Quick Focus") }
    static var todoList: String { text(zh: "待办列表", en: "Todo List") }
    static var addTaskWhileResting: String { text(zh: "休息时顺手记一条任务", en: "Add a task while resting") }
    static var noTasksYet: String { text(zh: "还没有任务。", en: "No tasks yet.") }
    static var eyeCareStillWorksWithoutTasks: String { text(zh: "即使没有任务，护眼提醒也会正常工作。想加任务的话，直接在这里加就行。", en: "Eye-care can run by itself. Add tasks here only if you want to.") }
    static var taskTitlePlaceholder: String { text(zh: "任务标题", en: "Task title") }
    static var save: String { text(zh: "保存", en: "Save") }
    static var cancel: String { text(zh: "取消", en: "Cancel") }
    static var minimumBreakCompleted: String { text(zh: "最短休息时间已完成", en: "Minimum break completed") }
    static var quickActions: String { text(zh: "快捷操作", en: "Quick Actions") }
    static var openDashboard: String { text(zh: "打开主面板", en: "Open Dashboard") }
    static var settings: String { text(zh: "设置", en: "Settings") }
    static var quit: String { text(zh: "退出", en: "Quit") }
    static var menuReadySubtitle: String { text(zh: "已准备好开始护眼和任务流", en: "Ready for eye care and task flow") }
    static var menuFocusingSubtitle: String { text(zh: "专注计时正在进行", en: "Focus session is running") }
    static var menuRestingSubtitle: String { text(zh: "当前处于休息模式", en: "Break mode is active") }
    static var settingsWindowTitle: String { text(zh: "应用设置", en: "App Settings") }
    static var settingsWindowHint: String { text(zh: "这里适合做全局偏好设置；菜单栏适合做快速控制。", en: "Use this window for global preferences; use the menu bar for quick control.") }
    static var appAppearance: String { text(zh: "界面与提醒", en: "Appearance & Alerts") }
    static var currentStatus: String { text(zh: "当前状态", en: "Current Status") }
    static var activeWindowMode: String { text(zh: "菜单栏常驻，主窗口按需打开", en: "Menu bar always available") }
    static var menuBarMode: String { text(zh: "菜单栏模式", en: "Menu bar mode") }
    static var currentTimer: String { text(zh: "当前计时", en: "Current timer") }
    static var history: String { text(zh: "历史统计", en: "History") }
    static var dashboard: String { text(zh: "主面板", en: "Dashboard") }
    static var dailySummaries: String { text(zh: "每日汇总", en: "Daily Summaries") }
    static var recentSessions: String { text(zh: "最近专注记录", en: "Recent Sessions") }
    static var totalFocusTime: String { text(zh: "累计专注", en: "Total focus time") }
    static var totalSessions: String { text(zh: "累计次数", en: "Total sessions") }
    static var noHistoryYet: String { text(zh: "还没有历史记录。先开始一次专注吧。", en: "No history yet. Start a session first.") }
    static var completedTasksLabel: String { text(zh: "完成任务", en: "Completed tasks") }
    static var launchAtLogin: String { text(zh: "开机自动启动", en: "Launch at login") }
    static var launchAtLoginHint: String { text(zh: "只有打包成正式 `.app` 后，这个开关才会真正生效。", en: "This switch only takes effect once the app is running as a bundled .app.") }
    static var launchAtLoginUnavailable: String { text(zh: "当前运行方式不支持开机自启", en: "Launch at login is unavailable in the current runtime.") }
    static var lastUpdatedToday: String { text(zh: "今天更新", en: "Updated today") }
    static var breakLength: String { text(zh: "休息时长", en: "Break length") }
    static var pauseEyeReminderWhenIdle: String { text(zh: "仅专注时计时护眼间隔", en: "Only count eye break interval during focus") }
    static var pauseEyeReminderWhenIdleHint: String { text(zh: "开启后，空闲状态下护眼倒计时暂停，只在专注时累计。", en: "When enabled, the eye break countdown pauses while idle and only runs during focus sessions.") }
    static var chooseOverlayImage: String { text(zh: "选择护眼背景图片", en: "Choose Break Background Image") }
    static var clearOverlayImage: String { text(zh: "清除图片", en: "Clear Image") }
    static var overlayImageHint: String { text(zh: "选择一张图片作为护眼全屏背景，会自动加模糊和遮罩保证文字可读。", en: "Choose an image for the break overlay background. A blur and overlay will be applied for readability.") }
    static var overlayImageSelected: String { text(zh: "已选择图片", en: "Image selected") }
    static var eyeBreakWarning: String { text(zh: "护眼提醒即将触发", en: "Eye break coming soon") }

    static func closeAvailableIn(_ seconds: Int) -> String {
        language == .chinese ? "\(seconds) 秒后可关闭" : "Close available in \(seconds)s"
    }

    static func itemCount(_ count: Int) -> String {
        language == .chinese ? "\(count) 项" : "\(count) items"
    }

    static func focusCompleteRestMessage(display: String) -> String {
        language == .chinese ? "本轮专注完成，休息 \(display)。" : "Focus complete. Rest for \(display)."
    }

    static func focusLogLabel(minutes: Int, task: String?) -> String {
        if language == .chinese {
            if let task, !task.isEmpty {
                return "\(minutes) 分钟 · \(task)"
            }
            return "\(minutes) 分钟 · 快速专注"
        }
        if let task, !task.isEmpty {
            return "\(minutes) min · \(task)"
        }
        return "\(minutes) min · Quick focus"
    }

    static func nextEyeBreak(minutes: Int, seconds: Int) -> String {
        if language == .chinese {
            if minutes > 0 {
                return "\(minutes) 分 \(seconds) 秒后护眼提醒"
            }
            return "\(seconds) 秒后护眼提醒"
        }
        if minutes > 0 {
            return "Next eye break in \(minutes)m \(seconds)s"
        }
        return "Next eye break in \(seconds)s"
    }

    static func eyeDistanceInstruction(_ prompt: String) -> String {
        language == .chinese
            ? "请看向\(prompt)，慢慢眨眼；如果你愿意，也可以顺手整理待办。"
            : "Focus on something \(prompt), blink slowly, and manage your todo list if you want."
    }

    private static func text(zh: String, en: String) -> String {
        language == .chinese ? zh : en
    }
}
