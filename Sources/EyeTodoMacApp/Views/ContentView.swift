import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    private enum Screen: String, CaseIterable, Identifiable {
        case dashboard
        case history

        var id: String { rawValue }

        var title: String {
            switch self {
            case .dashboard:
                return L10n.dashboard
            case .history:
                return L10n.history
            }
        }
    }

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var focusController: FocusController
    @Environment(\.colorScheme) private var colorScheme

    @State private var draftTask = ""
    @State private var selectedTaskID: UUID?
    @State private var screen: Screen = .dashboard

    var body: some View {
        GeometryReader { proxy in
            let isCompact = proxy.size.width < 980

            ZStack {
                AppBackground(warmTheme: store.settings.warmTheme)

                ScrollView {
                    LazyVStack(spacing: 18) {
                        appToolbar

                        Picker("", selection: $screen) {
                            ForEach(Screen.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(maxWidth: 280)

                        if screen == .dashboard {
                            dashboardLayout(isCompact: isCompact)
                                .id(store.settings.appLanguage)
                        } else {
                            HistoryView()
                                .id(store.settings.appLanguage)
                        }
                    }
                    .id(store.settings.appLanguage)
                    .padding(20)
                    .frame(maxWidth: 1180)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(minWidth: 720, minHeight: 560)
        .preferredColorScheme(store.settings.preferredColorScheme)
    }

    @ViewBuilder
    private func dashboardLayout(isCompact: Bool) -> some View {
        if isCompact {
            VStack(alignment: .leading, spacing: 16) {
                tasksPanel
                    .frame(minHeight: 300)

                dashboardSideColumn
            }
        } else {
            HStack(alignment: .top, spacing: 20) {
                tasksPanel
                    .frame(width: 390)
                    .frame(minHeight: 620)

                dashboardSideColumn
            }
        }
    }

    private var tasksPanel: some View {
        TasksPanel(
            draftTask: $draftTask,
            selectedTaskID: $selectedTaskID,
            tasks: store.filteredTasks,
            filter: $store.filter,
            focusPhase: focusController.phase,
            warmTheme: store.settings.warmTheme,
            onAddTask: addTask,
            onToggleTask: store.toggleTask,
            onDeleteTask: store.deleteTask,
            onSelectTask: { selectedTaskID = $0 },
            onFocusTask: startFocus,
            onRenameTask: { taskID, title in
                store.updateTaskTitle(taskID: taskID, title: title)
            },
            onMoveTask: { taskID, targetID in
                withAnimation(.easeInOut(duration: 0.16)) {
                    store.moveTask(taskID, relativeTo: targetID)
                }
            }
        )
    }

    private var dashboardSideColumn: some View {
        VStack(spacing: 20) {
            focusPanel
            SettingsPanel()
        }
        .frame(maxWidth: .infinity)
    }

    private var focusPanel: some View {
        FocusPanel(
            phase: focusController.phase,
            phaseTitle: focusController.phaseTitle,
            countdown: focusController.countdown,
            selectedTaskID: $selectedTaskID,
            linkedTaskID: focusController.linkedTaskID,
            activeTasks: store.activeTasks,
            currentTaskTitle: store.title(
                for: focusController.phase == .idle ? selectedTaskID : focusController.linkedTaskID
            ),
            isPaused: focusController.isPaused,
            warmTheme: store.settings.warmTheme,
            focusMinutesToday: store.focusMinutesToday,
            focusSessionsToday: store.focusSessionsToday,
            completedTaskCount: store.completedTaskCount,
            totalTaskCount: store.tasks.count,
            onStart: startFocus,
            onPauseToggle: focusController.togglePause,
            onStop: stopFocus
        )
        .frame(maxWidth: .infinity)
    }

    private var appToolbar: some View {
        HStack(spacing: 10) {
            Image(nsImage: EyeTodoIconFactory.statusItemImage(for: focusController.phase))
                .resizable()
                .frame(width: 22, height: 22)

            Text("EyeTodoMac")
                .font(.system(size: 22, weight: .bold, design: .rounded))

            Spacer()

            Text(focusController.phaseTitle)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }

    private func addTask() {
        store.addTask(title: draftTask)
        draftTask = ""
    }

    private func startFocus(taskID: UUID?) {
        selectedTaskID = taskID
        focusController.startFocus(taskID: taskID)
    }

    private func stopFocus() {
        focusController.stop()
    }

}

private struct OverviewBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
        )
    }
}

private struct AppBackground: View {
    let warmTheme: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        LinearGradient(
            colors: EyeTodoTheme.backgroundColors(warmTheme: warmTheme, scheme: colorScheme),
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

private struct TasksPanel: View {
    @Binding var draftTask: String
    @Binding var selectedTaskID: UUID?

    let tasks: [TaskItem]
    @Binding var filter: TaskFilter
    let focusPhase: FocusPhase
    let warmTheme: Bool
    let onAddTask: () -> Void
    let onToggleTask: (TaskItem) -> Void
    let onDeleteTask: (TaskItem) -> Void
    let onSelectTask: (UUID?) -> Void
    let onFocusTask: (UUID?) -> Void
    let onRenameTask: (UUID, String) -> Void
    let onMoveTask: (UUID, UUID) -> Void

    @State private var draggedTaskID: UUID?
    @State private var dropTargetTaskID: UUID?

    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.tasks)
                    .font(.system(size: 26, weight: .bold, design: .rounded))

                HStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.secondary)
                        TextField(L10n.addTaskPlaceholder, text: $draftTask)
                            .textFieldStyle(.plain)
                            .onSubmit(onAddTask)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.primary.opacity(0.03))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    )

                    Button(action: onAddTask) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(
                                draftTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? Color.secondary.opacity(0.4)
                                    : EyeTodoTheme.primaryAccent(warmTheme: warmTheme)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(draftTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Picker("", selection: $filter) {
                    ForEach(TaskFilter.allCases) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(tasks) { task in
                            TaskRow(
                                task: task,
                                isSelected: selectedTaskID == task.id,
                                canStartFocus: !task.isDone && focusPhase == .idle,
                                canReorder: tasks.count > 1,
                                warmTheme: warmTheme,
                                onToggle: { onToggleTask(task) },
                                onSelect: { selectedTaskID = task.id },
                                onFocus: { onFocusTask(task.id) },
                                onBeginDrag: { draggedTaskID = task.id },
                                onRename: { newTitle in
                                    onRenameTask(task.id, newTitle)
                                },
                                onDelete: { onDeleteTask(task) }
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .overlay {
                                if dropTargetTaskID == task.id, draggedTaskID != task.id {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(
                                            EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.8),
                                            lineWidth: 2
                                        )
                                        .allowsHitTesting(false)
                                }
                            }
                            .onDrop(
                                of: [UTType.text],
                                delegate: TaskReorderDropDelegate(
                                    targetTaskID: task.id,
                                    draggedTaskID: $draggedTaskID,
                                    dropTargetTaskID: $dropTargetTaskID,
                                    onMove: onMoveTask
                                )
                            )
                        }
                    }
                    .padding(.vertical, 2)
                }
                .frame(minHeight: 220)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct TaskReorderDropDelegate: DropDelegate {
    let targetTaskID: UUID
    @Binding var draggedTaskID: UUID?
    @Binding var dropTargetTaskID: UUID?
    let onMove: (UUID, UUID) -> Void

    func validateDrop(info: DropInfo) -> Bool {
        guard let draggedTaskID, draggedTaskID != targetTaskID else { return false }
        return info.hasItemsConforming(to: [UTType.text])
    }

    func dropEntered(info: DropInfo) {
        guard let draggedTaskID, draggedTaskID != targetTaskID else { return }
        dropTargetTaskID = targetTaskID
        onMove(draggedTaskID, targetTaskID)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func dropExited(info: DropInfo) {
        if dropTargetTaskID == targetTaskID {
            dropTargetTaskID = nil
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        draggedTaskID = nil
        dropTargetTaskID = nil
        return true
    }
}

private struct FocusPanel: View {
    let phase: FocusPhase
    let phaseTitle: String
    let countdown: FocusCountdown
    @Binding var selectedTaskID: UUID?
    let linkedTaskID: UUID?
    let activeTasks: [TaskItem]
    let currentTaskTitle: String
    let isPaused: Bool
    let warmTheme: Bool
    let focusMinutesToday: Int
    let focusSessionsToday: Int
    let completedTaskCount: Int
    let totalTaskCount: Int
    let onStart: (UUID?) -> Void
    let onPauseToggle: () -> Void
    let onStop: () -> Void

    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.focusPanelTitle)
                            .font(.system(size: 26, weight: .bold, design: .rounded))

                        Text(currentTaskTitle)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text(phaseTitle)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            statusColor(warmTheme: warmTheme).opacity(0.12),
                            in: Capsule()
                        )
                        .foregroundStyle(statusColor(warmTheme: warmTheme))
                }

                taskPicker
                FocusTimerCircle(countdown: countdown, phase: phase, color: statusColor(warmTheme: warmTheme))
                controlsSection(warmTheme: warmTheme)

                Divider()
                    .opacity(0.3)
                    .padding(.top, 2)

                statsRow(warmTheme: warmTheme)
            }
        }
    }

    @ViewBuilder
    private var taskPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(L10n.linkedTask, selection: $selectedTaskID) {
                Text(L10n.quickFocus).tag(Optional<UUID>.none)
                ForEach(activeTasks) { task in
                    Text(task.title).tag(Optional(task.id))
                }
            }
            .disabled(phase != .idle)

            if activeTasks.isEmpty {
                Text(L10n.noTaskRequiredHint)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func controlsSection(warmTheme: Bool) -> some View {
        HStack(spacing: 14) {
            if phase == .idle {
                Button(action: {
                    onStart(selectedTaskID)
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                        Text(L10n.startSession)
                    }
                    .font(.system(size: 14, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        EyeTodoTheme.primaryAccent(warmTheme: warmTheme),
                                        EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.85)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .foregroundStyle(.white)
                    .shadow(
                        color: EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.24),
                        radius: 8,
                        x: 0,
                        y: 4
                    )
                }
                .buttonStyle(.plain)
            } else {
                Button(action: onPauseToggle) {
                    HStack(spacing: 8) {
                        Image(systemName: isPaused ? "play.fill" : "pause.fill")
                        Text(isPaused ? L10n.resume : L10n.pause)
                    }
                    .font(.system(size: 13, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        statusColor(warmTheme: warmTheme),
                                        statusColor(warmTheme: warmTheme).opacity(0.85)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)

                Button(action: onStop) {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                        Text(L10n.stop)
                    }
                    .font(.system(size: 13, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(
                                Color.secondary.opacity(0.4),
                                lineWidth: 1
                            )
                    )
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
            }
        }
    }

    private func statsRow(warmTheme: Bool) -> some View {
        HStack(spacing: 8) {
            FocusPanelStat(title: L10n.focusMinutes, value: "\(focusMinutesToday)\(L10n.minuteUnit)", iconName: "clock.fill", warmTheme: warmTheme)
            Divider().frame(height: 24).opacity(0.3)
            FocusPanelStat(title: L10n.sessions, value: "\(focusSessionsToday)", iconName: "flame.fill", warmTheme: warmTheme)
            Divider().frame(height: 24).opacity(0.3)
            FocusPanelStat(title: L10n.doneTasks, value: "\(completedTaskCount)/\(totalTaskCount)", iconName: "checkmark.circle.fill", warmTheme: warmTheme)
        }
        .padding(.vertical, 2)
        .padding(.horizontal, 4)
    }

    private func statusColor(warmTheme: Bool) -> Color {
        switch phase {
        case .idle:
            return EyeTodoTheme.primaryAccent(warmTheme: warmTheme)
        case .focusing:
            return EyeTodoTheme.focusAccent(warmTheme: warmTheme)
        case .resting:
            return EyeTodoTheme.restAccent(warmTheme: warmTheme)
        }
    }
}

private struct FocusTimerCircle: View {
    @ObservedObject var countdown: FocusCountdown
    let phase: FocusPhase
    let color: Color

    var body: some View {
        ZStack {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.08), lineWidth: 16)

                Circle()
                    .stroke(color.opacity(0.15), lineWidth: 1)
                    .padding(8)

                Circle()
                    .trim(from: 0, to: countdown.progress)
                    .stroke(
                        LinearGradient(
                            colors: [color, color.opacity(0.7)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 190, height: 190)

            // Center content
            VStack(spacing: 8) {
                // A breathing eye icon to represent eye-care
                Image(systemName: phase == .resting ? "eye.fill" : "eye.slash.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(color)
                    .opacity(phase == .resting ? 0.8 : 0.4)

                Text(countdown.formattedRemaining)
                    .font(.system(size: 38, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                HStack(spacing: 4) {
                    Image(systemName: "hourglass")
                        .font(.system(size: 10))
                    Text(countdown.nextEyeBreakText(for: phase))
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(Color.primary.opacity(0.03))
                )
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 190)
        .padding(.vertical, 2)
    }
}

private struct FocusPanelStat: View {
    let title: String
    let value: String
    let iconName: String
    let warmTheme: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: iconName)
                    .font(.system(size: 9))
                    .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: warmTheme))
                Text(title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct SettingsPanel: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Panel {
            VStack(alignment: .leading, spacing: 18) {
                Text(L10n.eyeCareSettings)
                    .font(.system(size: 24, weight: .bold, design: .rounded))

                Text(L10n.eyeCareStrategyHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                SettingStepper(
                    title: L10n.focusLength,
                    suffix: L10n.minuteUnit,
                    value: store.settings.focusMinutes,
                    range: 1...180,
                    step: 5,
                    onChange: { v in store.updateSettings { $0.focusMinutes = v } }
                )

                SettingStepper(
                    title: L10n.breakLength,
                    suffix: L10n.secondUnit,
                    value: store.settings.microBreakSeconds,
                    range: 5...300,
                    step: 5,
                    onChange: { v in store.updateSettings { $0.microBreakSeconds = v } }
                )

                Divider()

                SettingPicker(
                    title: L10n.appearanceMode,
                    selection: Binding(
                        get: { store.settings.appAppearance },
                        set: { v in store.updateSettings { $0.appAppearance = v } }
                    ),
                    options: AppAppearance.allCases
                ) { option in
                    option.title
                }

                SettingPicker(
                    title: L10n.displayLanguage,
                    selection: Binding(
                        get: { store.settings.appLanguage },
                        set: { v in store.updateSettings { $0.appLanguage = v } }
                    ),
                    options: AppLanguage.allCases
                ) { option in
                    option.title
                }

                Divider()

                HStack(spacing: 18) {
                    Toggle(L10n.warmTheme, isOn: Binding(
                        get: { store.settings.warmTheme },
                        set: { v in store.updateSettings { $0.warmTheme = v } }
                    ))

                    Toggle(L10n.notificationSounds, isOn: Binding(
                        get: { store.settings.soundEnabled },
                        set: { v in store.updateSettings { $0.soundEnabled = v } }
                    ))
                }

                Divider()

                OverlayImagePicker(
                    settings: store.settings,
                    imageURL: store.overlayImageURL,
                    onImageSelected: store.setOverlayImage,
                    onClear: store.clearOverlayImage
                )
            }
        }
    }
}

private struct OverlayImagePicker: View {
    let settings: EyeCareSettings
    let imageURL: URL?
    let onImageSelected: (URL) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.chooseOverlayImage)
                .font(.headline)

            Text(L10n.overlayImageHint)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button(L10n.chooseOverlayImage) {
                    pickImage()
                }
                .buttonStyle(.bordered)

                if settings.overlayImagePath != nil {
                    Text(L10n.overlayImageSelected)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button(L10n.clearOverlayImage, action: onClear)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.red)
                }
            }

            if let imageURL {
                OverlayImagePreview(url: imageURL)
                    .frame(height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }

    private func pickImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            onImageSelected(url)
        }
    }
}

private struct SettingPicker<Option: Hashable & Identifiable>: View {
    let title: String
    @Binding var selection: Option
    let options: [Option]
    let label: (Option) -> String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                settingTitle
                Picker(title, selection: $selection) {
                    ForEach(options) { option in
                        Text(label(option)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }

            VStack(alignment: .leading, spacing: 8) {
                settingTitle
                Picker(title, selection: $selection) {
                    ForEach(options) { option in
                        Text(label(option)).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var settingTitle: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

private struct TaskRow: View {
    @Environment(\.colorScheme) private var colorScheme
    let task: TaskItem
    let isSelected: Bool
    let canStartFocus: Bool
    let canReorder: Bool
    let warmTheme: Bool
    let onToggle: () -> Void
    let onSelect: () -> Void
    let onFocus: () -> Void
    let onBeginDrag: () -> Void
    let onRename: (String) -> Void
    let onDelete: () -> Void

    @State private var isHovered = false
    @State private var isEditing = false
    @State private var draftTitle: String

    init(
        task: TaskItem,
        isSelected: Bool,
        canStartFocus: Bool,
        canReorder: Bool,
        warmTheme: Bool,
        onToggle: @escaping () -> Void,
        onSelect: @escaping () -> Void,
        onFocus: @escaping () -> Void,
        onBeginDrag: @escaping () -> Void,
        onRename: @escaping (String) -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.task = task
        self.isSelected = isSelected
        self.canStartFocus = canStartFocus
        self.canReorder = canReorder
        self.warmTheme = warmTheme
        self.onToggle = onToggle
        self.onSelect = onSelect
        self.onFocus = onFocus
        self.onBeginDrag = onBeginDrag
        self.onRename = onRename
        self.onDelete = onDelete
        _draftTitle = State(initialValue: task.title)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            taskRow(axis: .horizontal)
            taskRow(axis: .vertical)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    isSelected
                        ? EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(colorScheme == .dark ? 0.15 : 0.08)
                        : EyeTodoTheme.panelFill(for: colorScheme)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    isSelected
                        ? EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.35)
                        : Color.white.opacity(colorScheme == .dark ? 0.05 : 0.20),
                    lineWidth: 1
                )
        )
        .onHover { hovering in
            isHovered = hovering
        }
    }

    @ViewBuilder
    private func taskRow(axis: Axis) -> some View {
        if axis == .horizontal {
            HStack(spacing: 12) {
                taskLeadingContent
                Spacer()
                taskActions
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                taskLeadingContent
                taskActions
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var taskLeadingContent: some View {
        HStack(spacing: 10) {
            if canReorder {
                dragHandle
            }

            Button(action: {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                    onToggle()
                }
            }) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(
                        task.isDone
                            ? EyeTodoTheme.restAccent(warmTheme: warmTheme)
                            : Color.secondary.opacity(0.8)
                    )
                    .scaleEffect(task.isDone ? 1.1 : 1.0)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                if isEditing {
                    TextField(L10n.taskTitlePlaceholder, text: $draftTitle)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .onSubmit(commitRename)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Color.primary.opacity(0.04))
                        )
                } else {
                    Text(task.title)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .strikethrough(task.isDone)
                        .foregroundStyle(task.isDone ? .secondary : .primary)
                }

                Text(task.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary.opacity(0.8))
            }
        }
    }

    private var dragHandle: some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color.secondary.opacity(isHovered ? 0.85 : 0.45))
            .frame(width: 16, height: 24)
            .contentShape(Rectangle())
            .onDrag {
                onBeginDrag()
                return NSItemProvider(object: task.id.uuidString as NSString)
            }
            .help(L10n.dragToReorder)
            .accessibilityLabel(Text(L10n.dragToReorder))
    }

    private var taskActions: some View {
        HStack(spacing: 10) {
            if isEditing {
                Button(action: commitRename) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .padding(6)
                        .background(
                            Circle().fill(EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.12))
                        )
                        .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: warmTheme))
                }
                .buttonStyle(.plain)
                .help(L10n.save)

                Button(action: cancelRename) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .padding(6)
                        .background(Circle().fill(Color.primary.opacity(0.05)))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.cancel)
            } else if isSelected {
                Text(L10n.selected)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        EyeTodoTheme.focusAccent(warmTheme: warmTheme).opacity(0.15),
                        in: Capsule()
                    )
                    .foregroundStyle(EyeTodoTheme.focusAccent(warmTheme: warmTheme))
            }

            if !isEditing && !task.isDone {
                Button(action: onSelect) {
                    Text(L10n.useTask)
                        .font(.system(size: 11, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .stroke(
                                    EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.4),
                                    lineWidth: 1
                                )
                        )
                        .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: warmTheme))
                }
                .buttonStyle(.plain)

                Button(action: onFocus) {
                    HStack(spacing: 4) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 8))
                        Text(L10n.focusTask)
                    }
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(
                                canStartFocus
                                    ? EyeTodoTheme.primaryAccent(warmTheme: warmTheme)
                                    : Color.secondary.opacity(0.2)
                            )
                    )
                    .foregroundStyle(canStartFocus ? Color.white : Color.secondary)
                }
                .buttonStyle(.plain)
                .disabled(!canStartFocus)
            }

            if !isEditing {
                Button(action: beginRename) {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isHovered ? EyeTodoTheme.primaryAccent(warmTheme: warmTheme) : Color.secondary.opacity(0.65))
                        .padding(6)
                }
                .buttonStyle(.plain)
                .help(L10n.taskTitlePlaceholder)
            }

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 13))
                    .foregroundStyle(isHovered ? Color.red : Color.secondary.opacity(0.6))
                    .padding(6)
                    .background(
                        Circle()
                            .fill(isHovered ? Color.red.opacity(0.08) : Color.clear)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private func commitRename() {
        let trimmed = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        draftTitle = trimmed
        onRename(trimmed)
        isEditing = false
    }

    private func beginRename() {
        draftTitle = task.title
        isEditing = true
    }

    private func cancelRename() {
        draftTitle = task.title
        isEditing = false
    }
}

