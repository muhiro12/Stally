import MHAppRuntime
import MHAppRuntimeDefaults
import MHAppRuntimeLicenses

@MainActor
enum StallyMonetizationConfiguration {
    static let subscriptionProductID = "com.muhiro12.Stally.subscriptions.monthly"

    static func makeBootstrap() -> MHAppRuntimeBootstrap {
        #if DEBUG
        let configuration = MHAppConfiguration()
        #else
        let configuration = MHAppConfiguration(subscriptionProductIDs: [subscriptionProductID])
        #endif
        let defaults = MHAppRuntimeDefaultsBundle(configuration: configuration)
        let licenses = MHAppRuntimeLicensesBundle(configuration: configuration)
        #if DEBUG
        let startStore: MHAppRuntime.StartStore = { receive in receive([]) }
        #else
        let startStore = defaults.startStore
        #endif
        return .init(
            runtime: .init(
                configuration: configuration,
                preferenceStore: defaults.preferenceStore,
                startStore: startStore,
                subscriptionSectionFactory: defaults.subscriptionSectionFactory,
                startAds: nil,
                nativeAdFactory: nil,
                licensesFactory: licenses.licensesFactory
            )
        )
    }
}
