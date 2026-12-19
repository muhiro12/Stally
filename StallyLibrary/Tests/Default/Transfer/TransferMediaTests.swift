import Foundation
import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct TransferMediaTests {
    @Test
    func photoBytesSurvivePackageImportAndRecordsOnlyNeverEraseThem() async throws {
        let source = ModelContext(try StallyModelContainerFactory.inMemory())
        let bytes = try PhotoTestImages.largePNG()
        var draft = ItemDraft(name: "Photo")
        draft.photos = [.init(prepared: try await PhotoOperations.prepare(data: bytes), caption: "Original")]
        let item = try ItemOperations.save(draft, context: source)
        let archive = try TransferOperations.export(context: source, includingImages: true)
        let url = try await TransferFileOperations.writeTemporary(archive)
        defer { try? FileManager.default.removeItem(at: url) }
        let loaded = try await TransferFileOperations.read(url)
        try FileManager.default.removeItem(at: url)
        let store = try PersistentTestDirectory.makeStoreURL("import.store")
        let target = ModelContext(try StallyModelContainerFactory.disk(at: store))
        let review = try TransferOperations.review(loaded, context: target)
        try TransferOperations.apply(review, selection: review.defaultSelection, today: "2026-10-31", context: target)
        let restored = try ItemOperations.item(context: target, uuid: item.uuid)
        let photo = try #require(restored.photos?.first)
        #expect(photo.imageData == bytes)
        var edited = ItemOperations.draft(for: item)
        edited.photos[0].caption = "File Caption"
        try ItemOperations.save(edited, context: source)
        let data = try TransferOperations.exportRecords(context: source)
        let recordsOnly = try await TransferFileOperations.readRecords(data)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["format"] as? String == "com.muhiro12.Stally.data")
        #expect(recordsOnly.manifest.itemPhotos.allSatisfy { $0.image.path == nil })
        #expect(recordsOnly.manifest.itemPhotos.first?.image.state == .omitted)
        let changes = try TransferOperations.review(recordsOnly, context: target)
        #expect(changes.defaultSelection.isEmpty)
        try TransferOperations.apply(changes, selection: [photo.uuid], today: "2026-10-31", context: target)
        let reopened = ModelContext(try StallyModelContainerFactory.disk(at: store))
        let refreshed = try reopened.fetch(FetchDescriptor<ItemPhoto>())
        #expect(refreshed.first?.imageData == bytes)
        #expect(refreshed.first?.caption == "File Caption")
        let empty = ModelContext(try StallyModelContainerFactory.inMemory())
        let metadata = try TransferOperations.review(recordsOnly, context: empty)
        try TransferOperations.apply(
            metadata,
            selection: metadata.defaultSelection,
            today: "2026-10-31",
            context: empty
        )
        let importedPhoto = try #require(empty.fetch(FetchDescriptor<ItemPhoto>()).first)
        #expect(importedPhoto.uuid == photo.uuid && importedPhoto.imageData == nil)
    }

    @Test
    func corruptMediaAndSymlinkedRecordsAreRejectedBeforeReview() async throws {
        let context = ModelContext(try StallyModelContainerFactory.inMemory())
        var draft = ItemDraft(name: "Bounded")
        draft.photos = [.init(prepared: try await PhotoOperations.prepare(data: PhotoTestImages.imageData()))]
        try ItemOperations.save(draft, context: context)
        let archive = try TransferOperations.export(context: context, includingImages: true)
        let url = try await TransferFileOperations.writeTemporary(archive)
        defer { try? FileManager.default.removeItem(at: url) }
        let path = try #require(archive.manifest.itemPhotos.first?.image.path)
        #expect(path.hasPrefix("assets/"))
        try Data("corrupt".utf8).write(to: url.appendingPathComponent(path))
        await #expect(throws: (any Error).self) { try await TransferFileOperations.read(url) }
        try archive.imageData(path: path).write(to: url.appendingPathComponent(path))
        let records = url.appendingPathComponent("manifest.json")
        var wrongDigest = archive.manifest
        let digestLength = 64
        wrongDigest.itemPhotos[0].image.sha256 = String(repeating: "0", count: digestLength)
        try TransferCodec.encode(wrongDigest).write(to: records)
        await #expect(throws: TransferError.invalidFile) { try await TransferFileOperations.read(url) }
        try TransferCodec.encode(archive.manifest).write(to: records)
        let elsewhere = url.appendingPathComponent("original.json")
        try FileManager.default.moveItem(at: records, to: elsewhere)
        try FileManager.default.createSymbolicLink(at: records, withDestinationURL: elsewhere)
        await #expect(throws: (any Error).self) { try await TransferFileOperations.read(url) }
        let json = try TransferCodec.encode(archive.manifest)
        await #expect(throws: (any Error).self) { try await TransferFileOperations.readRecords(json) }
    }
}
