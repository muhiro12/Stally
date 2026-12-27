#if os(macOS)
import AppKit
import SwiftUI

struct StallyMCPConnectionSection: View {
    #if DEBUG
    private static let server = "stally-debug"
    #else
    private static let server = "stally"
    #endif

    let access: StallyLocalMCPAccess
    @State private var copied = false

    var body: some View {
        Section {
            Toggle(isOn: Binding(
                get: { access.enabled },
                set: { enabled in
                    copied = false
                    if enabled {
                        access.enable()
                    } else {
                        access.disable()
                    }
                }
            )) {
                Text(verbatim: "MCP")
            }
            .disabled(!access.available)
            if access.enabled, let path = Bundle.main.executablePath {
                Button {
                    copyCommand(path)
                } label: {
                    if copied {
                        Text("Copied", tableName: "MCP")
                    } else {
                        Text("Copy Codex Setup Command", tableName: "MCP")
                    }
                }
                Text("Run the command once in Terminal. Keep Stally open while using MCP.", tableName: "MCP")
            }
            if access.failed {
                Text("Couldn’t update MCP settings. Try again.", tableName: "MCP")
            }
        } footer: {
            VStack(alignment: .leading) {
                Text(StallyLocalMCPAccess.warning)
                Text("Turning off MCP revokes access for all clients.", tableName: "MCP")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func copyCommand(_ path: String) {
        let quoted = path.replacingOccurrences(of: "'", with: "'\\''")
        let pasteboard = NSPasteboard.general
        pasteboard.prepareForNewContents(with: .currentHostOnly)
        copied = pasteboard.setString("codex mcp add \(Self.server) -- '\(quoted)' --mcp", forType: .string)
    }
}
#endif
