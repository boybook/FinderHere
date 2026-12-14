import Cocoa
import FinderSync

/// Finder Sync 扩展：在访达工具栏提供一个按钮，点击后弹出菜单。
/// 工具栏图标使用 SF Symbol 渲染的模板图，由访达按系统样式着色，与原生按钮一致。
@objc(FHFinderSync)
final class FHFinderSync: FIFinderSync {

    override init() {
        super.init()
        let controller = FIFinderSyncController.default()
        var urls: Set<URL> = [URL(fileURLWithPath: "/")]
        if let volumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes]) {
            urls.formUnion(volumes)
        }
        controller.directoryURLs = urls

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didMountNotification, object: nil, queue: .main
        ) { note in
            if let url = note.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL {
                FIFinderSyncController.default().directoryURLs.insert(url)
            }
        }
    }

    // MARK: - 工具栏

    override var toolbarItemName: String { "FinderHere" }

    override var toolbarItemToolTip: String {
        NSLocalizedString("Open in Terminal / Copy Path", comment: "Toolbar tooltip")
    }

    override var toolbarItemImage: NSImage {
        Self.symbolImage(named: "terminal", pointSize: 15) ?? NSImage()
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu {
        let menu = NSMenu(title: "")
        guard menuKind == .toolbarItemMenu else { return menu }

        let open = NSMenuItem(title: NSLocalizedString("Open in Terminal", comment: "Menu item"), action: #selector(openInTerminal(_:)), keyEquivalent: "")
        open.image = Self.symbolImage(named: "terminal", pointSize: 13, square: true, tint: .labelColor)
        menu.addItem(open)

        let copy = NSMenuItem(title: NSLocalizedString("Copy Path", comment: "Menu item"), action: #selector(copyPath(_:)), keyEquivalent: "")
        copy.image = Self.symbolImage(named: "doc.on.doc", pointSize: 13, square: true, tint: .labelColor)
        menu.addItem(copy)

        return menu
    }

    // MARK: - 动作

    /// 打开终端：选中了单个文件夹时打开它，否则打开当前窗口所在目录。
    /// 扩展运行在沙盒中，因此通过 URL Scheme 交给宿主 App 去启动终端。
    @objc func openInTerminal(_ sender: AnyObject?) {
        guard let dir = targetDirectory() else { return }
        var components = URLComponents()
        components.scheme = "finderhere"
        components.host = "open"
        components.queryItems = [URLQueryItem(name: "path", value: dir.path)]
        if let url = components.url {
            NSWorkspace.shared.open(url)
        }
    }

    /// 复制路径：有选中项时复制选中项（多个以换行分隔），否则复制当前目录。
    @objc func copyPath(_ sender: AnyObject?) {
        let controller = FIFinderSyncController.default()
        var urls = controller.selectedItemURLs() ?? []
        if urls.isEmpty, let target = controller.targetedURL() {
            urls = [target]
        }
        guard !urls.isEmpty else { return }
        let text = urls.map { $0.path }.joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    private func targetDirectory() -> URL? {
        let controller = FIFinderSyncController.default()
        if let selected = controller.selectedItemURLs(), selected.count == 1,
           (try? selected[0].resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true,
           (try? selected[0].resourceValues(forKeys: [.isPackageKey]).isPackage) != true {
            return selected[0]
        }
        return controller.targetedURL()
    }

    // MARK: - 图标

    /// 把 SF Symbol 栅格化为位图。扩展的图片需要跨进程传给访达，
    /// 位图比 symbol/绘制回调型 NSImage 更可靠。
    /// - `square`：画在居中的正方形画布上。访达会把菜单图标缩放成正方形，
    ///   像 `terminal` 这样偏宽的符号不加留白就会被压扁。
    /// - `tint`：传入颜色时按当前系统外观直接染色（如菜单项用 `.labelColor`）。
    ///   FinderSync 序列化菜单项时只传 TIFF 数据、会丢弃 `isTemplate`，若保持黑色模板图
    ///   在暗色模式下图标会显示为黑色；工具栏按钮则会单独传递 `isTemplate`，传 `nil` 即可。
    static func symbolImage(
        named symbol: String,
        pointSize: CGFloat,
        square: Bool = false,
        tint: NSColor? = nil
    ) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        guard let symbolImage = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
            .withSymbolConfiguration(config) else { return nil }

        let symbolSize = symbolImage.size
        let side = max(symbolSize.width, symbolSize.height)
        let size = square ? NSSize(width: side, height: side) : symbolSize
        let scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int((size.width * scale).rounded(.up)),
            pixelsHigh: Int((size.height * scale).rounded(.up)),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = size

        let appearance = NSApp?.effectiveAppearance ?? NSAppearance.currentDrawing()
        appearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            let origin = NSPoint(x: (size.width - symbolSize.width) / 2, y: (size.height - symbolSize.height) / 2)
            symbolImage.draw(in: NSRect(origin: origin, size: symbolSize))
            if let tint {
                tint.setFill()
                NSRect(origin: .zero, size: size).fill(using: .sourceIn)
            }
            NSGraphicsContext.restoreGraphicsState()
        }

        let image = NSImage(size: size)
        image.addRepresentation(rep)
        image.isTemplate = (tint == nil)
        return image
    }
}
