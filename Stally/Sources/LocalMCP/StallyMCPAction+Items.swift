#if os(macOS)
import AppIntents
import MCP

extension StallyMCPAction {
    static var createItem: Self {
        .init(
            "create_item",
            CreateItemIntent.self,
            [.name, .note, .link],
            .nonDestructive,
            detail: nil
        ) { input in
            let intent = CreateItemIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.name = try input.string(.name)
            intent.note = input.arguments["note"]?.stringValue
            intent.link = input.arguments["link"]?.stringValue
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.item) ?? .null
        }
    }

    static var deleteItem: Self {
        .init(
            "delete_item",
            DeleteItemIntent.self,
            [.item],
            .change,
            detail: nil
        ) { input in
            let intent = DeleteItemIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            try await intent.delete {
                let question = String(localized: "Delete this Item and its Marks, periods, and photos?")
                let target = StallyMCPOutput.summary(intent.item)
                try await input.access.confirm(DeleteItemIntent.title, details: "\(question)\n\n\(target)")
            }
            return .bool(true)
        }
    }

    static var editItem: Self {
        .init(
            "edit_item",
            EditItemIntent.self,
            [
                .item,
                .name.optional,
                .note,
                .link,
                .boolean("clearNote", default: false),
                .boolean("clearLink", default: false)
            ],
            .change,
            detail: "Omit fields to preserve them. Empty note or link clears it."
        ) { input in
            let intent = EditItemIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.name = input.arguments["name"]?.stringValue
            intent.note = input.arguments["note"]?.stringValue
            intent.link = input.arguments["link"]?.stringValue
            intent.clearNote = try input.boolean("clearNote")
            intent.clearLink = try input.boolean("clearLink")
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.item) ?? .null
        }
    }

    static var findItems: Self {
        .init(
            "find_items",
            FindItemsIntent.self,
            [.search, .scope, .boolean("favoritesOnly", default: false), .tag.optional],
            .read,
            detail: nil
        ) { input in
            let intent = FindItemsIntent()
            intent.container = input.container
            intent.text = try input.string(.search)
            guard let scope = try ItemArchiveScope(rawValue: input.string(.scope)) else {
                throw StallyMCPInput.invalid
            }
            intent.scope = scope
            intent.favoritesOnly = try input.boolean("favoritesOnly")
            intent.tag = try input.arguments["tag"].map { _ in try input.tag(.tag) }
            let result = try intent.perform()
            return .array((result.value ?? []).map(StallyMCPOutput.item))
        }
    }

    static var getItemContent: Self {
        .init(
            "get_item_content",
            GetItemContentIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetItemContentIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return result.value.map(MCP.Value.string) ?? .null
        }
    }

    static var getItemDetails: Self {
        .init(
            "get_item_details",
            GetItemDetailsIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetItemDetailsIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return result.value.map(StallyMCPOutput.item) ?? .null
        }
    }

    static var inferItem: Self {
        .init(
            "infer_item",
            InferItemIntent.self,
            [.text],
            .read,
            detail: nil
        ) { input in
            let intent = InferItemIntent()
            intent.text = try input.string(.text)
            let result = try await intent.perform()
            return result.value.map(MCP.Value.string) ?? .null
        }
    }

    static var setItemArchive: Self {
        .init(
            "set_item_archive",
            SetItemArchiveIntent.self,
            [.item, .boolean("archived")],
            .change,
            detail: nil
        ) { input in
            let intent = SetItemArchiveIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.archived = try input.boolean("archived")
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var setItemFavorite: Self {
        .init(
            "set_item_favorite",
            SetItemFavoriteIntent.self,
            [.item, .boolean("favorite")],
            .change,
            detail: nil
        ) { input in
            let intent = SetItemFavoriteIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.favorite = try input.boolean("favorite")
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var setItemRecording: Self {
        .init(
            "set_item_recording",
            SetItemRecordingIntent.self,
            [.item, .boolean("enabled")],
            .change,
            detail: nil
        ) { input in
            let intent = SetItemRecordingIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.enabled = try input.boolean("enabled")
            _ = try await intent.perform()
            return .bool(true)
        }
    }
}
#endif
