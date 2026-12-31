import SwiftUI
import Carbon.HIToolbox

#if !INTEGRATION_TEST
import Sparkle
#endif

#if !INTEGRATION_TEST
@main
#endif
@MainActor
final class AppCore: NSObject, NSApplicationDelegate, NSMenuDelegate, ObservableObject {
    static let shared = AppCore()
    let hotKeys = HotKeyCenter()
    lazy var screenshot = ScreenshotManager(hotKeys: hotKeys)
    let hud = Feedback()
    let onboarding = Onboarding()
    var editor: NSWindow?
    var preferences: NSWindow?
    private var item: NSStatusItem?
    #if !INTEGRATION_TEST
    private lazy var updater = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    #endif
    @Published var shortcut = KeyShortcut(carbonKeyCode: kVK_ANSI_Z, carbonModifiers: optionKey)
    @Published var conflict = false
    /// Both may be off: opening CaptureCat again brings Settings back, so the app stays reachable.
    @Published var showsMenuBarIcon = true {
        didSet {
            UserDefaults.standard.set(showsMenuBarIcon, forKey: Self.menuBarKey)
            item?.isVisible = showsMenuBarIcon
            routeNotifications()
        }
    }
    @Published var notificationStyle = NotificationStyle.menuBar {
        didSet {
            routeNotifications()
            // Loading the default at launch must not record it as the user's choice.
            guard notificationStyle != oldValue else { return }
            UserDefaults.standard.set(notificationStyle.rawValue, forKey: Self.notificationStyleKey)
        }
    }
    @Published var showsDockIcon = false {
        didSet {
            UserDefaults.standard.set(showsDockIcon, forKey: Self.dockKey)
            guard showsDockIcon != oldValue else { return }
            let front = NSApp.windows.filter { $0.isVisible && $0.level == .normal }
            NSApp.setActivationPolicy(showsDockIcon ? .regular : .accessory)
            // Leaving the Dock hides the app's windows; put back the ones that were open.
            DispatchQueue.main.async {
                NSApp.activate()
                for window in front.reversed() { window.makeKeyAndOrderFront(nil) }
            }
        }
    }
    static let menuBarKey = "shows-menu-bar-icon"
    static let dockKey = "shows-dock-icon"
    /// 1.0.2 saved its toast default under "notification-style" on every launch, chosen or not, so
    /// that key cannot tell who picked it.
    static let notificationStyleKey = "feedback-style"

    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.setActivationPolicy(UserDefaults.standard.bool(forKey: dockKey) ? .regular : .accessory)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: "imported") {
            let old = defaults.persistentDomain(forName: "com.spotter.app1") ?? [:]
            for key in ["rounded-corners", "capture-scale", "file-format", "includes-window-shadow", "preview-duration", "hides-spotter-windows"] {
                if let value = old["screenshot." + key] {
                    defaults.set(value, forKey: "screenshot." + key.replacingOccurrences(of: "spotter", with: "app"))
                }
            }
            if let json = old["KeyboardShortcuts_plugin.screenshot.capture"] as? String {
                defaults.set(Data(json.utf8), forKey: "shortcut")
            }
            defaults.set(true, forKey: "imported")
        }
        if let data = defaults.data(forKey: "shortcut"),
           let value = try? JSONDecoder().decode(KeyShortcut.self, from: data),
           let valid = KeyShortcut(keyCode: value.carbonKeyCode, modifierFlags: value.modifierFlags) {
            shortcut = valid
        }
        showsDockIcon = defaults.bool(forKey: Self.dockKey)
        showsMenuBarIcon = defaults.object(forKey: Self.menuBarKey) as? Bool ?? true
        NSApp.mainMenu = Self.mainMenu(target: self)
        let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item = status
        status.button?.image = NSImage(named: "MenuBarCat")
        status.button?.setAccessibilityLabel("CaptureCat")
        let menu = NSMenu()
        menu.addItem(withTitle: "Capture Screenshot", action: #selector(capture), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Settings…", action: #selector(settings), keyEquivalent: ",").target = self
        #if !INTEGRATION_TEST
        menu.addItem(withTitle: "Check for Updates…",
                     action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: "").target = updater
        #endif
        menu.addItem(withTitle: "Help", action: nil, keyEquivalent: "").submenu = helpMenu()
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit CaptureCat", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        status.menu = menu
        status.isVisible = showsMenuBarIcon
        notificationStyle = defaults.string(forKey: Self.notificationStyleKey)
            .flatMap(NotificationStyle.init(rawValue:)) ?? .menuBar
        screenshot.ownElements = { [onboarding] in onboarding.elements(at: $0) }
        screenshot.extraChromeWindowIDs = { [onboarding] in onboarding.chromeWindowIDs }
        screenshot.onInspectMeasured = { [onboarding] in onboarding.inspectMeasured() }
        bind(shortcut)
        // Someone who opened the app themselves gets a window to prove it worked; a login launch stays quiet.
        let event = NSAppleEventManager.shared().currentAppleEvent
        let atLogin = event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
        if !onboarding.launch(), !atLogin { settings() }
    }

    /// Without the cat in the menu bar there is nowhere to put the words, so toasts take over.
    private func routeNotifications() {
        hud.statusItem = notificationStyle == .menuBar && showsMenuBarIcon ? item : nil
    }

    /// Opening CaptureCat while it runs, from Launchpad, Spotlight, Finder or the Dock.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if onboarding.completed { settings() } else { onboarding.show() }
        return false
    }

    /// Only on screen with the Dock icon, but its key equivalents work either way.
    private static func mainMenu(target: AppCore) -> NSMenu {
        let main = NSMenu()
        let app = NSMenu()
        app.addItem(withTitle: "Settings…", action: #selector(settings), keyEquivalent: ",").target = target
        app.addItem(.separator())
        app.addItem(withTitle: "Hide CaptureCat", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit CaptureCat", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        let window = NSMenu(title: "Window")
        window.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        window.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        let help = target.helpMenu()
        for menu in [app, edit, window, help] {
            main.addItem(withTitle: menu.title, action: nil, keyEquivalent: "").submenu = menu
        }
        NSApp.helpMenu = help
        return main
    }

    /// One for the menu bar's Help and one for the cat menu, which is the only place most people see it.
    private func helpMenu() -> NSMenu {
        let help = NSMenu(title: "Help")
        help.addItem(withTitle: "Replay Onboarding", action: #selector(guide), keyEquivalent: "").target = self
        help.delegate = self
        return help
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.items.first?.title = onboarding.completed ? "Replay Onboarding" : "Finish Setup…"
    }

    @objc private func guide() {
        if onboarding.completed { onboarding.replay() } else { onboarding.show() }
    }

    func bind(_ value: KeyShortcut) {
        hotKeys.register(id: "capture", shortcut: value) { [weak self] in self?.capture() }
        shortcut = value
        conflict = !hotKeys.claims(value)
        UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: "shortcut")
        item?.button?.toolTip = conflict ? "Shortcut unavailable — check Settings" : "CaptureCat " + value.keycaps.joined()
    }

    @objc private func capture() {
        DispatchQueue.main.async { self.captureScreenshot() }
    }

    @objc private func settings() {
        if preferences == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView:
                ScreenshotSettingsView().frame(width: 460, height: 640)))
            window.title = "CaptureCat"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            preferences = window
        }
        NSApp.activate()
        preferences?.makeKeyAndOrderFront(nil)
    }
}

