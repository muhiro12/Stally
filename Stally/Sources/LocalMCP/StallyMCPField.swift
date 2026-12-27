#if os(macOS)
import MCP

struct StallyMCPField {
    static let item = identifier("item")
    static let photo = identifier("photo")
    static let mark = identifier("mark")
    static let period = identifier("period")
    static let tag = identifier("tag")
    static let source = identifier("source")
    static let survivor = identifier("survivor")
    static let tags = Self("tags", schema: [
        "type": "array", "items": ["type": "string", "format": "uuid"],
        "description": "Replace all tags. An empty array removes every assignment."
    ])
    static let name = string("name")
    static let text = string("text")
    static let search = Self("text", schema: ["type": "string", "default": ""])
    static let note = string("note").optional
    static let link = string("link").optional
    static let caption = string("caption").optional
    static let start = string("start", "YYYY, YYYY-MM or YYYY-MM-DD").optional
    static let end = string("end", "YYYY, YYYY-MM or YYYY-MM-DD").optional
    static let localDateTime = string("localDateTime", "YYYY-MM-DD or YYYY-MM-DDTHH:mm")
    static let file = string("file", "Base64 data. Omit to choose a file in Stally.").optional
    static let position = Self("position", schema: ["type": "integer", "minimum": 1])
    static let scope = Self("scope", schema: [
        "type": "string", "enum": ["library", "archived", "all"], "default": "library"
    ])
    static let continuation = Self("continuation", schema: [
        "type": "string", "enum": ["unchanged", "ongoing", "ended"], "default": "unchanged"
    ])

    let name: String
    let schema: [String: MCP.Value]
    let required: Bool

    var optional: Self {
        Self(name, schema: schema, optional: true)
    }

    private init(_ name: String, schema: [String: MCP.Value], optional: Bool = false) {
        self.name = name
        self.schema = schema
        required = !optional && schema["default"] == nil
    }

    static func boolean(_ name: String) -> Self {
        .init(name, schema: ["type": "boolean"])
    }

    static func boolean(_ name: String, default fallback: Bool) -> Self {
        .init(name, schema: ["type": "boolean", "default": .bool(fallback)])
    }

    private static func identifier(_ name: String) -> Self {
        .init(name, schema: ["type": "string", "format": "uuid", "description": "Exact UUID from this library"])
    }

    private static func string(_ name: String, _ description: String? = nil) -> Self {
        var properties: [String: MCP.Value] = ["type": "string"]
        properties["description"] = description.map(MCP.Value.string)
        return .init(name, schema: properties)
    }

    func accepts(_ value: MCP.Value) -> Bool {
        switch (schema["type"]?.stringValue, value) {
        case ("string", .string):
            schema["enum"]?.arrayValue?.contains(value) ?? true
        case ("integer", .int(let number)):
            number >= 1
        case ("boolean", .bool), ("array", .array):
            true
        default:
            false
        }
    }
}
#endif
