import Carbon.HIToolbox
import SwiftUI

#if !INTEGRATION_TEST
import Permiso
#endif

/// First-run setup as a short game: the story behind the cat, the two permissions, the shortcut,
/// then three levels played with the real capture overlay. A fullscreen curtain opens it, the rest
/// lives in one window, and a hint strip floats outside that window during the levels.
@MainActor
final class Onboarding: NSObject, ObservableObject, NSWindowDelegate {
    enum Step: Int, CaseIterable {
        case intro, permissions, shortcut, capture, inspect, color, finale

        /// The five things setup covers; Inspect and Color share the last one.
        var chapter: Int {
            switch self {
            case .intro: 0
            case .permissions: 1
            case .shortcut: 2
            case .capture: 3
            case .inspect, .color: 4
            case .finale: 5
            }
        }
        var isLevel: Bool { self == .capture || self == .inspect || self == .color }
    }
    enum Permission: CaseIterable { case screenRecording, accessibility }

    static let completedKey = "onboarding.completed"
    /// Set once the intro is left, so the relaunch macOS asks for after a Screen Recording grant
    /// resumes at the permissions page instead of telling the story twice.
    static let startedKey = "onboarding.started"
    static let windowSize = CGSize(width: 880, height: 600)
    static let storyBeats = 3

    @Published private(set) var step = Step.intro
    @Published private(set) var beat = 0
    @Published private(set) var screenRecording = false
    @Published private(set) var accessibility = false
    /// Permissions whose drag helper was opened in this run. A replay shows a card as allowed only
    /// after its helper was tried, so the whole flow can be walked with access already granted.
    @Published private(set) var visited: Set<Permission> = []
    @Published private(set) var guiding: Permission?
    @Published private(set) var recording = false
    @Published private(set) var summoned = false
    @Published private(set) var levelDone = false
    /// How many of the current level's hint steps are ticked.
    @Published private(set) var coachTick = 0
    @Published private(set) var stolenHex: String?
    @Published private(set) var completed: Bool
    /// A finished user walking through every page again.
    @Published private(set) var replaying = false

    /// Playground tiles in window coordinates, top-left origin, as SwiftUI reports them.
    var tiles: [String: CGRect] = [:]

