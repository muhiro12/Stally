import Foundation
import StallyLibrary
import SwiftData

/// Alternate entry point compiled only into the disposable integration host.
@main
@MainActor
enum Probe {
    private final class Decisions {
        var date = Date.now
        var approve = false
        var confirm = false

        func present() {
            report("presentation")
        }

        func respond(to prompt: StallyLocalMCPAccess.Prompt) -> StallyLocalMCPAccess.Decision {
            switch prompt {
            case .client:
                report("prompt")
                return approve ? .allowFor24Hours : .deny
            case .confirm:
                report("confirmation")
                return confirm ? .allow : .deny
            }
        }
    }

    static func main() async throws {
        guard Bundle.main.bundleIdentifier == "com.example.StallyMCPProbe" else {
            return
        }
        if CommandLine.arguments.dropFirst().first == "--mcp" {
            StallyMCPSocket.relay()
        }
        guard CommandLine.arguments.dropFirst() == ["--host"] else {
            return
        }
        let container = try StallyModelContainerFactory.inMemory()
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let decisions = Decisions()
        let access = StallyLocalMCPAccess(
            file: file,
            now: { decisions.date },
            ask: decisions.respond,
            activateLibrary: decisions.present
        )
        let session = StallyLibrarySession(updates: .init(), observesAccount: false)
        access.configure(container: container, session: session)
        guard !access.enabled else {
            return
        }
        access.enable()
        guard access.enabled else {
            return
        }
        report("ready")
        try await control(access, decisions: decisions, file: file)
    }

    private static func control(_ access: StallyLocalMCPAccess, decisions: Decisions, file: URL) async throws {
        for try await command in FileHandle.standardInput.bytes.lines {
            switch command {
            case "approve":
                decisions.approve = true
            case "confirm":
                decisions.confirm = true
            case "expire":
                decisions.approve = false
                let day: TimeInterval = 86_400
                decisions.date.addTimeInterval(day)
            case "revoke":
                guard let client = access.permissions.grants.first?.client else {
                    return
                }
                access.revoke(client)
                decisions.approve = false
            case "stop":
                access.disable()
                guard !StallyMCPPermissions.load(from: file).enabled else {
                    return
                }
                report("disabled")
                return
            default:
                return
            }
            report("done")
        }
    }

    private static func report(_ value: String) {
        FileHandle.standardOutput.write(Data((value + "\n").utf8))
    }
}
