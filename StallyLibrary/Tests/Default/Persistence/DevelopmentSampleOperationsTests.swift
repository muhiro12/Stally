#if DEBUG
import Foundation
import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct DevelopmentSampleOperationsTests {
    @Test
    func manualInsertionAfterInitialOptOutSurvivesReopenAndRejectsDuplicates() throws {
        let directory = PersistentTestDirectory.makeURL()
        let identities = try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            let context = container.mainContext
            try DevelopmentSampleOperations.insert(in: container)
            let snapshot = try DiagnosticsOperations.snapshot(context: context)
            #expect(snapshot.items == 5 && snapshot.marks == 5 && snapshot.periods == 5)
            #expect(snapshot.tags == 3 && snapshot.photos == 0 && !context.hasChanges)
            #expect(throws: DevelopmentSampleOperations.InsertionError.containsRecords) {
                try DevelopmentSampleOperations.insert(in: container)
            }
            return Set(try ItemOperations.items(context: context).map(\.uuid))
        }
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            #expect(Set(try ItemOperations.items(context: container.mainContext).map(\.uuid)) == identities)
        }
    }

    @Test
    func manualInsertionAfterDeliberateDeletionNeedsNoRestart() throws {
        let directory = PersistentTestDirectory.makeURL()
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: true)
            let context = container.mainContext
            let oldIdentities = Set(try ItemOperations.items(context: context).map(\.uuid))
            for item in try ItemOperations.items(context: context) {
                try ItemOperations.delete(item, context: context)
            }
            for tag in try context.fetch(FetchDescriptor<StallyLibrary.Tag>()) {
                try TagOperations.delete(tag, context: context)
            }
            try DevelopmentSampleOperations.insert(in: container)
            let newIdentities = Set(try ItemOperations.items(context: context).map(\.uuid))
            #expect(newIdentities.count == 5 && oldIdentities.isDisjoint(with: newIdentities))
        }
    }

    @Test
    func pendingEditsArePreserved() throws {
        let directory = PersistentTestDirectory.makeURL()
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            let context = container.mainContext
            let item = Item(name: "Unsaved", note: "")
            context.insert(item)
            #expect(throws: RecordError.pendingChanges) {
                try DevelopmentSampleOperations.insert(in: container)
            }
            #expect(context.hasChanges && item.name == "Unsaved")
            let other = ModelContext(container)
            #expect(try other.fetchCount(FetchDescriptor<Item>()) == 0)
        }
    }

    @Test
    func previewIsNotAManualInsertionTarget() throws {
        let preview = try StallyModelContainerFactory.inMemory()
        #expect(throws: DevelopmentSampleOperations.InsertionError.unsupportedStore) {
            try DevelopmentSampleOperations.insert(in: preview)
        }
    }

    @Test
    func cloudConfigurationDisablesSamplesEvenWhenEmpty() {
        let snapshot = DiagnosticsOperations.Snapshot(
            items: 0,
            marks: 0,
            periods: 0,
            photos: 0,
            tags: 0,
            hasPendingChanges: false,
            isInMemory: false,
            storeLocations: [],
            cloudKitContainers: ["iCloud.example"]
        )
        let issue = DevelopmentSampleOperations.insertionIssue(for: snapshot)
        #expect(issue as? DevelopmentSampleOperations.InsertionError == .unsupportedStore)
    }

    @Test
    func insertionRechecksRecordsAfterDiagnosticsRefresh() throws {
        let directory = PersistentTestDirectory.makeURL()
        let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
        let snapshot = try DiagnosticsOperations.snapshot(context: container.mainContext)
        #expect(DevelopmentSampleOperations.insertionIssue(for: snapshot) == nil)

        let writer = ModelContext(container)
        _ = try ItemOperations.create(context: writer, name: "Added elsewhere")
        #expect(throws: DevelopmentSampleOperations.InsertionError.containsRecords) {
            try DevelopmentSampleOperations.insert(in: container)
        }
        let refreshed = try DiagnosticsOperations.snapshot(context: container.mainContext)
        #expect(refreshed.items == 1)
        #expect(DevelopmentSampleOperations.insertionIssue(for: refreshed) != nil)
    }

    @Test(arguments: ["item", "mark", "period", "photo", "tag"])
    func anyExistingRecordPreventsInsertion(_ kind: String) throws {
        let directory = PersistentTestDirectory.makeURL()
        try autoreleasepool {
            let container = try StallyDevelopmentStore.open(in: directory, automaticallySeed: false)
            let context = container.mainContext
            let item = Item(name: "Existing", note: "")
            switch kind {
            case "item":
                context.insert(item)
            case "mark":
                let mark = ItemMark(item: item, localDateTime: "2026-10-28")
                mark.item = nil
                context.insert(mark)
            case "period":
                let period = ItemPeriod(item: item, startLocalDate: nil, endLocalDate: nil, isOngoing: true)
                period.item = nil
                context.insert(period)
            case "photo":
                let photo = ItemPhoto(item: item, imageData: Data(), thumbnailData: nil, caption: "", sortOrder: 0)
                photo.item = nil
                context.insert(photo)
            default:
                context.insert(StallyLibrary.Tag(name: "Existing"))
            }
            try context.save()
            #expect(throws: DevelopmentSampleOperations.InsertionError.containsRecords) {
                try DevelopmentSampleOperations.insert(in: container)
            }
            #expect(!context.hasChanges)
            let counts = try DiagnosticsOperations.snapshot(context: context)
            #expect(counts.items + counts.marks + counts.periods + counts.photos + counts.tags == 1)
        }
    }
}
#endif
