import SwiftUI

#if !INTEGRATION_TEST
import Permiso
#endif

/// First-run setup: a welcome, the two permissions every capture needs, then one real screenshot.
/// The same window comes back at the permissions page whenever a capture finds one missing.
@MainActor
final class Onboarding: NSObject, ObservableObject, NSWindowDelegate {
    enum Step: Int, CaseIterable { case welcome, permissions, shortcut, practice }
    enum Permission { case screenRecording, accessibility }

    static let completedKey = "onboarding.completed"
    /// Set once the welcome page is left, so the relaunch macOS asks for after a Screen Recording
    /// grant resumes at the permissions page instead of greeting the user twice.
    static let startedKey = "onboarding.started"

    @Published private(set) var step = Step.welcome
    @Published private(set) var screenRecording = false
    @Published private(set) var accessibility = false
    @Published private(set) var captured = false
    @Published private(set) var completed: Bool
    /// A finished user walking through every page again from the Help menu.
    @Published private(set) var replaying = false

    private let defaults: UserDefaults
    private var window: NSWindow?
    private var timer: Timer?
    private var guiding: Permission?
    /// `CGPreflightScreenCaptureAccess()` stays `false` for the life of the process and the window
    /// probe needs another app's window on screen, so a grant seen once is remembered.
    private var sawScreenRecordingGrant = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        completed = defaults.bool(forKey: Self.completedKey)
        super.init()
    }

    var permissionsGranted: Bool { screenRecording && accessibility }

    /// Walking through the pages in order, as opposed to a single page reopened on its own.
    var guided: Bool { !completed || replaying }

    func replay() {
        replaying = true
        show(.welcome)
    }

    /// Where a launch lands: nowhere once setup is done, back where the user left off after a
    /// relaunch, and silently done for someone who granted both permissions to an earlier version.
    static func launchStep(completed: Bool, started: Bool, permissionsGranted: Bool) -> Step? {
        if completed { return nil }
        if started { return permissionsGranted ? .shortcut : .permissions }
        return permissionsGranted ? nil : .welcome
    }

    /// Returns whether the setup window opened.
    @discardableResult
    func launch() -> Bool {
        refresh()
        let step = Self.launchStep(
            completed: completed, started: defaults.bool(forKey: Self.startedKey),
            permissionsGranted: permissionsGranted)
        if let step {
            show(step)
        } else if !completed {
            markCompleted()
        }
        return step != nil
    }

    /// Refreshes the live permission state and reports whether a capture can go ahead.
    func readyToCapture() -> Bool {
        refresh()
        return permissionsGranted
    }

    /// A capture that was refused despite the remembered grant means the grant is gone.
    func screenRecordingWasRefused() {
        sawScreenRecordingGrant = false
        screenRecording = false
    }

    /// Opens the window at `requested`, or at the furthest page the permissions allow.
    func show(_ requested: Step? = nil) {
        refresh()
        var target = requested ?? .practice
        if target.rawValue > Step.permissions.rawValue, !permissionsGranted { target = .permissions }
        step = target
        captured = false
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: OnboardingView(model: self)))
            window.title = "Welcome to CaptureCat"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.tick() }
            }
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func advance() {
        switch step {
        case .welcome:
            defaults.set(true, forKey: Self.startedKey)
            step = .permissions
        case .permissions:
            // Reopened to repair a lost permission: there is nothing left to teach.
            if guided { step = .shortcut } else { window?.close() }
        case .shortcut:
            step = .practice
        case .practice:
            markCompleted()
            window?.close()
        }
    }

    func close() { window?.close() }

    /// Opens the matching System Settings pane with Permiso's drag helper beside it.
    func guide(_ permission: Permission) {
        guiding = permission
        #if !INTEGRATION_TEST
        let pointer = NSEvent.mouseLocation
        PermisoAssistant.shared.present(
            panel: permission == .screenRecording ? .screenRecording : .accessibility,
            sourceFrameInScreen: CGRect(x: pointer.x - 60, y: pointer.y - 16, width: 120, height: 32))
        #endif
    }

    func captureSucceeded() {
        if window?.isVisible == true, step == .practice { captured = true }
    }

    func windowWillClose(_ notification: Notification) {
        timer?.invalidate()
        timer = nil
        replaying = false
        stopGuiding()
    }

    private func markCompleted() {
        completed = true
        defaults.set(true, forKey: Self.completedKey)
    }

    private func stopGuiding() {
        guard guiding != nil else { return }
        guiding = nil
        #if !INTEGRATION_TEST
        PermisoAssistant.shared.dismiss()
        #endif
    }

    private func tick() {
        refresh()
        guard let guiding, guiding == .screenRecording ? screenRecording : accessibility else { return }
        stopGuiding()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    private func refresh() {
        if !sawScreenRecordingGrant {
            sawScreenRecordingGrant =
                Permissions.isScreenRecordingAllowed() || Permissions.screenRecordingWindowProbe()
        }
        let trusted = Permissions.isAccessibilityTrusted()
        // Assigned only on change: this runs every second and should not redraw an idle window.
        if screenRecording != sawScreenRecordingGrant { screenRecording = sawScreenRecordingGrant }
        if accessibility != trusted { accessibility = trusted }
    }
}

