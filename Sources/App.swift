import SwiftUI
import Carbon.HIToolbox

#if !INTEGRATION_TEST
import Sparkle
#endif

#if !INTEGRATION_TEST
@main
#endif
@MainActor
final class AppCore: NSObject, NSApplicationDelegate, ObservableObject {
    static let shared = AppCore()
    let hotKeys = HotKeyCenter()
    lazy var screenshot = ScreenshotManager(hotKeys: hotKeys)
    let hud = Feedback()
    var editor: NSWindow?
    var preferences: NSWindow?
    private var item: NSStatusItem?
    #if !INTEGRATION_TEST
    private lazy var updater = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    #endif
    @Published var shortcut = KeyShortcut(carbonKeyCode: kVK_ANSI_Z, carbonModifiers: optionKey)
    @Published var conflict = false

    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.setActivationPolicy(.accessory)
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
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit CaptureCat", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        status.menu = menu
        bind(shortcut)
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
                ScreenshotSettingsView().frame(width: 460, height: 580)))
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
    @State private var monitor: Any?

    var body: some View {
        LabeledContent(core.conflict ? "Shortcut unavailable" : "Capture Screenshot") {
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

@MainActor
final class Feedback {
    static let anchoredPadding: CGFloat = 16
    private var panel: NSPanel?
    func hide() { panel?.orderOut(nil); panel = nil }

    func show(title: String, symbol: String, isNoOp: Bool = false, bottomCenter: CGPoint? = nil) {
        hide()
        let window = Self.makePanel(title: title, symbol: symbol, bottomCenter: bottomCenter)
        window.orderFrontRegardless()
        panel = window
        DispatchQueue.main.asyncAfter(deadline: .now() + (isNoOp ? 3 : 1.5)) { [weak window] in window?.orderOut(nil) }
    }

    static func makePanel(title: String, symbol: String, bottomCenter: CGPoint?) -> NSPanel {
        let view = NSHostingView(rootView: Label(title, systemImage: symbol)
            .padding().glassEffect()
            .padding(.all, bottomCenter == nil ? nil : anchoredPadding).fixedSize())
        let window = NSPanel(contentRect: CGRect(origin: .zero, size: view.fittingSize),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .statusBar
        window.ignoresMouseEvents = true
        PanelHosting.install(view, in: window)
        if let bottomCenter {
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.setFrameOrigin(CGPoint(
                x: (bottomCenter.x - window.frame.width / 2).rounded(),
                y: (bottomCenter.y - anchoredPadding).rounded()))
        } else {
            window.center()
        }
        return window
    }
}
