import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let summaries = store.dailySummaries

        Group {
            HStack(spacing: 16) {
                HistoryMetricCard(title: L10n.totalFocusTime, value: "\(store.totalFocusMinutes)")
                HistoryMetricCard(title: L10n.totalSessions, value: "\(store.totalFocusSessions)")
                HistoryMetricCard(title: L10n.completedTasksLabel, value: "\(store.completedTaskCount)")
            }

            if summaries.isEmpty {
                emptyState
            } else {
                dailySummarySection(summaries)
                recentSessionsSection
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.noHistoryYet)
                .font(.system(size: 22, weight: .bold, design: .rounded))

            Text(L10n.lastUpdatedToday)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(EyeTodoTheme.panelFill(for: colorScheme))
        )
    }

    private func dailySummarySection(_ summaries: [DailySummary]) -> some View {
        Group {
            Text(L10n.dailySummaries)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .frame(maxWidth: .infinity, alignment: .leading)

            ForEach(summaries) { summary in
                VStack(alignment: .leading, spacing: 10) {
                    Text(summary.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.headline)

                    HStack(spacing: 14) {
                        SummaryTag(title: L10n.focusMinutes, value: "\(summary.focusMinutes)")
                        SummaryTag(title: L10n.sessions, value: "\(summary.sessionCount)")
                        SummaryTag(title: L10n.completedTasksLabel, value: "\(summary.completedTaskCount)")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(EyeTodoTheme.panelFill(for: colorScheme))
                )
            }
        }
    }

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.recentSessions)
                .font(.system(size: 24, weight: .bold, design: .rounded))

            ForEach(Array(store.recentFocusLogs.prefix(12))) { log in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.focusLogLabel(minutes: log.minutes, task: log.taskTitleSnapshot))
                            .font(.headline)

                        Text(log.date.formatted(date: .abbreviated, time: .shortened))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text("\(log.minutes) \(L10n.minuteUnit)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(EyeTodoTheme.panelFill(for: colorScheme))
                )
            }
        }
    }
}

private struct HistoryMetricCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(value)
                .font(.system(size: 30, weight: .bold, design: .rounded))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(EyeTodoTheme.panelFill(for: colorScheme))
        )
    }
}

private struct SummaryTag: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
        )
    }
}
