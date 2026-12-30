import SwiftUI

extension AppCore {
    /// A pinned window edits the capture it holds, which is not necessarily the most recent one.
    func showScreenshotEditor(for capture: ScreenshotCapturePayload) {
        editor?.close()
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: Self.screenshotEditorWindowSize(for: capture.image)),
                              styleMask: [.titled, .resizable, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            window.standardWindowButton(button)?.isHidden = true
        }
        let host = NSHostingView(rootView: ScreenshotEditorView(capture: capture).environmentObject(self))
        host.sizingOptions = []
        host.safeAreaRegions = []
        window.contentView = host
        window.minSize = Self.screenshotEditorMinimumSize
        editor = window
        window.center()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(nil)
    }

    /// The capture's own thumbnail replaces a worded HUD: click it or press Return to edit, or drag
    /// it off to leave it pinned above every app. Each capture gets its own, so shots taken in
    /// quick succession queue up side by side.
    private func showScreenshotPreview(from sourceRect: CGRect?) {
        guard let capture = screenshot.lastCapture else { return }
        screenshot.showPreview(for: capture.image, from: sourceRect) { [weak self] in
            self?.showScreenshotEditor(for: capture)
        } onPin: { [weak self] thumbnail, point in
            guard let self else { return nil }
            return screenshot.pin(capture, thumbnail: thumbnail, at: point) { [weak self] pinned in
                self?.showScreenshotEditor(for: pinned)
            }
        }
    }

    /// Wide enough for the action bar and no wider; a small capture now sits at 1:1 inside it
    /// rather than being stretched to fill.
    private static let screenshotEditorMinimumSize = CGSize(width: 620, height: 400)

    /// The capture at native points plus the toolbar, clamped into the visible frame.
    private static func screenshotEditorWindowSize(for image: CGImage) -> CGSize {
        let scale = NSScreen.main?.backingScaleFactor ?? 2
        let toolbarHeight = ScreenshotEditorView.toolbarHeight
        let canvasPadding = Theme.Spacing.xl * 2
        let content = CGSize(
            width: CGFloat(image.width) / scale + ScreenshotEditorView.canvasHorizontalInset,
            height: CGFloat(image.height) / scale + canvasPadding + toolbarHeight)
        let limit = (NSScreen.main?.visibleFrame.size).map {
            CGSize(width: $0.width * 0.85, height: $0.height * 0.85)
        } ?? CGSize(width: 1200, height: 800)
        return CGSize(
            width: min(max(content.width, screenshotEditorMinimumSize.width), limit.width),
            height: min(max(content.height, screenshotEditorMinimumSize.height), limit.height))
    }

    func captureScreenshot() {
        if screenshot.isCapturing {
            // The overlay is deliberately near-invisible, so the shortcut that opened it is the one
            // a stuck user reaches for. Make it the way out rather than a no-op.
            guard screenshot.acceptsShortcutCancel else {
                AppLog.info("screenshot", "Capture ignored; the selection only just opened.")
                return
            }
            AppLog.info("screenshot", "Shortcut pressed during a selection; cancelling it.")
            screenshot.cancel()
            return
        }
        if onboarding.interceptsShortcut() { return }
        AppLog.info("screenshot", "Capture request reached AppCore.")
        // Asking here, before the selection opens, keeps macOS's own prompts from landing mid-capture.
        guard onboarding.readyToCapture() else {
            AppLog.info("screenshot", "Capture deferred to setup; a permission is missing.")
            onboarding.show(.permissions)
            return
        }
        // CaptureCat's own windows only get out of the way when the user asks for it.
        if screenshot.hidesAppWindows {
            editor?.orderOut(nil)
            preferences?.orderOut(nil)
            hud.hide()
        }
        onboarding.captureBegan()
        screenshot.begin { [weak self] result in
            guard let self else { return }
            onboarding.captureEnded()
            switch result {
            case .copied:
                onboarding.captureSucceeded()
                showScreenshotPreview(from: screenshot.lastCaptureRect)
                // The thumbnail already confirms the capture on screen, so only the menu bar adds words.
                if hud.statusItem != nil { hud.show(title: "Captured", symbol: "checkmark.circle") }
            case .textCopied(let anchor):
                hud.show(title: "Text Copied", symbol: "text.viewfinder", bottomCenter: anchor)
            case .colorCopied(let hex):
                onboarding.colorCopied(hex)
                hud.show(title: "Copied \(hex)", symbol: "eyedropper")
            case .noTextFound(let anchor):
                hud.show(title: "No Text Found", symbol: "text.viewfinder", isNoOp: true, bottomCenter: anchor)
            case .textRecognitionFailed(let anchor):
                hud.show(title: "Screenshot Failed", symbol: "exclamationmark.triangle", isNoOp: true, bottomCenter: anchor)
            case .permissionRequired:
                onboarding.screenRecordingWasRefused()
                onboarding.show(.permissions)
            case .accessibilityRequired:
                onboarding.show(.permissions)
            case .failed:
                hud.show(title: "Screenshot Failed", symbol: "exclamationmark.triangle", isNoOp: true)
            case .cancelled:
                break
            }
        }
    }
}