struct BreakOverlayView: View {
    let reminder: FocusAlertMessage

    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var focusController: FocusController
    @Environment(\.colorScheme) private var colorScheme
    @State private var draftTask = ""
    @State private var isClosing = false
    @State private var cachedOverlayImage: NSImage?

    init(reminder: FocusAlertMessage) {
        self.reminder = reminder
    }

    var body: some View {
        ZStack {
            GeometryReader { geometry in
                if let cachedOverlayImage {
                    Image(nsImage: cachedOverlayImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                        .overlay(Color.black.opacity(store.settings.warmTheme ? 0.46 : 0.52))
                } else {
                    EyeTodoTheme.overlayPlainBackground(
                        warmTheme: store.settings.warmTheme,
                        scheme: colorScheme
                    )
                }
            }
            .ignoresSafeArea()
            .task(id: store.overlayImageURL) {
                cachedOverlayImage = nil
                guard let url = store.overlayImageURL else { return }
                let image = await store.overlayBackground.load(url)
                guard !Task.isCancelled else { return }
                cachedOverlayImage = image
            }

            HStack(spacing: 40) {
                // Left main content: Zen guidance and timer
                VStack(alignment: .leading, spacing: 30) {
                    HStack(spacing: 16) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 32))
                            .foregroundStyle(statusColor(warmTheme: store.settings.warmTheme))

                        Text(reminder.title)
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(primaryTextColor)
                    }

                    Text(reminder.message)
                        .font(.system(size: 22, weight: .medium, design: .rounded))
                        .foregroundStyle(secondaryTextColor)
                        .lineLimit(2)

                    // Zen breathing guide circle with countdown inside
                    HStack {
                        Spacer()
                        ZStack {
                            // Pulsing halo
                            Circle()
                                .fill(statusColor(warmTheme: store.settings.warmTheme).opacity(0.10))

                            // Thin guide ring
                            Circle()
                                .stroke(
                                    statusColor(warmTheme: store.settings.warmTheme).opacity(0.20),
                                    lineWidth: 2
                                )

                            // Main circle
                            Circle()
                                .fill(statusColor(warmTheme: store.settings.warmTheme).opacity(0.10))
                                .frame(width: 200, height: 200)

                            VStack(spacing: 8) {
                                BreakCountdownLabel(
                                    countdown: focusController.countdown,
                                    color: primaryTextColor
                                )

                                Text(focusController.phase == .resting ? L10n.rest : L10n.ready)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(statusColor(warmTheme: store.settings.warmTheme))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule().fill(statusColor(warmTheme: store.settings.warmTheme).opacity(0.12))
                                    )
                            }
                        }
                        .frame(width: 280, height: 280)
                        Spacer()
                    }
                    .padding(.vertical, 10)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 8) {
                            Image(systemName: "info.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(statusColor(warmTheme: store.settings.warmTheme))
                            Text(L10n.eyeCareIndependent)
                        }
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.left.and.down.right.and.arrow.up.right.and.down.left")
                                .font(.system(size: 14))
                                .foregroundStyle(statusColor(warmTheme: store.settings.warmTheme))
                            Text(L10n.eyeDistanceInstruction(reminder.distancePrompt))
                        }
                    }
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundStyle(mutedTextColor)

                    Spacer()

                    // Action buttons
                    HStack(spacing: 16) {
                        BreakCloseControl(
                            countdown: focusController.countdown,
                            reminder: reminder,
                            accent: statusColor(warmTheme: store.settings.warmTheme),
                            mutedColor: mutedTextColor,
                            dismiss: dismissOverlay
                        )

                        if focusController.phase == .resting {
                            Button(action: {
                                focusController.extendCurrentBreak(by: 10)
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus")
                                    Text(L10n.addTenSeconds)
                                }
                                .font(.system(size: 14, weight: .medium))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(
                                    Capsule()
                                        .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                                )
                                .foregroundStyle(primaryTextColor)
                            }
                            .buttonStyle(.plain)

                            Button(action: {
                                focusController.skipCurrentBreak()
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "forward.fill")
                                    Text(L10n.resume)
                                }
                                .font(.system(size: 14, weight: .medium))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(
                                    Capsule()
                                        .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                                )
                                .foregroundStyle(primaryTextColor)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Button(action: {
                                dismissOverlay()
                                focusController.startFocus(taskID: nil)
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "play.fill")
                                    Text(L10n.startQuickFocus)
                                }
                                .font(.system(size: 14, weight: .medium))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .background(
                                    Capsule()
                                        .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                                )
                                .foregroundStyle(primaryTextColor)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(38)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(EyeTodoTheme.overlayPanelFill(for: hasCustomImage ? .dark : colorScheme))
                )

                // Right Sidebar: Glassmorphic Todo Drawer
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text(L10n.todoList)
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(primaryTextColor)

                        Spacer()

                        Text(L10n.itemCount(store.tasks.count))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(secondaryTextColor)
                    }

                    HStack(spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.secondary)
                            TextField(L10n.addTaskWhileResting, text: $draftTask)
                                .textFieldStyle(.plain)
                                .onSubmit(addTask)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.primary.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                        )

                        Button(action: addTask) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(
                                    draftTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                        ? Color.secondary.opacity(0.4)
                                        : statusColor(warmTheme: store.settings.warmTheme)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(draftTask.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    if store.tasks.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(L10n.noTasksYet)
                                .font(.headline)
                                .foregroundStyle(primaryTextColor)

                            Text(L10n.eyeCareStillWorksWithoutTasks)
                                .font(.system(size: 13))
                                .foregroundStyle(secondaryTextColor)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(EyeTodoTheme.overlayInsetFill(for: hasCustomImage ? .dark : colorScheme))
                        )
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 10) {
                                ForEach(store.tasks) { task in
                                    ReminderTaskRow(
                                        task: task,
                                        warmTheme: store.settings.warmTheme,
                                        onToggle: { store.toggleTask(task) },
                                        onDelete: { store.deleteTask(task) },
                                        onRename: { newTitle in
                                            store.updateTaskTitle(taskID: task.id, title: newTitle)
                                        }
                                    )
                                }
                            }
                        }
                    }
                }
                .frame(width: 420, alignment: .topLeading)
                .frame(maxHeight: .infinity, alignment: .topLeading)
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(EyeTodoTheme.overlaySidePanelFill(for: hasCustomImage ? .dark : colorScheme))
                )
            }
            .padding(30)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var hasCustomImage: Bool {
        cachedOverlayImage != nil
    }

    private var primaryTextColor: Color {
        hasCustomImage ? .white : EyeTodoTheme.overlayPrimaryText(for: colorScheme)
    }

    private var secondaryTextColor: Color {
        hasCustomImage ? Color.white.opacity(0.90) : EyeTodoTheme.overlaySecondaryText(for: colorScheme)
    }

    private var mutedTextColor: Color {
        hasCustomImage ? Color.white.opacity(0.70) : EyeTodoTheme.overlayMutedText(for: colorScheme)
    }

    private func statusColor(warmTheme: Bool) -> Color {
        switch focusController.phase {
        case .idle:
            return EyeTodoTheme.primaryAccent(warmTheme: warmTheme)
        case .focusing:
            return EyeTodoTheme.focusAccent(warmTheme: warmTheme)
        case .resting:
            return EyeTodoTheme.restAccent(warmTheme: warmTheme)
        }
    }

    private func addTask() {
        let trimmed = draftTask.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.addTask(title: trimmed)
        draftTask = ""
    }

    private func dismissOverlay() {
        guard !isClosing else { return }
        isClosing = true
        BreakOverlayManager.shared.fadeOut(seconds: store.settings.overlayFadeSeconds) { [focusController, id = reminder.id] in
            if focusController.activeAlert?.id == id {
                focusController.activeAlert = nil
            }
        }
    }
}

