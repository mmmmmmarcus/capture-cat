import AppKit
import CoreGraphics
import CoreServices
// `@preconcurrency` downgrades AX concurrency diagnostics: `kAXTrustedCheckOptionPrompt` is a mutable C global but process-constant.
@preconcurrency import ApplicationServices

enum Permissions {
    static func isAccessibilityTrusted() -> Bool {
        AXIsProcessTrusted()
    }

    /// Returns current trust state and prompts the user to grant it if needed.
    @discardableResult
    static func ensureAccessibility() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static func isScreenRecordingAllowed() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// The second opinion `CGPreflightScreenCaptureAccess()` needs: that call caches a `false`
    /// answer for the life of the process, so a grant made while Inspect Shooter runs can never flip it.
    /// This one is live and prompt-free, at ~0.5 ms. Off the main actor, like every caller of it.
    nonisolated static func screenRecordingWindowProbe() -> Bool {
        let windows =
            CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        return PermissionsProbe.screenRecordingGranted(
            windows: windows, ownProcessID: Int(ProcessInfo.processInfo.processIdentifier))
    }

    @discardableResult
    static func requestScreenRecording() -> Bool {
        CGRequestScreenCaptureAccess()
    }

}
enum PermissionsProbe {
    static let windowLayerKey = "kCGWindowLayer"
    static let windowOwnerPIDKey = "kCGWindowOwnerPID"
    static let windowNameKey = "kCGWindowName"
    static func screenRecordingGranted(windows: [[String: Any]], ownProcessID: Int) -> Bool {
        for window in windows {
            guard let layer = window[windowLayerKey] as? Int, layer == 0 else { continue }
            guard let pid = window[windowOwnerPIDKey] as? Int, pid != ownProcessID else { continue }
            if window[windowNameKey] != nil { return true }
        }
        return false
    }
}
