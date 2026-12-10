<p align="center">
  <img src="docs/icon.png" width="128" alt="FinderHere icon">
</p>

<h1 align="center">FinderHere</h1>

<p align="center">
  A native-looking Finder toolbar button: <b>Open in Terminal</b> and <b>Copy Path</b>.<br>
  一个原生风格的访达工具栏按钮：<b>在终端中打开</b>、<b>复制路径</b>。
</p>

<p align="center">
  <a href="https://github.com/boybook/FinderHere/releases/latest">Download</a> ·
  <a href="#中文">中文</a>
</p>

---

## Why

Apps like OpenInTerminal-Lite put an **.app** in the Finder toolbar, so Finder draws its full-color app icon, which looks out of place next to the system buttons.

FinderHere uses a **Finder Sync extension** toolbar item instead. Its icon is a monochrome template image rendered from the SF Symbol `terminal`, so Finder styles it exactly like its own buttons, in light mode, dark mode, and on Liquid Glass.

## Features

- **Open in Terminal**: opens the selected folder, or the current folder if nothing is selected
- **Copy Path**: copies the selected items' paths (one per line), or the current folder's path
- Supported terminals: Terminal, iTerm2, Ghostty, Warp, kitty, WezTerm, Alacritty
- English and Simplified Chinese
- Requires macOS 13 or later; Universal binary (Apple silicon and Intel)

## Install

1. Download `FinderHere-x.y.z.dmg` from [Releases](https://github.com/boybook/FinderHere/releases/latest) and drag **FinderHere** into Applications.
2. The release is **not notarized**, so remove the quarantine flag before the first launch:
   ```sh
   xattr -dr com.apple.quarantine /Applications/FinderHere.app
   ```
3. Open FinderHere, click **Open Settings…**, and enable the FinderHere Finder extension.
4. In Finder, right-click the toolbar, choose **Customize Toolbar…**, and drag the FinderHere button onto the toolbar.

## App icon

The app icon is an [Icon Composer](https://developer.apple.com/icon-composer/) document (`Resources/App/AppIcon.icon`) made of three vector layers: the folder back, the folder front, and the prompt. On macOS 26 and later, the system renders it with Liquid Glass and supports the Default, Dark, Clear, and Tinted appearances. On older systems, it falls back to the `AppIcon.icns` that `actool` generates. To edit the icon, open it in Icon Composer, which comes with Xcode.

## Build from source

You need Xcode 26 or later (for its toolchain only; there is no Xcode project).

```sh
./build.sh            # build/FinderHere.app
./build.sh install    # install to ~/Applications, enable the extension, restart Finder
./build.sh dist       # build/dist/FinderHere-<version>.zip / .dmg
./build.sh icon       # export docs/icon.png from the Icon Composer file
```

Signing and notarization with a Developer ID:

```sh
xcrun notarytool store-credentials finderhere   # one-time setup
SIGN_IDENTITY="Developer ID Application: …" NOTARY_PROFILE=finderhere ./build.sh dist
```

## How it works

```
Sources/Extension/FinderSync.swift   Finder Sync extension: toolbar item, menu, copy path
Sources/App/main.swift               Host app: handles finderhere:// URLs, settings window
Sources/App/Terminals.swift          Supported terminals and how to open each one
Sources/App/SettingsView.swift       SwiftUI settings
Resources/App/AppIcon.icon           App icon (Icon Composer, Liquid Glass)
Resources/{App,Extension}/           Info.plist, entitlements, localizations
```

The extension must run in the sandbox, so it can't launch other apps directly. **Open in Terminal** opens `finderhere://open?path=…` instead. That launches the host app in the background with no Dock icon. The host app opens the terminal and quits about a second later. It only accepts absolute paths to existing directories.

To publish a release, bump `VERSION`, then push a `v*` tag. GitHub Actions builds the zip and dmg and attaches them to the release.

Inspired by [OpenInTerminal](https://github.com/Ji4n1ng/OpenInTerminal).

---

## 中文

### 为什么

OpenInTerminal-Lite 这类 app 是把一个 **.app** 拖进访达工具栏，访达会原样显示它的彩色图标，和系统按钮放在一起格格不入。

FinderHere 改用 **Finder Sync 扩展**提供工具栏按钮。图标是由 SF Symbol（`terminal`）渲染出的单色模板图，访达会按自己按钮的样式给它着色，因此在亮色、暗色和玻璃效果下都和系统按钮一致。

### 功能

- **在终端中打开**：打开选中的文件夹；没有选中时打开当前文件夹
- **复制路径**：复制选中项的路径（每行一个）；没有选中时复制当前文件夹的路径
- 支持的终端：终端、iTerm2、Ghostty、Warp、kitty、WezTerm、Alacritty
- 界面支持中文和英文
- 需要 macOS 13 及以上；通用二进制（Apple 芯片和 Intel 都可运行）

### 安装

1. 从 [Releases](https://github.com/boybook/FinderHere/releases/latest) 下载 `FinderHere-x.y.z.dmg`，把 **FinderHere** 拖进「应用程序」。
2. 发布版**未经公证**，首次打开前需要先去掉隔离标记：
   ```sh
   xattr -dr com.apple.quarantine /Applications/FinderHere.app
   ```
3. 打开 FinderHere，点击「打开扩展设置…」，启用 FinderHere 访达扩展。
4. 在访达工具栏上右键，选择「自定义工具栏…」，把 FinderHere 按钮拖到工具栏上。

### 从源码构建

参见上文 [Build from source](#build-from-source)。运行 `./build.sh install` 即可构建并安装到本机。