private struct BreakCountdownLabel: View {
    @ObservedObject var countdown: FocusCountdown
    let color: Color

    var body: some View {
        if countdown.secondsRemaining > 0 {
            Text(countdown.formattedRemaining)
                .font(.system(size: 46, weight: .light, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
        } else {
            Text(L10n.minimumBreakCompleted)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundStyle(color)
                .frame(maxWidth: 150)
        }
    }
}

private struct BreakCloseControl: View {
    @ObservedObject var countdown: FocusCountdown
    let reminder: FocusAlertMessage
    let accent: Color
    let mutedColor: Color
    let dismiss: () -> Void

    private var closeButtonDelayRemaining: Int {
        let elapsed = max(reminder.countdownSeconds - countdown.secondsRemaining, 0)
        return max(reminder.closeButtonDelaySeconds - elapsed, 0)
    }

    var body: some View {
        if closeButtonDelayRemaining == 0 {
            Button(action: dismiss) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark")
                    Text(L10n.closeBreakScreen)
                }
                .font(.system(size: 14, weight: .bold))
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(accent, in: Capsule())
                .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .transition(.opacity)
        } else {
            Text(L10n.closeAvailableIn(closeButtonDelayRemaining))
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Capsule().fill(Color.primary.opacity(0.05)))
                .foregroundStyle(mutedColor)
        }
    }
}