struct ShortcutRecorder: View {
    @ObservedObject var core = AppCore.shared
    var title = "Capture Screenshot"
    @State private var monitor: Any?

    var body: some View {
        LabeledContent(core.conflict && title == "Capture Screenshot" ? "Shortcut unavailable" : title) {
            Button(monitor == nil ? core.shortcut.keycaps.joined() : "Press shortcut…") {
                guard monitor == nil else { stop(); return }
                core.hotKeys.isPaused = true
                monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                    if event.keyCode == kVK_Escape { stop(); return nil }
                    guard let shortcut = KeyShortcut(keyCode: Int(event.keyCode), modifierFlags: event.modifierFlags)
                    else { NSSound.beep(); return nil }
                    stop()
                    core.bind(shortcut)
                    return nil
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
        .onDisappear { stop() }
    }

    private func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        core.hotKeys.isPaused = false
    }
}

enum NotificationStyle: String, CaseIterable, Identifiable {
    case menuBar, toast
    var id: Self { self }
    var title: String {
        switch self {
        case .toast: "Toast"
        case .menuBar: "Menu Bar"
        }
    }
}

@MainActor
final class Feedback {
    static let anchoredPadding: CGFloat = 16
    private var panel: NSPanel?
    private var dismissal: Task<Void, Never>?
    /// When set, messages appear as words beside this item's icon instead of as toasts.
    var statusItem: NSStatusItem? { willSet { hide() } }

    func hide() {
        dismissal?.cancel()
        panel?.orderOut(nil)
        panel = nil
        guard let statusItem, let button = statusItem.button, !button.title.isEmpty else { return }
        button.title = ""
        button.imagePosition = .imageOnly
        statusItem.length = NSStatusItem.squareLength
    }

    /// A toast sits just above the Dock, on the thumbnail baseline. Without an explicit anchor it
    /// uses the display under the pointer. `short` is the wording for the menu bar, where room is tight.
    func show(title: String, short: String? = nil, symbol: String, isNoOp: Bool = false, bottomCenter: CGPoint? = nil) {
        hide()
        if let statusItem, let button = statusItem.button {
            button.title = short ?? title
            button.imagePosition = .imageLeading
            statusItem.length = NSStatusItem.variableLength
        } else {
            showToast(title: title, symbol: symbol, bottomCenter: bottomCenter)
        }
        dismissal = Task { [weak self] in
            try? await Task.sleep(for: .seconds(isNoOp ? 3 : 1.5))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    private func showToast(title: String, symbol: String, bottomCenter: CGPoint?) {
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        guard let anchor = bottomCenter ?? screen.map({ ScreenshotPreviewHUD.anchor(in: $0.visibleFrame) }) else { return }
        let window = Self.makePanel(title: title, symbol: symbol, bottomCenter: anchor)
        window.orderFrontRegardless()
        panel = window
    }

    static func makePanel(title: String, symbol: String, bottomCenter: CGPoint) -> NSPanel {
        let view = NSHostingView(rootView: Label(title, systemImage: symbol)
            .padding().glassEffect()
            .padding(.all, anchoredPadding).fixedSize())
        let window = NSPanel(contentRect: CGRect(origin: .zero, size: view.fittingSize),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .statusBar
        window.ignoresMouseEvents = true
        PanelHosting.install(view, in: window)
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.setFrameOrigin(CGPoint(
            x: (bottomCenter.x - window.frame.width / 2).rounded(),
            y: (bottomCenter.y - anchoredPadding).rounded()))
        return window
    }
}
