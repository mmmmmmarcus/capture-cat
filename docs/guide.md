[CaptureCat](../README.md) · English · [简体中文](guide.zh-CN.md)

# CaptureCat guide

Press **⌥Z** or choose **Capture Screenshot** from the cat menu. The screen freezes while you choose what to capture. Press **Esc** to cancel.

## Choose a target

| To capture | What to do |
| --- | --- |
| An element | Hover over a button or text block. Scroll to expand or shrink the blue outline one level at a time. Click to copy the highlighted area. |
| A region | Drag from one corner to the other. The outline stays steady and the cat looks back at your starting point. |
| A window or display | Press **Space**, then click a window. Click the desktop to capture the entire display. |
| Text | Press **Tab**, then click an element or drag across an area. CaptureCat recognizes the text on your Mac and copies it to the clipboard. |
| A color | Right-click a pixel to copy its hex value, such as `#FF9500`. This also works in window and text modes. |

Press **Space** or **Tab** again to leave that mode. The elements available for selection depend on what the app exposes to macOS Accessibility.

## Measure spacing

To check the padding around a button, release the shortcut keys, hover over the button, then hold **⌥**. The cat turns into a crosshair. Scroll to select the surrounding container and read all four insets in points. Move to another control on the same display to measure the gap between them.

While you hold **⌥**, clicks and drags only measure. Release it to hide the guides and resume capturing.

## Pin or edit a screenshot

CaptureCat copies the screenshot immediately. Press **⌘V** to paste it. While the thumbnail is visible, you can also do the following.

- **Edit** — Click a thumbnail, or press **Return** to open the newest one.
- **Pin** — Drag a thumbnail out to keep it above other windows. Drag a corner to resize it.
- **Reopen or dismiss** — Click a pinned image to edit it. On a thumbnail or pin, swipe up to edit or down to dismiss.

| Editor shortcut | Action |
| --- | --- |
| **R** | Drag for a rectangle or right-drag for an arrow. |
| **O** / **P** / **T** | Draw an oval, draw freehand, or add text. |
| **M** / **B** | Pixelate or blur a region. |
| **E** | Use Smart Erase to fill the selected area from surrounding pixels. |
| **H** | Use Hide Text to cover detected text with black bars. |
| **⌘Z** / **⇧⌘Z** | Undo or redo an edit. |
| **⌘S** / **⌘Return** | Save to a file or copy the edited image. |

> [!IMPORTANT]
> Check that Hide Text covered everything sensitive before sharing. A clipboard manager may retain the original screenshot even after you copy the edited version.

## Settings

Open **Settings…** from the cat menu to change the shortcut, OCR language, or thumbnail duration (1–60 seconds). You can hide desktop icons and CaptureCat windows in screenshots, toggle rounded corners and window shadows, choose Retina or 1× resolution, and save as PNG or JPG.

Under **General**, choose whether CaptureCat appears in the menu bar, the Dock, or neither. Opening CaptureCat again while it runs always brings Settings forward, so the app stays reachable with both turned off. **Notifications** sets how CaptureCat confirms an action: **Menu Bar**, the default, shows a few words beside the cat, such as "Captured" or "Copied", and **Toast** shows a message near the bottom of the screen. If the menu bar icon is off, toasts are used either way. To walk through setup again, choose **Help → Replay Onboarding** from the cat menu.

On first launch, CaptureCat imports compatible capture settings and the shortcut from Spotter if available. The apps keep separate settings afterward. If **⌥Z** does nothing, check your shortcut and [permissions](../README.md#install). Restart CaptureCat if macOS asks.

## Build from source

Use an Apple silicon Mac running macOS 26 or later with Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen). CaptureCat uses Swift 6, SwiftUI, and AppKit. From the repository root, run

```sh
xcodegen generate
open CaptureCat.xcodeproj
```

Select the **CaptureCat** scheme, choose your team and signing identity under **Signing & Capabilities**, then press **⌘R**. To keep signing changes across project regeneration, edit [project.yml](../project.yml).

Run `bash Tools/test.sh` for the four automated suites. The [manual checklist](screenshot.md) covers permissions, multiple displays, pointer handling, and editing.