private struct ReminderTaskRow: View {
    @Environment(\.colorScheme) private var colorScheme
    let task: TaskItem
    let warmTheme: Bool
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onRename: (String) -> Void

    @State private var draftTitle: String
    @State private var isHovered = false

    init(
        task: TaskItem,
        warmTheme: Bool,
        onToggle: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onRename: @escaping (String) -> Void
    ) {
        self.task = task
        self.warmTheme = warmTheme
        self.onToggle = onToggle
        self.onDelete = onDelete
        self.onRename = onRename
        _draftTitle = State(initialValue: task.title)
    }

    var body: some View {
        HStack(spacing: 10) {
            Button(action: {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                    onToggle()
                }
            }) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(
                        task.isDone
                            ? EyeTodoTheme.restAccent(warmTheme: warmTheme)
                            : Color.secondary.opacity(0.8)
                    )
            }
            .buttonStyle(.plain)

            TextField("", text: $draftTitle)
                .textFieldStyle(.plain)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .strikethrough(task.isDone)
                .foregroundStyle(task.isDone ? .secondary : .primary)
                .onSubmit(commitRename)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.primary.opacity(0.03))
                )

            Button(action: commitRename) {
                Text(L10n.save)
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .stroke(
                                EyeTodoTheme.primaryAccent(warmTheme: warmTheme).opacity(0.4),
                                lineWidth: 1
                            )
                    )
                    .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: warmTheme))
            }
            .buttonStyle(.plain)

            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.system(size: 12))
                    .foregroundStyle(isHovered ? Color.red : Color.secondary.opacity(0.6))
                    .padding(6)
                    .background(
                        Circle()
                            .fill(isHovered ? Color.red.opacity(0.08) : Color.clear)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(colorScheme == .dark ? 0.04 : 0.15), lineWidth: 1)
        )
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private func commitRename() {
        let trimmed = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        draftTitle = trimmed
        onRename(trimmed)
    }
}

