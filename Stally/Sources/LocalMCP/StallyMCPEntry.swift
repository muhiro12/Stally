#if os(macOS)
import Foundation
import SwiftUI

@main
enum StallyMCPEntry {
    @MainActor
    static func main() {
        let arguments = CommandLine.arguments.dropFirst()
        if arguments.first == "--mcp" {
            StallyMCPSocket.relay()
        }
        StallyApp.main()
    }
}
#endif
