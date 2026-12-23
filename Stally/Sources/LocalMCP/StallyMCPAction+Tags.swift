#if os(macOS)
import AppIntents
import MCP

extension StallyMCPAction {
    static var assignTags: Self {
        .init(
            "assign_tags",
            AssignTagsIntent.self,
            [.item, .tags],
            .change,
            detail: nil
        ) { input in
            let intent = AssignTagsIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.tags = try input.tags
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var consolidateTags: Self {
        .init(
            "consolidate_tags",
            ConsolidateTagsIntent.self,
            [.source, .survivor],
            .change,
            detail: "Merge source into survivor after confirmation. Delete source."
        ) { input in
            let intent = ConsolidateTagsIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.source = try input.tag(.source)
            intent.survivor = try input.tag(.survivor)
            try await intent.consolidate { source, survivor, count in
                let question = String(localized: "Consolidate \(source) into \(survivor)? \(count) Items.")
                let ids = "\(intent.source.id) → \(intent.survivor.id)"
                try await input.access.confirm(ConsolidateTagsIntent.title, details: "\(question)\n\n\(ids)")
            }
            return .bool(true)
        }
    }

    static var createTag: Self {
        .init(
            "create_tag",
            CreateTagIntent.self,
            [.name],
            .nonDestructive,
            detail: nil
        ) { input in
            let intent = CreateTagIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.name = try input.string(.name)
            let result = try await intent.perform()
            return result.value.map(StallyMCPOutput.tag) ?? .null
        }
    }

    static var deleteTag: Self {
        .init(
            "delete_tag",
            DeleteTagIntent.self,
            [.tag],
            .change,
            detail: nil
        ) { input in
            let intent = DeleteTagIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.tag = try input.tag(.tag)
            try await intent.delete {
                let question = String(localized: "Delete this Tag and remove it from all Items?")
                let target = StallyMCPOutput.summary(intent.tag)
                try await input.access.confirm(DeleteTagIntent.title, details: "\(question)\n\n\(target)")
            }
            return .bool(true)
        }
    }

    static var getItemTags: Self {
        .init(
            "get_item_tags",
            GetItemTagsIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetItemTagsIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return .array((result.value ?? []).map(StallyMCPOutput.tag))
        }
    }

    static var renameTag: Self {
        .init(
            "rename_tag",
            RenameTagIntent.self,
            [.tag, .name],
            .change,
            detail: nil
        ) { input in
            let intent = RenameTagIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.tag = try input.tag(.tag)
            intent.name = try input.string(.name)
            _ = try await intent.perform()
            return .bool(true)
        }
    }
}
#endif