// StatTile was removed as its visual representation is now directly drawn inline within StatsPanel.

private struct SettingStepper: View {
    let title: String
    let suffix: String
    let value: Int
    let range: ClosedRange<Int>
    let step: Int
    let onChange: (Int) -> Void
    @State private var draftValue = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                Text(title)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 88, alignment: .leading)

                Spacer()

                stepperControls
                    .frame(width: 156, alignment: .trailing)
            }
            .frame(minHeight: 34)

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .foregroundStyle(.secondary)

                stepperControls
                    .frame(width: 156, alignment: .leading)
            }
        }
        .onAppear {
            draftValue = "\(value)"
        }
        .onChange(of: value) { newValue in
            if !isFocused { draftValue = "\(newValue)" }
        }
    }

    private var stepperControls: some View {
        HStack(spacing: 10) {
            TextField("", text: $draftValue)
                .textFieldStyle(.roundedBorder)
                .frame(width: 72)
                .multilineTextAlignment(.trailing)
                .focused($isFocused)
                .onSubmit(commitDraftValue)
                .onChange(of: isFocused) { focused in
                    if !focused { commitDraftValue() }
                }
                .onChange(of: draftValue) { newValue in
                    let filtered = newValue.filter(\.isNumber)
                    if filtered != newValue {
                        draftValue = filtered
                    }
                }

            Text(suffix)
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)

            Stepper(
                "",
                value: Binding(
                    get: { value },
                    set: {
                        draftValue = "\($0)"
                        onChange($0)
                    }
                ),
                in: range,
                step: step
            )
            .labelsHidden()
        }
    }

    private func commitDraftValue() {
        let trimmed = draftValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let parsed = Int(trimmed) else {
            draftValue = "\(value)"
            return
        }
        let clamped = min(max(parsed, range.lowerBound), range.upperBound)
        draftValue = "\(clamped)"
        onChange(clamped)
    }
}