struct OnboardingView: View {
    @ObservedObject var model: Onboarding
    @ObservedObject private var core = AppCore.shared

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch model.step {
                case .welcome: welcome
                case .permissions: permissions
                case .shortcut: shortcut
                case .practice: practice
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            footer
        }
        .padding(.horizontal, 32)
        .padding(.top, 36)
        .padding(.bottom, 24)
        .frame(width: 460, height: 580)
    }

    private var welcome: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 128, height: 128)
            Text("Welcome to CaptureCat")
                .font(.largeTitle.weight(.semibold))
            Text("Screenshots, spacing measurements, text recognition, and color picking, one shortcut away.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            HStack(spacing: Theme.Spacing.md) {
                Image("MenuBarCat")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                Text("CaptureCat lives in the menu bar. Look for the cat.")
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            .padding(.bottom, 20)
        }
    }

    private var permissions: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(
                "Allow two permissions",
                "CaptureCat needs both to take a screenshot. Nothing it captures leaves your Mac.")
            PermissionRow(
                symbol: "rectangle.dashed.badge.record", title: "Screen Recording",
                detail: "Lets CaptureCat see the screen so it can capture it.",
                granted: model.screenRecording
            ) { model.guide(.screenRecording) }
            PermissionRow(
                symbol: "accessibility", title: "Accessibility",
                detail: "Finds the element under the pointer and keeps your clicks from reaching the app underneath while you select.",
                granted: model.accessibility
            ) { model.guide(.accessibility) }
            Text("Allow opens System Settings with a helper. Drag CaptureCat into the list. If macOS asks to quit and reopen, go ahead. Setup picks up here.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }

    private var shortcut: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(
                "Choose your shortcut",
                "Press it in any app to start a capture. You can change it later in Settings.")
            VStack(spacing: Theme.Spacing.xl) {
                HStack(spacing: Theme.Spacing.sm) {
                    ForEach(Array(core.shortcut.keycaps.enumerated()), id: \.offset) { KeyCap(text: $0.element, large: true) }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, Theme.Spacing.md)
                ShortcutRecorder(title: "Click to record a new one")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .card()
            if core.conflict {
                Label("Another app already uses this shortcut. Record a different one to continue.",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
    }

    private var practice: some View {
        VStack(alignment: .leading, spacing: 14) {
            header(
                model.captured ? "Nice shot" : "Take your first screenshot",
                model.captured
                    ? "The image is on the clipboard. Paste it with ⌘V, or click the thumbnail to edit."
                    : "Press the shortcut, then click a highlighted element or drag a region.")
            VStack(spacing: Theme.Spacing.lg) {
                HStack(spacing: Theme.Spacing.sm) {
                    if model.captured {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title)
                            .foregroundStyle(.green)
                    }
                    ForEach(Array(core.shortcut.keycaps.enumerated()), id: \.offset) { KeyCap(text: $0.element, large: true) }
                }
                .frame(maxWidth: .infinity)
            }
            .card()
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                Text("While selecting")
                    .font(.headline)
                ForEach(Self.gestures, id: \.0) { gesture in
                    HStack(spacing: Theme.Spacing.xl) {
                        KeyCap(text: gesture.0, large: false)
                            .frame(width: 92, alignment: .leading)
                        Text(gesture.1)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer()
        }
    }

    private static let gestures = [
        ("Scroll", "Grow or shrink the highlight"),
        ("Space", "Capture a whole window"),
        ("Tab", "Copy text from the screen"),
        ("Right-click", "Copy a color as hex"),
        ("Hold ⌥", "Measure spacing between elements"),
        ("Esc", "Cancel"),
    ]

    private var footer: some View {
        HStack {
            if model.step == .permissions {
                Button("Not Now") { model.close() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(primaryTitle) { model.advance() }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .disabled(
                    model.step == .permissions && !model.permissionsGranted
                        || model.step == .shortcut && core.conflict)
        }
        .frame(maxWidth: .infinity)
        .overlay {
            if model.guided {
                HStack(spacing: Theme.Spacing.sm) {
                    ForEach(Onboarding.Step.allCases, id: \.self) { step in
                        Circle()
                            .fill(step == model.step ? Color.primary : Theme.Colors.border)
                            .frame(width: 6, height: 6)
                    }
                }
                .accessibilityHidden(true)
            }
        }
    }

    private var primaryTitle: String {
        switch model.step {
        case .welcome: "Get Started"
        case .permissions: model.guided ? "Continue" : "Done"
        case .shortcut: "Continue"
        case .practice: "Done"
        }
    }

    private func header(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text(title)
                .font(.title.weight(.semibold))
            Text(subtitle)
                .font(.title3)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, Theme.Spacing.xs)
    }
}

private struct PermissionRow: View {
    let symbol: String
    let title: String
    let detail: String
    let granted: Bool
    let action: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.xl) {
            Image(systemName: symbol)
                .font(.title2)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Theme.Spacing.md)
            if granted {
                Label("Allowed", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Allow", action: action)
            }
        }
        .card()
    }
}

private struct KeyCap: View {
    let text: String
    let large: Bool

    var body: some View {
        Text(text)
            .font(large ? .title.weight(.medium) : .callout.weight(.medium))
            .padding(.horizontal, large ? 14 : Theme.Spacing.md)
            .padding(.vertical, large ? Theme.Spacing.md : Theme.Spacing.xxs)
            .background(Theme.Colors.selection, in: RoundedRectangle(cornerRadius: Theme.Radius.keyCap))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.keyCap).stroke(Theme.Colors.border))
    }
}

private extension View {
    func card() -> some View {
        padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.Colors.cardFill, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(Theme.Colors.cardStroke))
    }
}
