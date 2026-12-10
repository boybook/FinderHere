import AppKit

/// 支持的终端，以及在指定目录打开它的方式。
struct TerminalApp: Identifiable, Hashable {
    enum Strategy: Hashable {
        /// 把目录作为文档交给终端打开（Terminal、iTerm2、Ghostty、Warp、kitty 都支持）
        case openFolder
        /// 以新实例启动并传入参数，`{path}` 会被替换为目录
        case launchArguments([String])
    }

    let name: String
    let bundleID: String
    let strategy: Strategy

    var id: String { bundleID }

    var appURL: URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
    }

    var isInstalled: Bool { appURL != nil }

    /// 显示名：优先使用系统里该 App 的本地化名称（如「终端」）
    var displayName: String {
        guard let appURL else { return name }
        return FileManager.default.displayName(atPath: appURL.path)
            .replacingOccurrences(of: ".app", with: "")
    }

    var icon: NSImage {
        let image = appURL.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSImage()
        image.size = NSSize(width: 16, height: 16)
        return image
    }

    static let all: [TerminalApp] = [
        .init(name: "Terminal", bundleID: "com.apple.Terminal", strategy: .openFolder),
        .init(name: "iTerm2", bundleID: "com.googlecode.iterm2", strategy: .openFolder),
        .init(name: "Ghostty", bundleID: "com.mitchellh.ghostty", strategy: .openFolder),
        .init(name: "Warp", bundleID: "dev.warp.Warp-Stable", strategy: .openFolder),
        .init(name: "kitty", bundleID: "net.kovidgoyal.kitty", strategy: .openFolder),
        .init(name: "WezTerm", bundleID: "com.github.wez.wezterm",
              strategy: .launchArguments(["start", "--cwd", "{path}"])),
        .init(name: "Alacritty", bundleID: "org.alacritty",
              strategy: .launchArguments(["--working-directory", "{path}"])),
    ]

    static var installed: [TerminalApp] { all.filter(\.isInstalled) }

    static let defaultsKey = "terminalBundleID"

    static var preferred: TerminalApp {
        let id = UserDefaults.standard.string(forKey: defaultsKey)
        return installed.first { $0.bundleID == id } ?? all[0]
    }

    func open(directory: URL) {
        guard let appURL else { return }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        switch strategy {
        case .openFolder:
            NSWorkspace.shared.open([directory], withApplicationAt: appURL, configuration: config) { _, error in
                if let error { NSLog("FinderHere: open failed: \(error)") }
            }
        case .launchArguments(let template):
            config.createsNewApplicationInstance = true
            config.arguments = template.map { $0 == "{path}" ? directory.path : $0 }
            NSWorkspace.shared.openApplication(at: appURL, configuration: config) { _, error in
                if let error { NSLog("FinderHere: launch failed: \(error)") }
            }
        }
    }
}
