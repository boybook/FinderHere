import FinderSync
import SwiftUI

struct SettingsView: View {
    @AppStorage(TerminalApp.defaultsKey) private var terminalID = TerminalApp.all[0].bundleID
    @State private var extensionEnabled = FIFinderSyncController.isExtensionEnabled

    private let terminals = TerminalApp.installed
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"

    var body: some View {
        VStack(spacing: 0) {
            header
            Form {
                Section {
                    LabeledContent("Finder Extension") {
                        HStack(spacing: 10) {
                            Label(extensionEnabled ? "Enabled" : "Not Enabled",
                                  systemImage: extensionEnabled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(extensionEnabled ? .green : .orange)
                            Button("Open Settings…") {
                                FIFinderSyncController.showExtensionManagementInterface()
                            }
                        }
                    }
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
                }

                Section("Add to Finder Toolbar") {
                    step(1, "Enable the FinderHere Finder extension above.")
                    step(2, "Right-click the toolbar of any Finder window and choose “Customize Toolbar…”.")
                    step(3, "Drag the FinderHere button onto the toolbar.")
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
        }
        .frame(width: 460)
        .fixedSize()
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
        .padding(.top, 28)
        .padding(.bottom, 4)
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
        }
    }
}
