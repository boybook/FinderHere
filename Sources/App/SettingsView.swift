import FinderSync
import SwiftUI

/// 设置窗口。
/// 不使用 Form：Form 内部是滚动视图，在透明标题栏窗口里会被自动加上内容边距，
/// 与 fixedSize 计算的高度不一致，导致内容整体上移、第一行被裁切。
/// 这里用 VStack 手工绘制分组样式，布局完全确定。
struct SettingsView: View {
    @AppStorage(TerminalApp.defaultsKey) private var terminalID = TerminalApp.all[0].bundleID
    @State private var extensionEnabled = FIFinderSyncController.isExtensionEnabled

    private let terminals = TerminalApp.installed
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"

    var body: some View {
        VStack(spacing: 24) {
            header

            GroupedSection {
                Row("Finder Extension") {
                    HStack(spacing: 10) {
                        Label(extensionEnabled ? "Enabled" : "Not Enabled",
                              systemImage: extensionEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(extensionEnabled ? .green : .orange)
                        Button("Open Settings…") {
                            FIFinderSyncController.showExtensionManagementInterface()
                        }
                    }
                }
                RowDivider()
                Row("Open With") {
                    Picker("Open With", selection: $terminalID) {
                        ForEach(terminals) { terminal in
                            Label {
                                Text(terminal.displayName)
                            } icon: {
                                Image(nsImage: terminal.icon)
                            }
                            .tag(terminal.bundleID)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                }
            }

            GroupedSection("Add to Finder Toolbar") {
                step(1, "Enable the FinderHere Finder extension above.")
                RowDivider()
                step(2, "Right-click the toolbar of any Finder window and choose “Customize Toolbar…”.")
                RowDivider()
                step(3, "Drag the FinderHere button onto the toolbar.")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 36)      // 让出透明标题栏（红绿灯按钮）的位置
        .padding(.bottom, 20)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .ignoresSafeArea()      // 顶部边距由上面的 padding 自行处理，避免再叠加标题栏安全区
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            extensionEnabled = FIFinderSyncController.isExtensionEnabled
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
            Text("FinderHere")
                .font(.title2.weight(.semibold))
            Text("Open in Terminal and Copy Path, right from the Finder toolbar.")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                Text("Version \(version)")
                Text("·")
                Link("GitHub", destination: URL(string: "https://github.com/boybook/FinderHere")!)
            }
            .font(.caption)
            .foregroundStyle(.tertiary)
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(number)")
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(.white)
                .frame(width: 18, height: 18)
                .background(Circle().fill(Color.accentColor))
            Text(text)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}

// MARK: - 分组样式组件（仿系统 grouped 表单）

private struct GroupedSection<Content: View>: View {
    var title: LocalizedStringKey?
    @ViewBuilder var content: Content

    init(_ title: LocalizedStringKey? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title)
                    .font(.headline)
                    .padding(.leading, 12)
            }
            VStack(spacing: 0) { content }
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.primary.opacity(0.045))
                )
        }
    }
}

private struct Row<Content: View>: View {
    var label: LocalizedStringKey
    @ViewBuilder var content: Content

    init(_ label: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        HStack {
            Text(label)
            Spacer(minLength: 12)
            content
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
    }
}

private struct RowDivider: View {
    var body: some View {
        Divider().padding(.horizontal, 12)
    }
}