    private let defaults: UserDefaults
    private var window: NSWindow?
    private var coach: NSPanel?
    private var curtain: NSWindow?
    private var timer: Timer?
    private var recorder: Any?
    private var guidingWasGranted = false
    private var guidingSince = Date.distantPast
    /// `CGPreflightScreenCaptureAccess()` stays `false` for the life of the process and the window
    /// probe needs another app's window on screen, so a grant seen once is remembered.
    private var sawScreenRecordingGrant = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        completed = defaults.bool(forKey: Self.completedKey)
        super.init()
    }

    var permissionsGranted: Bool { screenRecording && accessibility }

    /// Walking through the pages in order, as opposed to the permissions page reopened on its own.
    var guided: Bool { !completed || replaying }

    func granted(_ permission: Permission) -> Bool {
        permission == .screenRecording ? screenRecording : accessibility
    }

    /// What a permission card shows. See `visited`.
    func showsAllowed(_ permission: Permission) -> Bool {
        granted(permission) && (!replaying || visited.contains(permission))
    }

    // MARK: Entry points

    /// Where a launch lands: nowhere once setup is done, back where the user left off after a
    /// relaunch, and silently done for someone who granted both permissions to an earlier version.
    static func launchStep(completed: Bool, started: Bool, permissionsGranted: Bool) -> Step? {
        if completed { return nil }
        if started { return permissionsGranted ? .shortcut : .permissions }
        return permissionsGranted ? nil : .intro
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

    func replay() {
        replaying = true
        visited = []
        show(.intro)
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

    /// Opens the window at `requested`, or where an unfinished setup should resume.
    func show(_ requested: Step? = nil) {
        refresh()
        var target = requested ?? (permissionsGranted ? .shortcut : .permissions)
        if target.rawValue > Step.permissions.rawValue, !permissionsGranted { target = .permissions }
        if window == nil {
            let host = NSHostingController(rootView: OnboardingView(model: self))
            let window = NSWindow(contentViewController: host)
            window.title = "Welcome to CaptureCat"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.setContentSize(Self.windowSize)
            window.delegate = self
            window.center()
            self.window = window
        }
        if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.tick() }
            }
        }
        go(to: target)
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
        if target == .intro { raiseCurtain() }
    }

    func close() { window?.close() }

    // MARK: Moving through the pages

    func advance() {
        switch step {
        case .intro:
            if beat < Self.storyBeats - 1 {
                beat += 1
            } else {
                defaults.set(true, forKey: Self.startedKey)
                go(to: .permissions)
            }
        case .permissions:
            // Reopened to repair a lost permission: there is nothing left to teach.
            if guided { go(to: .shortcut) } else { close() }
        case .finale:
            markCompleted()
            close()
        default:
            go(to: Step(rawValue: step.rawValue + 1) ?? .finale)
        }
    }

    #if INTEGRATION_TEST
    /// Moves on regardless of what a page is waiting for, so tooling can render every page.
    func debugAdvance() {
        if step == .intro, beat < Self.storyBeats - 1 { beat += 1 } else { go(to: Step(rawValue: step.rawValue + 1) ?? .finale) }
    }
    #endif

    func back() {
        if step == .intro, beat > 0 { beat -= 1 }
    }

    private func go(to next: Step) {
        stopRecording()
        stopGuiding()
        step = next
        beat = 0
        summoned = false
        levelDone = false
        coachTick = 0
        stolenHex = nil
        updateCoach()
    }

    private func win(tick: Int) {
        coachTick = max(coachTick, tick)
        if !levelDone {
            levelDone = true
            NSSound(named: "Glass")?.play()
        }
    }

    // MARK: Permissions

    /// Opens the matching System Settings pane with Permiso's drag helper beside it. This runs even
    /// when access is already granted, so a replay can still show how the drag works.
    func guide(_ permission: Permission) {
        stopGuiding()
        guiding = permission
        guidingWasGranted = granted(permission)
        guidingSince = Date()
        visited.insert(permission)
        #if !INTEGRATION_TEST
        let pointer = NSEvent.mouseLocation
        PermisoAssistant.shared.present(
            panel: permission == .screenRecording ? .screenRecording : .accessibility,
            sourceFrameInScreen: CGRect(x: pointer.x - 60, y: pointer.y - 16, width: 120, height: 32))
        #endif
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
        guard let guiding, granted(guiding) else { return }
        if guidingWasGranted {
            // Nothing will change in System Settings, so coming back to this window ends the demo.
            if NSApp.isActive, Date().timeIntervalSince(guidingSince) > 1.5 { stopGuiding() }
        } else {
            stopGuiding()
            NSSound(named: "Glass")?.play()
            NSApp.activate()
            window?.makeKeyAndOrderFront(nil)
        }
    }

    private func refresh() {
        if !sawScreenRecordingGrant {
            sawScreenRecordingGrant =
                Permissions.isScreenRecordingAllowed() || Permissions.screenRecordingWindowProbe()
        }
        let trusted = Permissions.isAccessibilityTrusted()
        // Assigned only on change: this runs twice a second and should not redraw an idle window.
        if screenRecording != sawScreenRecordingGrant { screenRecording = sawScreenRecordingGrant }
        if accessibility != trusted { accessibility = trusted }
    }

    // MARK: Shortcut

    func toggleRecording() {
        if recording { return stopRecording() }
        recording = true
        summoned = false
        AppCore.shared.hotKeys.isPaused = true
        recorder = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == kVK_Escape {
                stopRecording()
                return nil
            }
            guard let shortcut = KeyShortcut(keyCode: Int(event.keyCode), modifierFlags: event.modifierFlags)
            else {
                NSSound.beep()
                return nil
            }
            stopRecording()
            AppCore.shared.bind(shortcut)
            return nil
        }
    }

    private func stopRecording() {
        guard recording else { return }
        recording = false
        if let recorder { NSEvent.removeMonitor(recorder) }
        recorder = nil
        AppCore.shared.hotKeys.isPaused = false
    }

    /// On the shortcut page a press is the lesson itself, not a request to capture.
    func interceptsShortcut() -> Bool {
        guard window?.isVisible == true, step == .shortcut else { return false }
        if !summoned {
            summoned = true
            NSSound(named: "Glass")?.play()
        }
        return true
    }

    // MARK: Levels

    func captureBegan() {
        if step.isLevel, window?.isVisible == true { coachTick = max(coachTick, 1) }
    }

    func captureSucceeded() {
        if step == .capture, window?.isVisible == true { win(tick: 3) }
    }

    func colorCopied(_ hex: String) {
        guard step == .color, window?.isVisible == true else { return }
        stolenHex = hex
        win(tick: 2)
    }

    func inspectMeasured() {
        if step == .inspect, window?.isVisible == true { win(tick: 3) }
    }

    func captureEnded() {
        if step == .inspect, levelDone { coachTick = 4 }
    }

    /// The playground's tiles under `point`, leaf first, for the capture overlay's hover picking.
    func elements(at point: CGPoint) -> [ScreenshotElementNode] {
        guard step.isLevel, let window, window.isVisible, let primary = NSScreen.screens.first else { return [] }
        let origin = CGPoint(x: window.frame.minX, y: primary.frame.maxY - window.frame.maxY)
        return tiles
            .map { $0.value.offsetBy(dx: origin.x, dy: origin.y) }
            .filter { $0.contains(point) }
            .sorted { $0.width * $0.height < $1.width * $1.height }
            .map { ScreenshotElementNode(frame: $0, role: nil) }
    }

    var chromeWindowIDs: Set<CGWindowID> {
        guard let coach, coach.isVisible else { return [] }
        return [CGWindowID(coach.windowNumber)]
    }

    // MARK: Windows around the main one

    /// The hint strip sits outside the window and above the capture overlay, so its steps can tick
    /// while the screen underneath is frozen.
    private func updateCoach() {
        guard step.isLevel, window != nil else {
            coach?.orderOut(nil)
            return
        }
        if coach == nil {
            let view = NSHostingView(rootView: OnboardingCoachView(model: self))
            let panel = NSPanel(
                contentRect: CGRect(origin: .zero, size: view.fittingSize),
                styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
            panel.ignoresMouseEvents = true
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            panel.contentView = view
            coach = panel
        }
        placeCoach()
        coach?.orderFrontRegardless()
        // The strip's width follows its steps, which SwiftUI lays out a turn later.
        DispatchQueue.main.async { [weak self] in self?.placeCoach() }
    }

    private func placeCoach() {
        guard let coach, let window, let view = coach.contentView else { return }
        let size = view.fittingSize
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame ?? window.frame
        var y = window.frame.minY - size.height - 6
        if y < visible.minY { y = window.frame.maxY + 6 }
        coach.setFrame(
            CGRect(x: (window.frame.midX - size.width / 2).rounded(), y: y.rounded(), width: size.width, height: size.height),
            display: true)
    }

    /// The fullscreen opening: one colour, the cat, the name. It lifts to reveal the window.
    private func raiseCurtain() {
        guard curtain == nil, let screen = window?.screen ?? NSScreen.main else { return }
        let panel = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.isOpaque = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: OnboardingCurtainView { [weak self] in self?.dropCurtain() })
        panel.setFrame(screen.frame, display: true)
        panel.orderFrontRegardless()
        curtain = panel
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { [weak self] in self?.dropCurtain() }
    }

    private func dropCurtain() {
        guard let panel = curtain else { return }
        curtain = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.6
            panel.animator().alphaValue = 0
        } completionHandler: {
            Task { @MainActor in panel.orderOut(nil) }
        }
    }

    func windowDidMove(_ notification: Notification) {
        if step.isLevel { placeCoach() }
    }

    func windowWillClose(_ notification: Notification) {
        timer?.invalidate()
        timer = nil
        replaying = false
        stopRecording()
        stopGuiding()
        coach?.orderOut(nil)
        dropCurtain()
    }

    private func markCompleted() {
        completed = true
        defaults.set(true, forKey: Self.completedKey)
    }
}
