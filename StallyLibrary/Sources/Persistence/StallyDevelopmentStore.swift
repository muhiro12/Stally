#if DEBUG
import Foundation
import SwiftData

/// Only the Debug app seeds its local App Group store.
@preconcurrency
@MainActor
public enum StallyDevelopmentStore {
    /// An existing empty store, including one created with seeding off, stays empty.
    public static func open(automaticallySeed: Bool = true) throws -> ModelContainer {
        let configuration = try StallyModelContainerFactory.sharedConfiguration(isCloudSyncEnabled: false)
        return try open(configuration: configuration, automaticallySeed: automaticallySeed)
    }

    static func open(configuration: ModelConfiguration, automaticallySeed: Bool) throws -> ModelContainer {
        let isNew = !FileManager.default.fileExists(atPath: configuration.url.path)
        let container = try ModelContainer(for: StallyModelContainerFactory.schema, configurations: [configuration])
        container.mainContext.autosaveEnabled = false
        if isNew, automaticallySeed {
            try StallyDevelopmentSeed.insert(in: container.mainContext)
        }
        return container
    }

    /// Fresh isolated data for Previews and behavior tests, using the same representative graph.
    public static func preview(backpackPhotoData: Data? = nil) throws -> ModelContainer {
        let container = try StallyModelContainerFactory.inMemory()
        container.mainContext.autosaveEnabled = false
        try StallyDevelopmentSeed.insert(
            in: container.mainContext, locale: .current, backpackPhoto: backpackPhotoData.map(PhotoProcessor.prepare)
        )
        return container
    }
}
#endif
