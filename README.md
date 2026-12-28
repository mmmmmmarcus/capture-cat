<p align="center">
  <img src="docs/icons/native/Default.png" width="128" height="128" alt="CaptureCat app icon">
</p>

<h1 align="center">CaptureCat</h1>

<p align="center">
  A macOS menu bar app for screenshots, spacing measurements, text recognition, and color picking.
</p>

<p align="center">
  Apple silicon · macOS 26+ · Swift 6 · <a href="LICENSE">MIT License</a>
</p>

## Install

Download the DMG from the [latest release](https://github.com/mmmmmmarcus/capture-cat/releases/latest), open it, and drag **CaptureCat** to **Applications**. Quit any earlier copy first. For future updates, choose **Check for Updates…** from the cat menu.

## Take your first screenshot

1. Open **CaptureCat.app**. Look for the cat icon in the menu bar.
2. Press **⌥Z** or choose **Capture Screenshot** from the cat menu.
3. Click the element inside the pulsing blue outline, or drag to select a region. CaptureCat copies the image to the clipboard.
4. Paste with **⌘V**, click the thumbnail to edit, or drag it out to pin the image above other windows.

On first use, allow **Screen & System Audio Recording** and **Accessibility** in **System Settings → Privacy & Security**. CaptureCat uses these permissions to capture the screen, identify elements, and handle clicks during selection. Restart the app if macOS asks.

## While selecting

| Action | How |
| --- | --- |
| Adjust the selection | Hover over an element and scroll to expand or shrink the highlight one level at a time. Click to capture it. |
| Capture a window | Press **Space**, then click the window. Click the desktop to capture the display. |
| Copy text | Press **Tab**, then click a text block or drag across a region. Recognition runs on your Mac. |
| Copy a color | Right-click a pixel to copy its hex value. This also works in window and text modes. |
| Inspect spacing | Hover over an element, hold **⌥**, and move to another element on the same display. |
| Cancel | Press **Esc**. |

Press **Space** or **Tab** again to leave the corresponding mode.

As you drag out a region, the cat looks back at the corner where you started. The center of the eye stays on the pointer.

Release the shortcut keys before holding **⌥** to enter **Inspect**. The cat becomes a crosshair. Move from a control to its container to see all four insets in points, or scroll to change the target level. Clicks and drags won’t take a screenshot or copy a color. Release **⌥** to hide the guides, then click or drag to capture.

## Edit and save

Click a thumbnail or press **Return** while the latest preview is active to open the editor.

| Tool | Shortcut |
| --- | --- |
| Rectangle or arrow | **R**, then drag for a rectangle or right-drag for an arrow |
| Oval, pencil, text | **O**, **P**, **T** |
| Pixelate or blur | **M**, **B** |
| Smart Erase | **E**, then select an area to fill from nearby pixels |
| Hide Text | **H**, then select an area to cover detected text with black bars |

Press **⌘S** to save a file or **⌘Return** to copy the edited image.

> **Before sharing**
> Check that Hide Text covered everything sensitive. CaptureCat copies the original screenshot before you edit it. A clipboard manager may still have that original after you copy the edited image.

## Settings

Choose **Settings…** from the cat menu to change the shortcut, OCR language, or thumbnail duration. You can also hide desktop icons and CaptureCat windows during capture, adjust rounded corners and window shadows, choose Retina or 1× resolution, and save as PNG or JPG.

On first launch, CaptureCat imports compatible screenshot preferences and the shortcut from Spotter if available. The two apps keep separate settings afterward.

## Build from source

Use Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen). From the repository root, run

```sh
xcodegen generate
open CaptureCat.xcodeproj
```

Select the **CaptureCat** scheme and choose your signing team and identity under **Signing & Capabilities**. Run the app with **⌘R**. To keep signing changes across project regeneration, edit [project.yml](project.yml).

Run `bash Tools/test.sh` for the four automated suites. The [manual checklist](docs/screenshot.md) covers permissions, multiple displays, pointer handling, and editing.

## License

CaptureCat’s original code is released under the [MIT License](LICENSE) © 2026 Marcus Fei.

Updates use [Sparkle](https://sparkle-project.org/). Its [license and third-party notices](Sources/Sparkle-LICENSE.txt) are bundled with the app.

The screenshot tools originated in [Spotter](https://github.com/mmmmmmarcus/Spotter/tree/3557baa884660e12ab98f1fec25702f4171fc8e9). Parts of the overlay and ScreenCaptureKit implementation were adapted from [Capso](https://github.com/lzhgus/Capso/tree/81c7ce50023b9b56d5b1ab569f0abd4551fcf2b1) © 2026 lzhgus. Those portions retain their [Business Source License 1.1 and Additional Use Grant](Sources/Screenshot/Capso-BSL-1.1.txt), which restricts use in commercial screen capture services.
