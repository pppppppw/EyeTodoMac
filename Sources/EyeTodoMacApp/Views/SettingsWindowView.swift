import SwiftUI
import AppKit

struct SettingsWindowView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var focusController: FocusController
    @EnvironmentObject private var launchAtLoginManager: LaunchAtLoginManager
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.settingsWindowTitle)
                        .font(.system(size: 26, weight: .bold, design: .rounded))

                    Text(L10n.settingsWindowHint)
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 4)

                SettingsGroup(title: L10n.eyeCareSettings) {
                    VStack(alignment: .leading, spacing: 14) {
                        SettingsStepperRow(
                            title: L10n.focusLength,
                            suffix: L10n.minuteUnit,
                            value: store.settings.focusMinutes,
                            range: 1...180,
                            step: 5,
                            warmTheme: store.settings.warmTheme
                        ) { newValue in
                            store.updateSettings { $0.focusMinutes = newValue }
                        }

                        SettingsStepperRow(
                            title: L10n.breakLength,
                            suffix: L10n.secondUnit,
                            value: store.settings.microBreakSeconds,
                            range: 5...300,
                            step: 5,
                            warmTheme: store.settings.warmTheme
                        ) { newValue in
                            store.updateSettings { $0.microBreakSeconds = newValue }
                        }
                    }
                }

                SettingsGroup(title: L10n.appAppearance) {
                    VStack(alignment: .leading, spacing: 14) {
                        SettingsPickerRow(
                            title: L10n.appearanceMode,
                            selection: Binding(
                                get: { store.settings.appAppearance },
                                set: { newValue in
                                    store.updateSettings { $0.appAppearance = newValue }
                                }
                            ),
                            options: AppAppearance.allCases
                        ) { option in
                            option.title
                        }

                        SettingsPickerRow(
                            title: L10n.displayLanguage,
                            selection: Binding(
                                get: { store.settings.appLanguage },
                                set: { newValue in
                                    store.updateSettings { $0.appLanguage = newValue }
                                }
                            ),
                            options: AppLanguage.allCases
                        ) { option in
                            option.title
                        }

                        Divider()
                            .opacity(0.4)

                        HStack(spacing: 18) {
                            Toggle(L10n.warmTheme, isOn: Binding(
                                get: { store.settings.warmTheme },
                                set: { newValue in
                                    store.updateSettings { $0.warmTheme = newValue }
                                }
                            ))
                            .toggleStyle(.checkbox)

                            Toggle(L10n.notificationSounds, isOn: Binding(
                                get: { store.settings.soundEnabled },
                                set: { newValue in
                                    store.updateSettings { $0.soundEnabled = newValue }
                                }
                            ))
                            .toggleStyle(.checkbox)
                        }

                        Divider()
                            .opacity(0.4)

                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.chooseOverlayImage)
                                .font(.system(size: 14, weight: .bold))

                            Text(L10n.overlayImageHint)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)

                            HStack(spacing: 12) {
                                Button(action: pickOverlayImage) {
                                    Text(L10n.chooseOverlayImage)
                                        .font(.system(size: 12, weight: .medium))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule()
                                                .stroke(EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme).opacity(0.4), lineWidth: 1)
                                        )
                                        .foregroundStyle(EyeTodoTheme.primaryAccent(warmTheme: store.settings.warmTheme))
                                }
                                .buttonStyle(.plain)

                                if store.settings.overlayImagePath != nil {
                                    Text(L10n.overlayImageSelected)
                                        .foregroundStyle(.secondary)
                                        .font(.system(size: 11))

                                    Button(action: store.clearOverlayImage) {
                                        Text(L10n.clearOverlayImage)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.top, 4)

                            if let url = store.overlayImageURL {
                                OverlayImagePreview(url: url)
                                    .frame(height: 80)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                                    )
                                    .padding(.top, 4)
                            }
                        }
                    }
                }

                SettingsGroup(title: L10n.launchAtLogin) {
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(L10n.launchAtLogin, isOn: Binding(
                            get: { launchAtLoginManager.isEnabled },
                            set: { newValue in
                                launchAtLoginManager.setEnabled(newValue)
                            }
                        ))
                        .disabled(!launchAtLoginManager.isAvailable)
                        .toggleStyle(.checkbox)

                        Text(launchAtLoginManager.isAvailable ? L10n.launchAtLoginHint : L10n.launchAtLoginUnavailable)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }

                SettingsGroup(title: L10n.currentStatus) {
                    VStack(alignment: .leading, spacing: 10) {
                        StatusRow(title: L10n.currentStatus, value: focusController.phaseTitle, color: statusColor)
                        CurrentTimerStatusRow(countdown: focusController.countdown)
                        StatusRow(title: L10n.menuBarMode, value: L10n.activeWindowMode, color: .secondary)
                    }
                }
            }
            .padding(24)
        }
        .background(
            LinearGradient(
                colors: EyeTodoTheme.backgroundColors(warmTheme: store.settings.warmTheme, scheme: colorScheme),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        )
        .frame(minWidth: 460, minHeight: 520)
        .preferredColorScheme(store.settings.preferredColorScheme)
    }

    private func pickOverlayImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = L10n.chooseOverlayImage
        if panel.runModal() == .OK, let url = panel.url {
            store.setOverlayImage(from: url)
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
}

private struct SettingsGroup<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .padding(.leading, 4)

            content
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(EyeTodoTheme.elevatedFill(for: colorScheme))
                        .shadow(color: .black.opacity(colorScheme == .dark ? 0.15 : 0.03), radius: 8, y: 4)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.08 : 0.35),
                                    Color.white.opacity(colorScheme == .dark ? 0.02 : 0.10)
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
}

private struct SettingsStepperRow: View {
    let title: String
    let suffix: String
    let value: Int
    let range: ClosedRange<Int>
    let step: Int
    let warmTheme: Bool
    let onChange: (Int) -> Void
    @State private var draftValue = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 88, alignment: .leading)

                Spacer()

                stepperControls
                    .frame(width: 148, alignment: .trailing)
            }
            .frame(minHeight: 34)

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)

                stepperControls
                    .frame(width: 148, alignment: .leading)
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
                .textFieldStyle(.plain)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
                .frame(width: 50)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.primary.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )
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
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: 34, alignment: .leading)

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

private struct SettingsPickerRow<Option: Hashable & Identifiable>: View {
    let title: String
    @Binding var selection: Option
    let options: [Option]
    let label: (Option) -> String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)

                Spacer()

                picker
                    .frame(width: 240)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)

                picker
            }
        }
    }

    private var picker: some View {
        Picker(title, selection: $selection) {
            ForEach(options) { option in
                Text(label(option)).tag(option)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }
}

private struct CurrentTimerStatusRow: View {
    @ObservedObject var countdown: FocusCountdown

    var body: some View {
        StatusRow(title: L10n.currentTimer, value: countdown.formattedRemaining, color: .primary)
    }
}

private struct StatusRow: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
        }
    }
}
