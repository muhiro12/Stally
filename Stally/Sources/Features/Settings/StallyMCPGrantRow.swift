#if os(macOS)
import AppKit
import SwiftUI

struct StallyMCPGrantRow: View {
    let grant: StallyMCPPermissions.Grant
    let access: StallyLocalMCPAccess

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(verbatim: grant.client.identifier)
                HStack {
                    Text("Team ID", tableName: "MCP")
                    Text(verbatim: grant.client.team)
                }
                .font(.caption)
                if let expiresAt = grant.expiresAt {
                    TimelineView(.explicit([Date.now, expiresAt].sorted())) { context in
                        if grant.isActive(at: context.date) {
                            let date = expiresAt.formatted(date: .abbreviated, time: .shortened)
                            Text("Allowed until \(date)", tableName: "MCP")
                        } else {
                            Text("Expired", tableName: "MCP")
                        }
                    }
                } else {
                    Text("Always Allowed", tableName: "MCP")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button(role: .destructive) {
                access.revoke(grant.client)
            } label: {
                Text("Revoke Access", tableName: "MCP")
            }
        }
    }
}
#endif
