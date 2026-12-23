#if os(macOS)
import Foundation
import MCP

enum StallyMCPOutput {
    static func item(_ item: ItemEntity) -> MCP.Value {
        [
            "id": .string(item.id.uuidString), "name": .string(item.name),
            "note": item.note.map(MCP.Value.string) ?? .null, "link": item.link.map(MCP.Value.string) ?? .null,
            "favorite": .bool(item.favorite), "archived": .bool(item.archived),
            "recordingEnabled": .bool(item.recordingEnabled)
        ]
    }

    static func mark(_ mark: MarkEntity) -> MCP.Value {
        [
            "id": .string(mark.id.uuidString), "item": owner(mark.item),
            "localDateTime": .string(mark.localDateTime)
        ]
    }

    static func period(_ period: PeriodEntity) -> MCP.Value {
        [
            "id": .string(period.id.uuidString), "item": owner(period.item),
            "start": period.startLocalDate.map(MCP.Value.string) ?? .null,
            "end": period.endLocalDate.map(MCP.Value.string) ?? .null,
            "ongoing": .bool(period.isOngoing)
        ]
    }

    static func photo(_ photo: PhotoEntity) -> MCP.Value {
        [
            "id": .string(photo.id.uuidString), "item": owner(photo.item),
            "caption": photo.caption.map(MCP.Value.string) ?? .null
        ]
    }

    static func tag(_ tag: TagEntity) -> MCP.Value {
        ["id": .string(tag.id.uuidString), "name": .string(tag.name)]
    }

    static func summary(_ item: ItemEntity) -> String {
        "\(item.name)\n\(item.id)"
    }

    static func summary(_ mark: MarkEntity) -> String {
        "\(mark.item?.name ?? "")\n\(mark.localDateTime)\n\(mark.id)"
    }

    static func summary(_ period: PeriodEntity) -> String {
        "\(period.item?.name ?? "")\n\(period.summary)\n\(period.id)"
    }

    static func summary(_ photo: PhotoEntity) -> String {
        "\(photo.item?.name ?? "")\n\(photo.caption ?? "")\n\(photo.id)"
    }

    static func summary(_ tag: TagEntity) -> String {
        "\(tag.name)\n\(tag.id)"
    }

    static func encode(_ value: MCP.Value) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let text = try String(bytes: encoder.encode(value), encoding: .utf8) else {
            throw MCPError.internalError("Encoding failed.")
        }
        return text
    }

    private static func owner(_ item: ItemEntity?) -> MCP.Value {
        item.map { .string($0.id.uuidString) } ?? .null
    }
}
#endif
