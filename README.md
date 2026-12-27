<p align="center">
  <img src="docs/icons/native/Default.png" width="128" height="128" alt="Capture Cat app icon">
</p>

<h1 align="center">Capture Cat</h1>

<p align="center">
  Capture screenshots, measure spacing, and copy text or colors from your screen.<br>
  A native menu bar app for macOS 26 and later.
</p>

## Take a screenshot

Press **⌥Z** or choose **Capture Screenshot** from the camera menu. A pulsing blue outline shows what a click will capture. Click the highlighted element or drag to select a region.

| While selecting | Action |
| --- | --- |
| Space | Switch to window capture. Press again to return. |
| Tab | Switch to on-device text recognition. Click or drag to copy text. |
| Right-click | Copy the color under the pointer as a hex value. |
| Esc | Cancel. |

On first use, grant **Screen & System Audio Recording** for screen capture and **Accessibility** for element selection and pointer controls. Restart Capture Cat if macOS prompts you to.

In **Settings**, you can change the shortcut, choose an OCR language, or hide Finder desktop icons from screenshots. On first launch, Capture Cat imports compatible capture settings and shortcuts from Spotter if available. Changes stay independent afterward.

## Measure spacing

Press and release **⌥Z**, then hover over the first element. Hold **⌥** and move to another element on the same display. Guides show the gap between elements or the margins inside a container, in points. Scroll to change the target level. Release **⌥** to hide the guides.

## Edit or pin a capture

Click the thumbnail or press **Return** to edit. Drag the thumbnail out to pin it above other windows.

| Tool | Shortcut |
| --- | --- |
| Rectangle or arrow | **R**, then drag for a rectangle or right-drag for an arrow |
| Oval, pencil, text | **O**, **P**, **T** |
| Pixelate or blur | **M**, **B** |
| Smart Erase | **E** to fill an area using nearby pixels |
| Hide Text | **H** to cover detected text with black bars |

Press **⌘S** to save or **⌘Return** to copy the edited image.

> **Before sharing**, check that Hide Text caught everything. Capture Cat copies the original image to the system clipboard before editing. It keeps no screenshot history, but clipboard managers may retain the original.

## Build from source

Install Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen). From the repository root, run

```sh
xcodegen generate
open CaptureCat.xcodeproj
```

Select the **CaptureCat** scheme, choose your own signing team and identity under **Signing & Capabilities**, then run the app. For persistent signing changes, edit `project.yml` before regenerating the project.

Run `bash Tools/test.sh` for the automated tests. See the [regression checklist](docs/screenshot.md) for multi-display capture, permissions, and other manual checks.

## License and credits

Capture Cat’s original code is available under the [MIT License](LICENSE) © 2026 Marcus Fei. The screenshot tools originated in [Spotter](https://github.com/mmmmmmarcus/Spotter/tree/3557baa884660e12ab98f1fec25702f4171fc8e9).

The overlay and ScreenCaptureKit architecture include adaptations from [Capso](https://github.com/lzhgus/Capso/tree/81c7ce50023b9b56d5b1ab569f0abd4551fcf2b1) © 2026 lzhgus. Those portions remain under the [Business Source License 1.1 and Additional Use Grant](Sources/Screenshot/Capso-BSL-1.1.txt), which permits non-commercial distribution and restricts use in commercial screen capture services.
