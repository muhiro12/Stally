#if DEBUG
import Foundation

/// Local development preferences, never read by Release startup.
public enum StallyDevelopmentPreferences {
    /// Whether a newly created local development directory receives representative records.
    public static let automaticallySeedRecordsKey = "development.automaticallySeedRecords"

    /// Registration supplies defaults without replacing saved choices or launch overrides.
    public static func register(in defaults: UserDefaults = .standard) {
        defaults.register(defaults: [automaticallySeedRecordsKey: true])
    }
}
#endif
