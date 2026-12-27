#if os(macOS)
import AppKit
import SwiftUI

struct StallyMCPSettingsView: View {
    let access: StallyLocalMCPAccess

    var body: some View {
        Form {
            StallyMCPConnectionSection(access: access)
            if !access.permissions.grants.isEmpty {
                Section {
                    ForEach(access.permissions.grants, id: \.client) { grant in
                        StallyMCPGrantRow(grant: grant, access: access)
                    }
                } header: {
                    Text("Allowed Clients", tableName: "MCP")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(Text(verbatim: "MCP"))
    }
}
#endif
