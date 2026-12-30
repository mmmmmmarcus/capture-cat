import SwiftUI

struct ScreenshotSettingsView: View {
    @ObservedObject private var screenshot = AppCore.shared.screenshot
    @ObservedObject private var core = AppCore.shared

    var body: some View {
        Form {
            Section {
                Toggle("Show in Menu Bar", isOn: $core.showsMenuBarIcon)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                Toggle("Show in Dock", isOn: $core.showsDockIcon)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                Picker("Notifications", selection: $core.notificationStyle) {
                    ForEach(NotificationStyle.allCases) { Text($0.title).tag($0) }
                }
                LabeledContent("Onboarding") {
                    Button("Replay Onboarding") { core.onboarding.replay() }
                }
            } header: {
                Text("General")
            } footer: {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    if !core.showsMenuBarIcon && !core.showsDockIcon {
                        Text("With both off, open CaptureCat again from Launchpad or Spotlight to get back to Settings.")
                    }
                    if !core.showsMenuBarIcon && core.notificationStyle == .menuBar {
                        Text("Notifications appear as toasts while CaptureCat is hidden from the menu bar.")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Section("Shortcut") { ShortcutRecorder() }
            Section("Capture") {
                LabeledContent("Rounded Corners") {
                    Toggle("", isOn: $screenshot.roundedCorners)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                LabeledContent("Resolution") {
                    Picker("", selection: $screenshot.captureScale) {
                        ForEach(ScreenshotCaptureScale.allCases) { Text($0.title).tag($0) }
                    }
                    .labelsHidden()
                }
                LabeledContent("Hide CaptureCat While Capturing") {
                    Toggle("", isOn: $screenshot.hidesAppWindows)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                Toggle("Hide Desktop Icons in Captures", isOn: $screenshot.hidesDesktopIcons)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                Picker("OCR Language", selection: $screenshot.ocrLanguage) {
                    Text("Automatic").tag("auto")
                    ForEach(ScreenshotTextRecognizer.supportedLanguages, id: \.self) { code in
                        Text(Locale.current.localizedString(forIdentifier: code) ?? code).tag(code)
                    }
                }
                LabeledContent("Thumbnail Duration") {
                    HStack(spacing: Theme.Spacing.sm) {
                        TextField("", value: durationBinding, format: .number.precision(.fractionLength(0...1)))
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 56)
                        Text("sec")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Window Shadow") {
                    Toggle("", isOn: $screenshot.includesWindowShadow)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
            }

            Section("Saving") {
                LabeledContent("File Format") {
                    Picker("", selection: $screenshot.fileFormat) {
                        ForEach(ScreenshotFileFormat.allCases) { Text($0.title).tag($0) }
                    }
                    .labelsHidden()
                }
            }
        }.formStyle(.grouped)
    }

    /// Clamped on commit rather than rejected: a typed 0 or 900 becomes the nearest allowed value
    /// instead of leaving the field holding something the app will not honour.
    private var durationBinding: Binding<Double> {
        Binding(
            get: { screenshot.previewDuration },
            set: { screenshot.previewDuration = ScreenshotManager.clampPreviewDuration($0) })
    }
}
