#if os(macOS)
import Foundation

/// Store local approvals outside the shared defaults and the library.
struct StallyMCPPermissions: Codable {
    struct Grant: Codable, Hashable {
        let client: StallyMCPClient
        let expiresAt: Date?

        func isActive(at date: Date) -> Bool {
            guard let expiresAt else {
                return true
            }
            return date < expiresAt
        }
    }

    static let file = URL.applicationSupportDirectory.appending(path: "MCP.plist")

    var enabled = false
    var grants = [Grant]()

    static func load(from file: URL) -> Self {
        guard let data = try? Data(contentsOf: file) else {
            return Self()
        }
        return (try? PropertyListDecoder().decode(Self.self, from: data)) ?? Self()
    }

    func save(to file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try PropertyListEncoder().encode(self)
        try data.write(to: file, options: .atomic)
    }
}
#endif
