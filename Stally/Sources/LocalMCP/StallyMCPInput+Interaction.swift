#if os(macOS)
import AppKit
import MCP
import StallyLibrary
import SwiftData

extension StallyMCPInput {
    func openLink() async throws {
        let record = try item
        guard let text = record.link, let url = URL(string: text) else {
            throw Self.invalid
        }
        let writer = session.writer
        try await access.confirm(OpenItemLinkIntent.title, details: "\(record.name)\n\(url.absoluteString)")
        try writer.checkCurrent()
        guard try item.link == text, NSWorkspace.shared.open(url) else {
            throw Self.invalid
        }
    }

    func saveLibrary() async throws {
        let writer = session.writer
        let archive = try await TransferOperations.prepareExport(
            context: ModelContext(container),
            includingImages: boolean("includingImages")
        )
        try Task.checkCancellation()
        try writer.checkCurrent()
        NSApp.activate()
        let panel = NSSavePanel()
        panel.message = StallyMCPAction.transferNotice
        panel.allowedContentTypes = [StallyExportDocument.contentType]
        panel.nameFieldStringValue = archive.suggestedFilename + ".stally"
        guard panel.runModal() == .OK, let url = panel.url else {
            throw CancellationError()
        }
        try Task.checkCancellation()
        try writer.checkCurrent()
        try await TransferFileOperations.write(archive, to: url)
    }

    func records() async throws -> MCP.Value {
        let archive = try await TransferOperations.prepareExport(
            context: ModelContext(container),
            includingImages: false
        )
        let file = try await TransferFileOperations.writeTemporaryRecords(archive)
        defer { try? FileManager.default.removeItem(at: file) }
        return try JSONDecoder().decode(MCP.Value.self, from: Data(contentsOf: file))
    }
}
#endif
