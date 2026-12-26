import AppKit

@main
@MainActor
struct Integration {
    static func main() async {
        _ = NSApplication.shared
        let suite = "InspectShooter.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        let board = NSPasteboard.withUniqueName()
        defer {
            board.releaseGlobally()
            defaults.removePersistentDomain(forName: suite)
        }
        let keys = HotKeyCenter()
        let manager = ScreenshotManager(hotKeys: keys, defaults: defaults, output: board)
        manager.roundedCorners = false
        manager.hidesAppWindows = true
        manager.previewDuration = 7
        let restored = ScreenshotManager(hotKeys: keys, defaults: defaults, output: board)
        precondition(!restored.roundedCorners && restored.hidesAppWindows && restored.previewDuration == 7)
        let context = CGContext(data: nil, width: 80, height: 60, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.fill(CGRect(x: 0, y: 0, width: 80, height: 60))
        let image = context.makeImage()!
        let ok = await manager.copyEdited(image, roundedCorners: false)
        precondition(ok && board.types?.contains(.tiff) == true)
        let bitmap = NSBitmapImageRep(data: board.data(forType: .tiff)!)!
        precondition(bitmap.pixelsWide == 80 && bitmap.pixelsHigh == 60)
        let binding = KeyShortcut(carbonKeyCode: 6, carbonModifiers: 2048)
        let restoredBinding = try! JSONDecoder().decode(KeyShortcut.self, from: JSONEncoder().encode(binding))
        precondition(restoredBinding == binding)
        let key = KeyShortcut(carbonKeyCode: 111, carbonModifiers: 6912)
        keys.register(id: "fixture", shortcut: key) {}
        precondition(keys.claims(key))
        keys.unregister(id: "fixture")
        precondition(!keys.claims(key))
        print("PASS  preferences, TIFF round trip, shortcut coding and Carbon registration")
    }
}
