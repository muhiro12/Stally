import MHPlatformCore

public extension MHPreferenceDescriptors {
    /// Prefer native list grouping and simpler form spacing on this device.
    var stallySimpleAppearance: MHBoolPreferenceDescriptor {
        .init(
            storageKey: "stally.appearance.simple",
            defaultSelection: .suite(StallyModelContainerFactory.appGroupIdentifier),
            default: false
        )
    }

    /// The person's sync choice, retained across subscription lapses.
    var stallyICloudEnabled: MHBoolPreferenceDescriptor {
        .init(
            storageKey: "stally.sync.iCloudEnabled",
            defaultSelection: .suite(StallyModelContainerFactory.appGroupIdentifier),
            default: false
        )
    }

    /// Last resolved entitlement used at startup while verification is pending.
    var stallySubscriptionActive: MHBoolPreferenceDescriptor {
        .init(
            storageKey: "stally.subscription.isActive",
            defaultSelection: .suite(StallyModelContainerFactory.appGroupIdentifier),
            default: false
        )
    }
}
