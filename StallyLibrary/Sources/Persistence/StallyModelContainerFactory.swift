import Foundation
import SwiftData

/// The app and its extensions share one store per build configuration.
public enum StallyModelContainerFactory {
    #if DEBUG
    /// The development app family shares a local-only group.
    public static let appGroupIdentifier = "group.com.muhiro12.Stally.Debug"
    #else
    /// The production app family shares the same group with or without sync.
    public static let appGroupIdentifier = "group.com.muhiro12.Stally"
    #endif

    /// Existing iCloud identity; this declaration makes no production-schema assumption.
    public static let cloudKitContainerIdentifier = "iCloud.com.muhiro12.Stally"

    /// The complete five-model schema used by every new container.
    public static var schema: Schema { .init(versionedSchema: StallySchema.self) }

    /// Opens the same shared store with the selected mirroring policy; errors never select another store.
    public static func persistent(isCloudSyncEnabled: Bool) throws -> ModelContainer {
        let configuration = try sharedConfiguration(isCloudSyncEnabled: isCloudSyncEnabled)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func sharedConfiguration(isCloudSyncEnabled: Bool) throws -> ModelConfiguration {
        #if DEBUG
        let database = ModelConfiguration.CloudKitDatabase.none
        #else
        let database: ModelConfiguration.CloudKitDatabase = isCloudSyncEnabled
            ? .private(cloudKitContainerIdentifier) : .none
        #endif
        let configuration = ModelConfiguration(schema: schema, cloudKitDatabase: database)
        guard configuration.groupAppContainerIdentifier == appGroupIdentifier else {
            throw StallyPersistenceError.appGroupUnavailable
        }
        return configuration
    }

    /// Explicit disk entry point for isolated verification. CloudKit is off unless requested.
    public static func disk(
        at url: URL,
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase = .none
    ) throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            configurations: [
                ModelConfiguration("Stally", schema: schema, url: url, cloudKitDatabase: cloudKitDatabase)
            ]
        )
    }

    /// Ephemeral storage is available only through an explicit test or preview call.
    public static func inMemory() throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            configurations: [
                ModelConfiguration(
                    "StallyPreview",
                    schema: schema,
                    isStoredInMemoryOnly: true,
                    groupContainer: .none,
                    cloudKitDatabase: .none
                )
            ]
        )
    }
}
