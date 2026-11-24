import Foundation
import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct PhotoPersistenceTests {
    @Test
    func largePhotosSurviveDraftSavesReopenAndUnrelatedDeletion() async throws {
        let directory = PersistentTestDirectory.makeURL()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appending(path: "photos.store")
        let firstBytes = try PhotoTestImages.largePNG()
        let secondBytes = try PhotoTestImages.largePNG()
        let first = try await PhotoOperations.prepare(data: firstBytes)
        let second = try await PhotoOperations.prepare(data: secondBytes)
        let expectedThumbnail = try #require(second.thumbnailData)
        let identifiers = try autoreleasepool {
            let context = ModelContext(try StallyModelContainerFactory.disk(at: url))
            var creation = ItemDraft(name: "First")
            creation.photos = [.init(prepared: first)]
            let removed = try ItemOperations.save(creation, context: context)
            let existing = try ItemOperations.create(context: context, name: "Second")
            var attachment = ItemOperations.draft(for: existing)
            attachment.photos = [.init(prepared: second)]
            let retained = try ItemOperations.save(attachment, context: context)
            #expect(try #require(removed.photos?.first).imageData == firstBytes)
            #expect(try #require(retained.photos?.first).imageData == secondBytes)
            return (removed.uuid, retained.uuid)
        }
        try autoreleasepool {
            let context = ModelContext(try StallyModelContainerFactory.disk(at: url))
            let removed = try ItemOperations.item(context: context, uuid: identifiers.0)
            let retained = try ItemOperations.item(context: context, uuid: identifiers.1)
            #expect(try #require(removed.photos?.first).imageData == firstBytes)
            #expect(try #require(retained.photos?.first).imageData == secondBytes)
            try ItemOperations.delete(removed, context: context)
        }
        let context = ModelContext(try StallyModelContainerFactory.disk(at: url))
        let retained = try ItemOperations.item(context: context, uuid: identifiers.1)
        let photo = try #require(retained.photos?.first)
        #expect(try context.fetchCount(FetchDescriptor<ItemPhoto>()) == 1)
        #expect(photo.imageData == secondBytes)
        #expect(photo.thumbnailData == expectedThumbnail)
    }
}
