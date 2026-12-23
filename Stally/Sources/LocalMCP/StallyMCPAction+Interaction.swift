#if os(macOS)
import AppIntents
import Foundation
import MCP

extension StallyMCPAction {
    static let transferNotice = String(
        localized: """
        For import into Stally, use the file promptly after export. \
        Future versions may not support older files.
        """
    )

    static var exportLibrary: Self {
        .init(
            "export_library",
            ExportLibraryIntent.self,
            [.boolean("includingImages", default: true)],
            .change,
            detail: "Save a .stally package. Photos can include location data. " + transferNotice
        ) { input in
            try await input.saveLibrary()
            return .bool(true)
        }
    }

    static var exportRecords: Self {
        .init(
            "export_records",
            ExportRecordsIntent.self,
            [],
            .read,
            detail: "Return records as JSON without images. " + transferNotice
        ) { input in
            try await input.records()
        }
    }

    static var openItem: Self {
        .init(
            "open_item",
            OpenItemIntent.self,
            [.item],
            .nonDestructive,
            detail: nil
        ) { input in
            let item = try input.item
            try input.access.activateLibrary()
            guard input.session.itemToOpen == nil else {
                throw MCPError.invalidRequest("Finish opening the current item first.")
            }
            input.session.itemToOpen = item.id
            return .bool(true)
        }
    }

    static var openItemLink: Self {
        .init(
            "open_item_link",
            OpenItemLinkIntent.self,
            [.item],
            .nonDestructive,
            detail: "Ask before opening the saved external URL."
        ) { input in
            try await input.openLink()
            return .bool(true)
        }
    }

    static var reviewImport: Self {
        .init(
            "review_import",
            ReviewImportIntent.self,
            [.file],
            .nonDestructive,
            detail: "Review base64 records JSON or choose a package in Stally. Does not apply changes."
        ) { input in
            let intent = ReviewImportIntent()
            intent.container = input.container
            intent.librarySession = input.session
            intent.file = try input.file(photo: false)
            try await intent.review(beforePresentation: input.access.activateLibrary)
            return .string("Review the file in Stally. Nothing has been imported yet.")
        }
    }
}
#endif
