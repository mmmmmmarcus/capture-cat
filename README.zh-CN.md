<h1 align="center">
  <a href="https://github.com/mmmmmmarcus/capture-cat/releases/latest"><img src="docs/icons/native/Default.png" width="128" height="128" alt="CaptureCat 应用图标"></a><br>
  CaptureCat
</h1>

<p align="center">
  一款原生 macOS 截图工具。截取界面元素、测量间距、提取文字，按下 ⌥Z 就能开始。
</p>

<p align="center">
  <a href="https://github.com/mmmmmmarcus/capture-cat/releases/latest"><strong>下载</strong></a> ·
  <a href="docs/guide.zh-CN.md"><strong>使用指南</strong></a> ·
  <a href="https://github.com/mmmmmmarcus/capture-cat/issues"><strong>反馈问题</strong></a> ·
  <a href="README.md"><strong>English</strong></a>
</p>

<p align="center">
  <a href="https://github.com/mmmmmmarcus/capture-cat/releases/latest"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/github/release/mmmmmmarcus/capture-cat.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;label=RELEASE&amp;logo=lu:Tag&amp;valueColor=60A5FA">
    <img src="https://shieldcn.dev/github/release/mmmmmmarcus/capture-cat.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;label=RELEASE&amp;logo=lu:Tag&amp;valueColor=2563EB" alt="最新版本">
  </picture></a>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/macOS-26%2B.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=apple&amp;valueColor=F4F4F5">
    <img src="https://shieldcn.dev/badge/macOS-26%2B.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=apple&amp;valueColor=18181B" alt="macOS 26 或更高版本">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://shieldcn.dev/badge/CPU-arm64.svg?variant=ghost&amp;font=geist-mono&amp;mode=dark&amp;logo=lu:Cpu&amp;valueColor=B497FF">
    <img src="https://shieldcn.dev/badge/CPU-arm64.svg?variant=ghost&amp;font=geist-mono&amp;mode=light&amp;logo=lu:Cpu&amp;valueColor=7C3AED" alt="仅限 Apple 芯片">
  </picture>
</p>

<p align="center">
  <img src="docs/screenshot.jpg" alt="CaptureCat 深色模式编辑器，用白色箭头和文字标出了沙丘上的黑猫">
</p>

把鼠标移到按钮上，滚动滚轮，选框就能从按钮逐层扩大到工具栏，再到整个窗口。单击即可复制选区，也可以直接拖拽框选。拖动时，猫眼会一直看向你按下鼠标的地方。

按住 **⌥** 量间距，按 **Tab** 提取文字，右键单击像素复制十六进制色值。文字识别在 Mac 本地完成，离线也能用。

[查看截图模式、贴图用法和编辑快捷键 →](docs/guide.zh-CN.md)

## 安装

仅支持搭载 **Apple 芯片** 的 Mac，需运行 **macOS 26 或更高版本**。

1. [下载已通过 Apple 公证的 DMG](https://github.com/mmmmmmarcus/capture-cat/releases/latest)，打开后将 **CaptureCat** 拖到「应用程序」。
2. 打开 CaptureCat。按提示前往「系统设置 → 隐私与安全性」，允许「屏幕与系统音频录制」和「辅助功能」。
3. 按 **⌥Z** 开始截图。截完按 **⌘V** 粘贴，单击缩略图进入编辑，或将缩略图拖出来置顶。

单击菜单栏里的猫头图标，选择 **Check for Updates…** 即可检查更新。

## 反馈

欢迎在 [GitHub Issues](https://github.com/mmmmmmarcus/capture-cat/issues) 报告问题或提出建议。遇到问题时，请附上 macOS 版本、截图时使用的应用和复现步骤。

[从源码构建并测试 CaptureCat →](docs/guide.zh-CN.md#从源码构建)

## 许可协议

CaptureCat 的原创代码采用 [MIT 许可协议](LICENSE)，© 2026 Marcus Fei。

截图工具源自 [Spotter](https://github.com/mmmmmmarcus/Spotter/tree/3557baa884660e12ab98f1fec25702f4171fc8e9)。改编自 [Capso](https://github.com/lzhgus/Capso/tree/81c7ce50023b9b56d5b1ab569f0abd4551fcf2b1)（© 2026 lzhgus）的部分沿用 [Business Source License 1.1 及附加使用授权](Sources/Screenshot/Capso-BSL-1.1.txt)，对商业截图服务中的使用有限制。

应用更新由 [Sparkle](https://sparkle-project.org/) 提供，详见其[许可协议及第三方声明](Sources/Sparkle-LICENSE.txt)。
