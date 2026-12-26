#if DEBUG
import Foundation
import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct DevelopmentStoreTests {
    @Test(arguments: [
        ("en", "Everyday backpack", "Everyday"),
        ("es", "Mochila de diario", "Día a día"),
        ("fr", "Sac à dos du quotidien", "Quotidien"),
        ("ja", "いつものリュック", "日常"),
        ("zh-Hans", "日常背包", "日常")
    ])
    func localizedRecordsSurviveReopening(_ language: String, _ sampleName: String, _ sampleTag: String) throws {
        let directory = PersistentTestDirectory.makeURL()
        let saved = try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            try StallyDevelopmentSeed.insert(
                in: container.mainContext, locale: .init(identifier: language), backpackPhoto: nil
            )
            let items = try ItemOperations.items(context: container.mainContext)
            let tags = try container.mainContext.fetch(FetchDescriptor<StallyLibrary.Tag>())
            #expect(items.contains { $0.name == sampleName })
            #expect(tags.contains { $0.name == sampleTag })
            return (items: items.map { ($0.uuid, $0.name, $0.note) },
                    tags: Dictionary(uniqueKeysWithValues: tags.map { ($0.uuid, $0.name) }))
        }
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let items = try ItemOperations.items(context: container.mainContext)
            #expect(items.count == saved.items.count)
            for (uuid, name, note) in saved.items {
                let item = try #require(items.first { $0.uuid == uuid })
                #expect(item.name == name && item.note == note)
            }
            let tags = try container.mainContext.fetch(FetchDescriptor<StallyLibrary.Tag>())
            #expect(Dictionary(uniqueKeysWithValues: tags.map { ($0.uuid, $0.name) }) == saved.tags)
        }
    }

    @Test
    func newStoreInExistingDirectorySeedsOnceAndSurvivesReopen() throws {
        let directory = PersistentTestDirectory.makeURL()
        let identities = try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let context = container.mainContext
            #expect(!context.autosaveEnabled)
            #expect(container.configurations.allSatisfy { $0.cloudKitContainerIdentifier == nil })
            let items = try ItemOperations.items(context: context)
            #expect(items.count == 5)
            #expect(try context.fetchCount(FetchDescriptor<ItemMark>()) == 5)
            #expect(try context.fetchCount(FetchDescriptor<ItemPeriod>()) == 5)
            #expect(try context.fetchCount(FetchDescriptor<StallyLibrary.Tag>()) == 3)
            #expect(try context.fetchCount(FetchDescriptor<ItemPhoto>()) == 0)
            return Set(items.map(\.uuid))
        }
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let context = ModelContext(container)
            let items = try ItemOperations.items(context: context)
            #expect(Set(items.map(\.uuid)) == identities)
            let bag = try #require(items.first { $0.isFavorite && !$0.isArchived })
            #expect(Set((bag.marks ?? []).map(\.localDateTime)) == ["2026-10-27", "2026-10-27T09:30"])
            let ended = try #require(bag.periods?.first { !$0.isOngoing })
            #expect(ended.startLocalDate == "2024" && ended.endLocalDate == "2025-10")
            #expect(bag.periods?.first(where: \.isOngoing)?.startLocalDate == "2026-02-01")
            let archivedItem = items.first(where: \.isArchived)
            let studio = try #require(archivedItem)
            #expect(studio.isFavorite && !studio.isMarkRecordingEnabled && studio.marks?.count == 1)
            let tags = try context.fetch(FetchDescriptor<StallyLibrary.Tag>())
            let everydayName = try #require(bag.tags?.first?.name)
            let sameNames = tags.filter { $0.name == everydayName }
            #expect(sameNames.count == 2 && Set(sameNames.map(\.uuid)).count == 2)
        }
    }

    @Test
    func editsAndDeliberateDeletionNeverTriggerReseeding() throws {
        let directory = PersistentTestDirectory.makeURL()
        let identity = try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let context = ModelContext(container)
            let item = try #require(ItemOperations.items(context: context).first)
            try ItemOperations.update(item, name: "My edited record", note: "Keep this", context: context)
            return item.uuid
        }
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            let context = ModelContext(container)
            let editedItem = try ItemOperations.item(context: context, uuid: identity)
            #expect(editedItem.name == "My edited record" && editedItem.note == "Keep this")
            for item in try ItemOperations.items(context: context) {
                try ItemOperations.delete(item, context: context)
            }
            for tag in try context.fetch(FetchDescriptor<StallyLibrary.Tag>()) {
                try TagOperations.delete(tag, context: context)
            }
        }
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let context = ModelContext(container)
            #expect(try ItemOperations.items(context: context).isEmpty)
            #expect(try context.fetchCount(FetchDescriptor<ItemMark>()) == 0)
            #expect(try context.fetchCount(FetchDescriptor<ItemPeriod>()) == 0)
            #expect(try context.fetchCount(FetchDescriptor<StallyLibrary.Tag>()) == 0)
        }
    }

    @Test
    func initialOptOutRemainsEmptyWhenReenabled() throws {
        let directory = PersistentTestDirectory.makeURL()
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            let context = ModelContext(container)
            #expect(try ItemOperations.items(context: context).isEmpty)
        }
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let context = ModelContext(container)
            #expect(try ItemOperations.items(context: context).isEmpty)
        }
    }

    @Test
    func unentitledTestHostCannotFallBackToItsSandbox() {
        #expect(throws: StallyPersistenceError.appGroupUnavailable) {
            try StallyModelContainerFactory.sharedConfiguration(isCloudSyncEnabled: false)
        }
    }

    @Test
    func unreadableStoreIsRetainedWithoutFallback() throws {
        let directory = PersistentTestDirectory.makeURL()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appending(path: "default.store")
        let bytes = Data("Not a SQLite store; preserve for diagnosis".utf8)
        try bytes.write(to: url)
        #expect(throws: (any Error).self) {
            try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
        }
        #expect(try Data(contentsOf: url) == bytes)
    }

    @Test
    func previewsOwnIndependentEditableGraphs() throws {
        let first = try StallyDevelopmentStore.preview()
        let second = try StallyDevelopmentStore.preview(backpackPhotoData: PhotoTestImages.imageData())
        #expect(try first.mainContext.fetchCount(FetchDescriptor<ItemPhoto>()) == 0)
        let photos = try second.mainContext.fetch(FetchDescriptor<ItemPhoto>())
        let photo = try #require(photos.count == 1 ? photos.first : nil)
        #expect(photo.imageData != nil)
        #expect(photo.thumbnailData != nil)
        #expect(photo.item?.isFavorite == true)
        #expect(photo.item?.isArchived == false)
        let isInMemory = first.configurations.allSatisfy(\.isStoredInMemoryOnly)
        #expect(isInMemory)
        #expect(first.configurations.allSatisfy { $0.cloudKitContainerIdentifier == nil })
        for item in try ItemOperations.items(context: first.mainContext) {
            try ItemOperations.delete(item, context: first.mainContext)
        }
        #expect(try ItemOperations.items(context: second.mainContext).count == 5)
        let items = try ItemOperations.items(context: second.mainContext)
        let recordingItem = items.first(where: \.isMarkRecordingEnabled)
        let item = try #require(recordingItem)
        try MarkOperations.add(to: item, localDateTime: "2026-10-28", context: second.mainContext)
        #expect(try second.mainContext.fetchCount(FetchDescriptor<ItemMark>()) == 6)
    }
}

extension StallyDevelopmentStore {
    static func open(in directory: URL, automaticallySeed: Bool) throws -> ModelContainer {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let configuration = ModelConfiguration(
            schema: StallyModelContainerFactory.schema,
            url: directory.appending(path: "default.store"),
            cloudKitDatabase: .none
        )
        return try open(configuration: configuration, automaticallySeed: automaticallySeed)
    }
}
#endif
