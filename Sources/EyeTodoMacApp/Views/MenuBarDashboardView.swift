import AppKit
import SwiftUI

@MainActor
final class MenuBarDraft: ObservableObject {
    @Published var quickTaskTitle = ""
    @Published var editingTaskID: UUID?
    @Published var draftTaskTitle = ""
}

struct MenuBarDashboardView: View {
    let onOpenDashboard: () -> Void
    let onOpenSettings: () -> Void
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var focusController: FocusController
    @EnvironmentObject private var launchAtLoginManager: LaunchAtLoginManager
    @Environment(\.colorScheme) private var colorScheme

    @ObservedObject var draft: MenuBarDraft

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            sessionStatusCard
            todaySummaryCard
            quickActions
            tasksSection
            launchAtLoginSection
            footerActions
        }
        .padding(18)
        .frame(width: 360)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(EyeTodoTheme.panelFill(for: colorScheme))
        )
        .preferredColorScheme(store.settings.preferredColorScheme)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("EyeTodoMac")
                .font(.system(size: 20, weight: .bold, design: .rounded))

            Text(statusSubtitle)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
    }

    private var sessionStatusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            MenuBarSessionTimer(
                countdown: focusController.countdown,
                phase: focusController.phase,
                color: statusColor
            )

            HStack(spacing: 8) {
                StatPill(title: L10n.focusMinutes, value: "\(store.focusMinutesToday)", warmTheme: store.settings.warmTheme)
                StatPill(title: L10n.sessions, value: "\(store.focusSessionsToday)", warmTheme: store.settings.warmTheme)
                StatPill(title: L10n.doneTasks, value: "\(store.completedTaskCount)", warmTheme: store.settings.warmTheme)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(colorScheme == .dark ? 0.04 : 0.15), lineWidth: 1)
        )
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.quickActions)
                .font(.system(size: 13, weight: .bold))

            HStack(spacing: 12) {
                if focusController.phase == .idle {
                    Button(action: {
                        focusController.startFocus(taskID: nil)
                    }) {
                        HStack {
                            Image(systemName: "play.fill")
                            Text(L10n.startQuickFocus)
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(statusColor)
                        )
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(action: {
                        focusController.togglePause()
                    }) {
                        HStack {
                            Image(systemName: focusController.isPaused ? "play.fill" : "pause.fill")
                            Text(focusController.isPaused ? L10n.resume : L10n.pause)
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(statusColor)
                        )
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        focusController.stop()
                    }) {
                        HStack {
                            Image(systemName: "stop.fill")
                            Text(L10n.stop)
                        }
                        .font(.system(size: 12, weight: .bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().stroke(Color.secondary.opacity(0.4), lineWidth: 1)
                        )
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var todaySummaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.dailySummaries)
                    .font(.system(size: 13, weight: .bold))

                Spacer()

                Text(L10n.today)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                StatPill(title: L10n.totalFocusTime, value: "\(store.focusMinutesToday)", warmTheme: store.settings.warmTheme)
                StatPill(title: L10n.totalSessions, value: "\(store.focusSessionsToday)", warmTheme: store.settings.warmTheme)
                StatPill(title: L10n.completedTasksLabel, value: "\(store.completedTaskCount)", warmTheme: store.settings.warmTheme)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(colorScheme == .dark ? 0.04 : 0.15), lineWidth: 1)
        )
    }

    private var tasksSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.todoList)
                    .font(.system(size: 13, weight: .bold))

                Spacer()

                Text(L10n.itemCount(store.tasks.count))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    TextField(L10n.addTaskPlaceholder, text: $draft.quickTaskTitle)
                        .textFieldStyle(.plain)
                        .onSubmit(addQuickTask)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.primary.opacity(0.03))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )

                Button(action: addQuickTask) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(
                            draft.quickTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                ? Color.secondary.opacity(0.4)
                                : EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme)
                        )
                }
                .buttonStyle(.plain)
                .disabled(draft.quickTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if store.tasks.isEmpty {
                Text(L10n.noTasksYet)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 6) {
                    ForEach(Array(store.tasks.prefix(4))) { task in
                        menuTaskRow(task)
                    }
                }
            }
        }
    }

    private var launchAtLoginSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(L10n.launchAtLogin, isOn: Binding(
                get: { launchAtLoginManager.isEnabled },
                set: { launchAtLoginManager.setEnabled($0) }
            ))
            .disabled(!launchAtLoginManager.isAvailable)
            .toggleStyle(.checkbox)

            Text(launchAtLoginManager.isAvailable ? L10n.launchAtLoginHint : L10n.launchAtLoginUnavailable)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.02))
        )
    }

    private var footerActions: some View {
        VStack(spacing: 8) {
            Button(action: onOpenDashboard) {
                HStack {
                    Image(systemName: "sidebar.left")
                    Text(L10n.openDashboard)
                }
                .font(.system(size: 13, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme))
                )
                .foregroundStyle(.white)
            }
            .buttonStyle(.plain)

            HStack {
                Button(action: onOpenSettings) {
                    HStack(spacing: 4) {
                        Image(systemName: "gearshape.fill")
                        Text(L10n.settings)
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: {
                    NSApp.terminate(nil)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "power")
                        Text(L10n.quit)
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.red.opacity(0.8))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
    }

    private var statusSubtitle: String {
        switch focusController.phase {
        case .idle:
            return L10n.menuReadySubtitle
        case .focusing:
            return L10n.menuFocusingSubtitle
        case .resting:
            return L10n.menuRestingSubtitle
        }
    }

    private var statusColor: Color {
        switch focusController.phase {
        case .idle:
            return EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme)
        case .focusing:
            return EyeTodoTheme.focusAccent(warmTheme: store.settings.warmTheme)
        case .resting:
            return EyeTodoTheme.restAccent(warmTheme: store.settings.warmTheme)
        }
    }

    private func addQuickTask() {
        let trimmed = draft.quickTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.addTask(title: trimmed)
        draft.quickTaskTitle = ""
    }

    private func menuTaskRow(_ task: TaskItem) -> some View {
        HStack(spacing: 8) {
            Button(action: {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                    store.toggleTask(task)
                }
            }) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(
                        task.isDone
                            ? EyeTodoTheme.restAccent(warmTheme: store.settings.warmTheme)
                            : Color.secondary.opacity(0.8)
                    )
            }
            .buttonStyle(.plain)

            if draft.editingTaskID == task.id {
                TextField(L10n.taskTitlePlaceholder, text: $draft.draftTaskTitle)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .onSubmit { commitTaskEdit(task) }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(0.04))
                    )

                Button(action: { commitTaskEdit(task) }) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme))
                }
                .buttonStyle(.plain)
                .help(L10n.save)

                Button(action: cancelTaskEdit) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.cancel)
            } else {
                Text(task.title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)

                Spacer()

                Button(action: { beginTaskEdit(task) }) {
                    Image(systemName: "pencil")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.taskTitlePlaceholder)

                if !task.isDone {
                    Button(action: {
                        focusController.startFocus(taskID: task.id)
                    }) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 8))
                            .padding(6)
                            .background(Circle().fill(EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme).opacity(0.12)))
                            .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme))
                    }
                    .buttonStyle(.plain)
                    .disabled(focusController.phase != .idle)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.white.opacity(colorScheme == .dark ? 0.04 : 0.15), lineWidth: 1)
        )
    }

    private func beginTaskEdit(_ task: TaskItem) {
        draft.editingTaskID = task.id
        draft.draftTaskTitle = task.title
    }

    private func commitTaskEdit(_ task: TaskItem) {
        let trimmed = draft.draftTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.updateTaskTitle(taskID: task.id, title: trimmed)
        draft.editingTaskID = nil
        draft.draftTaskTitle = ""
    }

    private func cancelTaskEdit() {
        draft.editingTaskID = nil
        draft.draftTaskTitle = ""
    }
}

private struct MenuBarSessionTimer: View {
    @ObservedObject var countdown: FocusCountdown
    let phase: FocusPhase
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(phase.title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(color.opacity(0.12), in: Capsule())
                    .foregroundStyle(color)

                Spacer()

                Text(countdown.formattedRemaining)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
            }

            Text(countdown.nextEyeBreakText(for: phase))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }
}

private struct StatPill: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String
    let warmTheme: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: warmTheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.02))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color.primary.opacity(0.04), lineWidth: 1)
        )
    }
}
