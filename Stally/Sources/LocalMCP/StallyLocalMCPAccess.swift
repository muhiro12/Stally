#if os(macOS)
import AppKit
import MCP
import Observation
import StallyLibrary
import SwiftData
import System

/// Every connection uses the open app's services. Only one tool may run at a time.
@MainActor
@Observable
final class StallyLocalMCPAccess {
    enum Prompt {
        case client(StallyMCPClient)
        case confirm(String, String)
    }

    enum Decision {
        case deny
        case allow
        case allowFor24Hours
    }

    static let warning = LocalizedStringResource(
        """
        Approved clients can read and export your entire library, including photos and location metadata, \
        and change records. Stally asks before deleting records or merging tags.
        """,
        table: "MCP"
    )

    static let shared = StallyLocalMCPAccess(
        file: StallyMCPPermissions.file,
        now: { .now },
        ask: requestApproval,
        activateLibrary: showLibrary
    )

    let activateLibrary: @MainActor () throws -> Void
    private let ownership = StallyMCPSocket.acquireOwnership()
    private(set) var failed = false
    private(set) var permissions: StallyMCPPermissions

    private let file: URL
    private let now: () -> Date
    private let ask: @MainActor (Prompt) async -> Decision
    private var container: ModelContainer?
    private var session: StallyLibrarySession?
    private var listener: DispatchSourceRead?
    private var sessions = [Int32: StallyMCPClient]()
    private var declined = Set<Int32>()
    private var operation: Task<String, Error>?
    private var activeSocket: Int32?

    var available: Bool {
        ownership != nil && container != nil
    }

    var enabled: Bool {
        listener != nil
    }

    init(
        file: URL,
        now: @escaping () -> Date,
        ask: @escaping @MainActor (Prompt) async -> Decision,
        activateLibrary: @escaping @MainActor () throws -> Void
    ) {
        self.file = file
        self.now = now
        self.ask = ask
        self.activateLibrary = activateLibrary
        permissions = .init()
        if ownership != nil {
            permissions = .load(from: file)
        } else {
            failed = true
        }
    }

    func configure(container: ModelContainer, session: StallyLibrarySession) {
        self.container = container
        self.session = session
        if permissions.enabled {
            enable()
        }
    }

    func enable() {
        guard !enabled, available else {
            return
        }
        do {
            let socket = try StallyMCPSocket.listenForClients()
            let source = DispatchSource.makeReadSource(fileDescriptor: socket, queue: .main)
            source.setEventHandler { [weak self] in
                self?.acceptClient(socket)
            }
            source.setCancelHandler {
                close(socket)
            }
            listener = source
            source.activate()
            var updated = permissions
            updated.enabled = true
            try update(updated)
        } catch {
            listener?.cancel()
            listener = nil
            failed = true
        }
    }

    func disable() {
        guard available else {
            return
        }
        listener?.cancel()
        listener = nil
        for socket in Array(sessions.keys) {
            disconnect(socket)
        }
        reducePermissions(to: .init())
    }

    func revoke(_ client: StallyMCPClient) {
        guard available else {
            return
        }
        for (socket, connected) in sessions where connected == client {
            disconnect(socket)
        }
        var updated = permissions
        updated.grants.removeAll { $0.client == client }
        reducePermissions(to: updated)
    }

    private func reducePermissions(to updated: StallyMCPPermissions) {
        permissions = updated
        do {
            try updated.save(to: file)
            failed = false
        } catch {
            // If an atomic replacement failed, discard the stale grants when possible.
            unlink(file.path)
            failed = true
        }
    }

    private func update(_ updated: StallyMCPPermissions) throws {
        try updated.save(to: file)
        permissions = updated
        failed = false
    }

    private func disconnect(_ socket: Int32) {
        sessions[socket] = nil
        if activeSocket == socket {
            operation?.cancel()
        }
        shutdown(socket, SHUT_RDWR)
    }

    private func acceptClient(_ listenerSocket: Int32) {
        let socket = accept(listenerSocket, nil, nil)
        guard socket >= 0 else {
            return
        }
        guard enabled, let client = StallyMCPClient.identify(socket) else {
            close(socket)
            return
        }
        sessions[socket] = client
        Task {
            await serve(socket)
        }
    }

    private func serve(_ socket: Int32) async {
        defer {
            declined.remove(socket)
            sessions[socket] = nil
            close(socket)
        }
        let server = Server(name: "stally", version: "1.0.0")
        for action in StallyMCPAction.catalog {
            await server.addTool(action.tool) { [weak self] arguments, _ in
                guard let self else {
                    throw CancellationError()
                }
                return try await .text(call(action, arguments: arguments, socket: socket))
            }
        }
        do {
            let transport = StdioTransport(input: .init(rawValue: socket), output: .init(rawValue: socket))
            try await server.start(transport: transport)
            try await server.waitUntilFinished()
            await server.stop()
        } catch {
            await server.stop()
        }
    }

