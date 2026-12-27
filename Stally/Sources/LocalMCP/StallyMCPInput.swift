#if os(macOS)
import AppIntents
import AppKit
import MCP
import StallyLibrary
import SwiftData
import UniformTypeIdentifiers

struct StallyMCPInput {
    static let invalid = MCPError.invalidParams("Check the arguments and use exact UUIDs returned by Stally.")

    let container: ModelContainer
    let session: StallyLibrarySession
    let access: StallyLocalMCPAccess
    let arguments: [String: MCP.Value]
    private let context: ModelContext

    var item: ItemEntity {
        get throws { try ItemEntity(ItemOperations.item(context: context, uuid: identifier(.item))) }
    }

    var mark: MarkEntity {
        get throws { try MarkEntity(MarkOperations.mark(uuid: identifier(.mark), context: context)) }
    }

    var period: PeriodEntity {
        get throws { try PeriodEntity(PeriodOperations.period(uuid: identifier(.period), context: context)) }
    }

    var photo: PhotoEntity {
        get throws { try PhotoEntity(PhotoOperations.photo(uuid: identifier(.photo), context: context)) }
    }

    var tags: [TagEntity] {
        get throws {
            guard case .array(let values) = arguments["tags"] else {
                throw Self.invalid
            }
            return try values.map { value in
                guard case .string(let text) = value, let id = UUID(uuidString: text) else {
                    throw Self.invalid
                }
                return try TagEntity(TagOperations.tag(uuid: id, context: context))
            }
        }
    }

    init(
        container: ModelContainer,
        session: StallyLibrarySession,
        access: StallyLocalMCPAccess,
        fields: [StallyMCPField],
        arguments: [String: MCP.Value]
    ) throws {
        guard Set(arguments.keys).isSubset(of: fields.map(\.name)) else {
            throw Self.invalid
        }
        var resolved = arguments
        for field in fields {
            if let value = arguments[field.name] {
                guard field.accepts(value) else {
                    throw Self.invalid
                }
            } else if field.required {
                throw Self.invalid
            } else {
                resolved[field.name] = field.schema["default"]
            }
        }
        self.container = container
        self.session = session
        self.access = access
        self.arguments = resolved
        context = ModelContext(container)
        context.autosaveEnabled = false
    }

    func tag(_ field: StallyMCPField) throws -> TagEntity {
        try TagEntity(TagOperations.tag(uuid: identifier(field), context: context))
    }

    func string(_ field: StallyMCPField) throws -> String {
        guard case .string(let text) = arguments[field.name] else {
            throw Self.invalid
        }
        return text
    }

    func boolean(_ name: String) throws -> Bool {
        guard case .bool(let value) = arguments[name] else {
            throw Self.invalid
        }
        return value
    }

    func file(photo: Bool) throws -> IntentFile {
        if let data = arguments["file"]?.stringValue {
            guard let decoded = Data(base64Encoded: data) else {
                throw Self.invalid
            }
            return .init(data: decoded, filename: photo ? "image" : "records.json", type: photo ? .image : .json)
        }
        let writer = session.writer
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.allowedContentTypes = photo ? [.image] : [StallyExportDocument.contentType, .json]
        guard panel.runModal() == .OK, let url = panel.url else {
            throw CancellationError()
        }
        try Task.checkCancellation()
        try writer.checkCurrent()
        let documentType: UTType = url.pathExtension.lowercased() == "json" ? .json : StallyExportDocument.contentType
        let type: UTType = photo ? .image : documentType
        return .init(fileURL: url, filename: url.lastPathComponent, type: type)
    }

    private func identifier(_ field: StallyMCPField) throws -> UUID {
        guard let identifier = try UUID(uuidString: string(field)) else {
            throw Self.invalid
        }
        return identifier
    }
}
#endif
