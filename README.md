# Inspect Shooter

Native macOS 26+ menu bar utility. Open the camera menu or press **⌥Z**. Change the binding in Settings. A conflicting shortcut can be retried by recording it again.

On first use allow Screen & System Audio Recording for screen pixels and Accessibility for element picking and pointer interception. Restart after granting access if macOS requests it. No capture runs at launch.

- Drag a region or click the highlighted element. Press Space for windows or Tab for on-device OCR. Right-click samples a color. Escape cancels.
- Click a thumbnail or press Return to annotate. Drag it out to pin it. Save with ⌘S or copy with ⌘Return.
- Images go to the system clipboard. Clipboard managers can retain them. Inspect Shooter keeps no history of its own.
- On first launch the app imports available capture preferences and a standard key combination from Spotter. Subsequent changes are independent.

## Development

Use Xcode 26 and XcodeGen. Run `bash Tools/test.sh`, then `xcodegen generate` and open InspectShooter.xcodeproj. Adjust signing for your own team when needed. Tests use synthetic images, offscreen views, an isolated preferences domain and a private pasteboard. Real capture on multiple displays and privacy prompts require a manual pass.

## Attribution

Extracted from Spotter © 2026 Marcus Fei at 3557baa884660e12ab98f1fec25702f4171fc8e9. See [AGPL-3.0](LICENSE).
The overlay and ScreenCaptureKit architecture adapt [Capso](https://github.com/lzhgus/Capso) © 2026 lzhgus, revision 81c7ce50023b9b56d5b1ab569f0abd4551fcf2b1. Its [Business Source License 1.1 and Additional Use Grant](Sources/Screenshot/Capso-BSL-1.1.txt) are included in the bundle. This local build is for personal use.