    private func authorize(_ socket: Int32) async throws {
        guard !declined.contains(socket), let client = sessions[socket],
              client == StallyMCPClient.identify(socket) else {
            throw CancellationError()
        }
        let requestDate = now()
        guard !permissions.grants.contains(where: { $0.client == client && $0.isActive(at: requestDate) }) else {
            return
        }
        let decision = await ask(.client(client))
        guard decision != .deny else {
            declined.insert(socket)
            throw CancellationError()
        }
        guard sessions[socket] == client, StallyMCPClient.identify(socket) == client else {
            throw CancellationError()
        }
        try Task.checkCancellation()
        var updated = permissions
        let day: TimeInterval = 86_400
        let expiresAt = decision == .allowFor24Hours ? now().addingTimeInterval(day) : nil
        updated.grants.removeAll { $0.client == client }
        updated.grants.append(.init(client: client, expiresAt: expiresAt))
        do {
            try update(updated)
        } catch {
            failed = true
            throw error
        }
    }
}

private extension StallyLocalMCPAccess {
    func call(
        _ action: StallyMCPAction,
        arguments: [String: MCP.Value],
        socket: Int32
    ) async throws -> String {
        try Task.checkCancellation()
        guard let container, let session, sessions[socket] != nil else {
            throw MCPError.invalidRequest("Connection closed.")
        }
        guard operation == nil else {
            throw MCPError.invalidRequest("Wait for the current request to finish.")
        }
        let writer = session.writer
        let task = Task {
            try Task.checkCancellation()
            try await authorize(socket)
            try Task.checkCancellation()
            try writer.checkCurrent()
            let input = try StallyMCPInput(
                container: container,
                session: session,
                access: self,
                fields: action.fields,
                arguments: arguments
            )
            let result = try await action.execute(input)
            try Task.checkCancellation()
            try writer.checkCurrent()
            return try StallyMCPOutput.encode(result)
        }
        activeSocket = socket
        operation = task
        defer {
            operation = nil
            activeSocket = nil
        }
        do {
            return try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                task.cancel()
            }
        } catch let error as MCPError {
            throw error
        } catch let error as TransferError {
            throw MCPError.invalidParams(error.localizedDescription)
        } catch is CancellationError {
            throw MCPError.invalidRequest("Access expired or the request was declined.")
        } catch {
            throw MCPError.internalError("Stally could not complete the operation. Check before retrying.")
        }
    }
}

private extension StallyLocalMCPAccess {
    static func showLibrary() throws {
        guard let window = NSApp.windows.first(where: { window in
            window.canBecomeMain && window.isVisible && !window.isMiniaturized && !(window is NSPanel)
        }), window.attachedSheet == nil else {
            throw MCPError.invalidRequest("Open the Stally library and close any sheets before retrying.")
        }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    static func requestApproval(_ prompt: Prompt) -> Decision {
        NSApp.activate()
        let alert = NSAlert()
        switch prompt {
        case .client(let client):
            let explanation = String(localized: Self.warning)
            let team = String(localized: "Team ID", table: "MCP")
            alert.messageText = String(localized: "Allow this MCP client?", table: "MCP")
            alert.informativeText = "\(client.identifier)\n\(team)  \(client.team)\n\n\(explanation)"
            alert.addButton(withTitle: String(localized: "Don’t Allow", table: "MCP"))
            alert.addButton(withTitle: String(localized: "Allow for 24 Hours", table: "MCP"))
            alert.addButton(withTitle: String(localized: "Always Allow", table: "MCP"))
            switch present(alert) {
            case .alertSecondButtonReturn:
                return .allowFor24Hours
            case .alertThirdButtonReturn:
                return .allow
            default:
                return .deny
            }
        case let .confirm(title, details):
            alert.messageText = title
            alert.informativeText = details
            alert.addButton(withTitle: String(localized: "Cancel"))
            alert.addButton(withTitle: String(localized: "Allow", table: "MCP"))
            return present(alert) == .alertSecondButtonReturn ? .allow : .deny
        }
    }

    private static func present(_ alert: NSAlert) -> NSApplication.ModalResponse {
        // AppKit can otherwise focus the last button, including Always Allow.
        alert.window.initialFirstResponder = alert.buttons.first
        return alert.runModal()
    }
}

extension StallyLocalMCPAccess {
    func confirm(_ title: LocalizedStringResource, details: String) async throws {
        try Task.checkCancellation()
        guard await ask(.confirm(String(localized: title), details)) == .allow else {
            throw CancellationError()
        }
        try Task.checkCancellation()
    }
}
#endif
