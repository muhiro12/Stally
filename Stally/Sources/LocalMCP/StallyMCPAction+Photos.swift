#if os(macOS)
import AppIntents
import MCP

extension StallyMCPAction {
    static var attachPhoto: Self {
        .init(
            "attach_photo",
            AttachPhotoIntent.self,
            [.item, .file, .caption],
            .nonDestructive,
            detail: "Supply base64 image data or choose an image in Stally."
        ) { input in
            let intent = AttachPhotoIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.item = try input.item
            intent.file = try input.file(photo: true)
            intent.caption = input.arguments["caption"]?.stringValue
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var deletePhoto: Self {
        .init(
            "delete_photo",
            DeletePhotoIntent.self,
            [.photo],
            .change,
            detail: nil
        ) { input in
            let intent = DeletePhotoIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.photo = try input.photo
            try await intent.delete {
                let question = String(localized: "Delete this photo?")
                let target = StallyMCPOutput.summary(intent.photo)
                try await input.access.confirm(DeletePhotoIntent.title, details: "\(question)\n\n\(target)")
            }
            return .bool(true)
        }
    }

    static var editPhotoCaption: Self {
        .init(
            "edit_photo_caption",
            EditPhotoCaptionIntent.self,
            [.photo, .caption, .boolean("clearCaption", default: false)],
            .change,
            detail: nil
        ) { input in
            let intent = EditPhotoCaptionIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.photo = try input.photo
            intent.caption = input.arguments["caption"]?.stringValue
            intent.clearCaption = try input.boolean("clearCaption")
            _ = try await intent.perform()
            return .bool(true)
        }
    }

    static var getItemPhotos: Self {
        .init(
            "get_item_photos",
            GetItemPhotosIntent.self,
            [.item],
            .read,
            detail: nil
        ) { input in
            let intent = GetItemPhotosIntent()
            intent.container = input.container
            intent.item = try input.item
            let result = try intent.perform()
            return .array((result.value ?? []).map(StallyMCPOutput.photo))
        }
    }

    static var getPhotoFile: Self {
        .init(
            "get_photo_file",
            GetPhotoFileIntent.self,
            [.photo],
            .read,
            detail: "Return saved bytes as base64. May include location metadata."
        ) { input in
            let intent = GetPhotoFileIntent()
            intent.container = input.container
            intent.photo = try input.photo
            let result = try intent.perform()
            guard let file = result.value else {
                throw StallyMCPInput.invalid
            }
            return ["filename": .string(file.filename), "file": .string(file.data.base64EncodedString())]
        }
    }

    static var movePhoto: Self {
        .init(
            "move_photo",
            MovePhotoIntent.self,
            [.photo, .position],
            .change,
            detail: nil
        ) { input in
            let intent = MovePhotoIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.photo = try input.photo
            guard let position = input.arguments["position"]?.intValue else {
                throw StallyMCPInput.invalid
            }
            intent.position = position
            _ = try await intent.perform()
            return .bool(true)
        }
    }
}
#endif
