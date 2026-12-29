<h1 align="center">
  <a href="https://github.com/mmmmmmarcus/capture-cat/releases/latest"><img src="docs/icons/native/Default.png" width="128" height="128" alt="CaptureCat app icon"></a><br>
  CaptureCat
</h1>

<p align="center">
  Screenshots that work like Inspect Element. Hover over anything on your Mac to highlight it, then click to capture it.
</p>

<p align="center">
  <a href="https://github.com/mmmmmmarcus/capture-cat/releases/latest"><strong>Download</strong></a> ·
  <a href="docs/guide.md"><strong>Guide</strong></a> ·
  <a href="https://github.com/mmmmmmarcus/capture-cat/issues"><strong>Report an issue</strong></a> ·
  <a href="README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p align="center">
  <a href="https://github.com/mmmmmmarcus/capture-cat/releases/latest"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/github/release/mmmmmmarcus/capture-cat.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;label=RELEASE&amp;logo=lu:Tag&amp;valueColor=60A5FA">
    <img src="https://shieldcn.dev/github/release/mmmmmmarcus/capture-cat.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;label=RELEASE&amp;logo=lu:Tag&amp;valueColor=2563EB" alt="Latest release">
  </picture></a>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/macOS-26%2B.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=apple&amp;valueColor=F4F4F5">
    <img src="https://shieldcn.dev/badge/macOS-26%2B.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=apple&amp;valueColor=18181B" alt="macOS 26 or later">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/CPU-arm64.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=lu:Cpu&amp;valueColor=B497FF">
    <img src="https://shieldcn.dev/badge/CPU-arm64.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=lu:Cpu&amp;valueColor=7C3AED" alt="Apple silicon only">
  </picture>
</p>

<p align="center">
  <img src="docs/screenshot.jpg" alt="CaptureCat’s editor in dark mode with a white arrow and a label pointing to a cat on a dune">
</p>

Hover over a button and scroll to expand the selection to its toolbar or window. Click to copy the selection, or drag to draw your own. The cat looks back at the corner where you started.

Hold **⌥** to measure a gap, press **Tab** to copy text, or right-click a pixel to copy its hex color. Text recognition runs on your Mac, even offline.

[Explore capture modes, pinned screenshots, and editing shortcuts →](docs/guide.md)

## Install

CaptureCat requires **Apple silicon** and **macOS 26 or later**.

1. [Download the notarized DMG](https://github.com/mmmmmmarcus/capture-cat/releases/latest), open it, and drag **CaptureCat** into **Applications**.
2. Launch CaptureCat. When prompted, allow **Screen & System Audio Recording** and **Accessibility** in **System Settings → Privacy & Security**.
3. Press **⌥Z** to capture. Paste with **⌘V**, click the thumbnail to edit, or drag it out to pin it above other windows.

To check for updates, click the cat in the menu bar and choose **Check for Updates…**

## Support

[Report a bug or suggest a feature](https://github.com/mmmmmmarcus/capture-cat/issues). For bugs, include your macOS version, the app you were capturing, and the steps to reproduce the problem.

[Build and test CaptureCat from source →](docs/guide.md#build-from-source)

## License

CaptureCat’s original code is available under the [MIT License](LICENSE) © 2026 Marcus Fei.

The capture tools originated in [Spotter](https://github.com/mmmmmmarcus/Spotter/tree/3557baa884660e12ab98f1fec25702f4171fc8e9). Portions adapted from [Capso](https://github.com/lzhgus/Capso/tree/81c7ce50023b9b56d5b1ab569f0abd4551fcf2b1) © 2026 lzhgus retain their [Business Source License 1.1 and Additional Use Grant](Sources/Screenshot/Capso-BSL-1.1.txt), which restrict use in commercial screen capture services.

Updates use [Sparkle](https://sparkle-project.org/). See its [license and notices](Sources/Sparkle-LICENSE.txt).
