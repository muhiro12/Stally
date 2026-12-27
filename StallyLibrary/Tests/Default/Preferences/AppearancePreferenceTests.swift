import Foundation
import MHPlatformCore
import StallyLibrary
import Testing

struct AppearancePreferenceTests {
    @Test
    func simpleAppearanceIsOptInAndReadsTheSavedChoice() throws {
        let preference = MHPreferenceDescriptors().stallySimpleAppearance
        #if DEBUG
        let suite = "group.com.muhiro12.Stally.Debug"
        #else
        let suite = "group.com.muhiro12.Stally"
        #endif
        #expect(preference.defaultSelection == .suite(suite))
        #expect(MHPreferenceDescriptors().stallyICloudEnabled.defaultSelection == .suite(suite))
        #expect(MHPreferenceDescriptors().stallySubscriptionActive.defaultSelection == .suite(suite))

        let suiteName = "AppearancePreferenceTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }
        let store = MHPreferenceStore(userDefaults: defaults)
        #expect(!store.bool(for: preference))
        defaults.set(true, forKey: "stally.appearance.simple")
        #expect(store.bool(for: preference))
        store.set(false, for: preference)
        #expect(defaults.object(forKey: "stally.appearance.simple") as? Bool == false)
    }
}