private struct Panel<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0.20 : 0.06), radius: 14, y: 6)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(colorScheme == .dark ? 0.12 : 0.45),
                                Color.white.opacity(colorScheme == .dark ? 0.04 : 0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
            )
    }
}

enum EyeTodoTheme {
    static func backgroundColors(warmTheme: Bool, scheme: ColorScheme) -> [Color] {
        switch (scheme, warmTheme) {
        case (.light, true):
            // Soothing Warm Amber & Cream Comfort
            return [Color(red: 0.99, green: 0.97, blue: 0.94), Color(red: 0.96, green: 0.91, blue: 0.85)]
        case (.light, false):
            // Fresh Mint & Ice Sage Breeze
            return [Color(red: 0.94, green: 0.97, blue: 0.95), Color(red: 0.86, green: 0.92, blue: 0.90)]
        case (.dark, true):
            // Dark Cocoa & Warm Obsidian
            return [Color(red: 0.11, green: 0.09, blue: 0.08), Color(red: 0.16, green: 0.13, blue: 0.11)]
        case (.dark, false):
            // Deep Pine Forest Slate
            return [Color(red: 0.07, green: 0.09, blue: 0.08), Color(red: 0.12, green: 0.16, blue: 0.14)]
        @unknown default:
            return [Color(red: 0.94, green: 0.97, blue: 0.95), Color(red: 0.86, green: 0.92, blue: 0.90)]
        }
    }

