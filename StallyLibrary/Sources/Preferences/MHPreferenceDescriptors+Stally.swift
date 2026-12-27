import MHPlatformCore

public extension MHUserDefaultsSelection {
    /// Shared settings follow the same App Group as the library.
    static var stally: Self {
        .suite(StallyModelContainerFactory.appGroupIdentifier)
    }
}

public extension MHPreferenceDescriptors {
    /// Prefer native list grouping and simpler form spacing on this device.
    var stallySimpleAppearance: MHBoolPreferenceDescriptor {
        .init(
            storageKey: "stally.appearance.simple",
            defaultSelection: .stally,
            default: false
        )
    }

    /// The person's sync choice, retained across subscription lapses.
    var stallyICloudEnabled: MHBoolPreferenceDescriptor {
        .init(
            storageKey: "stally.sync.iCloudEnabled",
            defaultSelection: .stally,
            default: false
        )
    }

    /// Last resolved entitlement used at startup while verification is pending.
    var stallySubscriptionActive: MHBoolPreferenceDescriptor {
        .init(
            storageKey: "stally.subscription.isActive",
            defaultSelection: .stally,
            default: false
        )
    }
}