    static func focusAccent(warmTheme: Bool) -> Color {
        // Terracotta / Peach-Amber focus accent
        warmTheme ? Color(red: 0.85, green: 0.44, blue: 0.32) : Color(red: 0.82, green: 0.48, blue: 0.35)
    }

    static func restAccent(warmTheme: Bool) -> Color {
        // Soothing Sage / Healing Mint green
        warmTheme ? Color(red: 0.28, green: 0.55, blue: 0.41) : Color(red: 0.22, green: 0.58, blue: 0.44)
    }

    static func primaryAccent(warmTheme: Bool) -> Color {
        // Brand main tint
        warmTheme ? Color(red: 0.74, green: 0.46, blue: 0.25) : Color(red: 0.24, green: 0.53, blue: 0.46)
    }

    static func panelFill(for scheme: ColorScheme) -> Color {
        // Sleek translucent light or dark backgrounds for glassmorphic effect
        scheme == .dark ? Color.white.opacity(0.05) : Color.white.opacity(0.55)
    }

    static func elevatedFill(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.72)
    }

    static func selectedFill(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.orange.opacity(0.16) : Color.orange.opacity(0.10)
    }

    static func panelStroke(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.28)
    }

    static func overlayBackgroundColors(warmTheme: Bool, scheme: ColorScheme) -> [Color] {
        switch (scheme, warmTheme) {
        case (.light, true):
            // Warm Parchment Tone - comfortable like paper
            return [Color(red: 0.96, green: 0.95, blue: 0.90), Color(red: 0.90, green: 0.88, blue: 0.82)]
        case (.light, false):
            // Peaceful Sage Green - scientific eye relaxation shade
            return [Color(red: 0.91, green: 0.95, blue: 0.92), Color(red: 0.84, green: 0.89, blue: 0.85)]
        case (.dark, true):
            // Warm Cocoa Olive - low contrast warm dark
            return [Color(red: 0.08, green: 0.08, blue: 0.07), Color(red: 0.12, green: 0.12, blue: 0.10)]
        case (.dark, false):
            // Deep Pine Forest - deep green reducing retina strain
            return [Color(red: 0.05, green: 0.07, blue: 0.06), Color(red: 0.09, green: 0.12, blue: 0.10)]
        @unknown default:
            return [Color(red: 0.91, green: 0.95, blue: 0.92), Color(red: 0.84, green: 0.89, blue: 0.85)]
        }
    }

    static func overlayPlainBackground(warmTheme: Bool, scheme: ColorScheme) -> Color {
        switch (scheme, warmTheme) {
        case (.light, true):
            return Color(red: 0.94, green: 0.92, blue: 0.86)
        case (.light, false):
            return Color(red: 0.88, green: 0.93, blue: 0.90)
        case (.dark, true):
            return Color(red: 0.10, green: 0.09, blue: 0.08)
        case (.dark, false):
            return Color(red: 0.06, green: 0.09, blue: 0.08)
        @unknown default:
            return Color(red: 0.88, green: 0.93, blue: 0.90)
        }
    }

    static func overlayPanelFill(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.20) : Color.white.opacity(0.42)
    }

    static func overlaySidePanelFill(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.50)
    }

    static func overlayInsetFill(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.12) : Color.black.opacity(0.03)
    }

    static func overlayPrimaryText(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.98, green: 0.94, blue: 0.86) : Color(red: 0.22, green: 0.18, blue: 0.14)
    }

    static func overlaySecondaryText(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.88) : Color(red: 0.28, green: 0.24, blue: 0.19)
    }

    static func overlayMutedText(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.68) : Color(red: 0.34, green: 0.30, blue: 0.25).opacity(0.80)
    }
}
