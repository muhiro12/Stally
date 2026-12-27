import MHAppRuntime
import MHHouseAds
import MHPreferencesUI
import StallyLibrary
import SwiftUI

struct LibraryPromotion: View {
    #if DEBUG
    private static let catalogURL = URL.applicationSupportDirectory.appending(path: "house-ads.json")
    #else
    private static let catalogURL = URL(
        string: "https://raw.githubusercontent.com/muhiro12/MHAppConfig/main/house-ads.json"
    )!
    #endif

    static let openTitle = LocalizedStringResource("View on the App Store", table: "Promotions")
    static let disclosure = LocalizedStringResource("Ad", table: "Promotions")
    static let reportTitle = LocalizedStringResource("Report this ad on X", table: "Promotions")
    static let reportURL = URL(string: "https://x.com/muhiro_12")!

    @Environment(\.isSearching)
    private var isSearching
    @AppStorage(\.stallySubscriptionActive)
    private var subscriptionActive

    var body: some View {
        if !isSearching {
            MHHouseAdCatalogView(
                configuration: .init(
                    catalogURL: Self.catalogURL,
                    appStoreID: StallyRemoteUpdateConfiguration.appStoreID
                ),
                hasSavedSubscription: subscriptionActive,
                openTitle: Self.openTitle,
                shareTitle: .init("Share App Store link", table: "Promotions"),
                disclosure: Self.disclosure,
                reportTitle: Self.reportTitle,
                reportURL: Self.reportURL
            )
        }
    }
}

#if DEBUG
#Preview("Library promotion") {
    let runtime: MHAppRuntime = {
        let preview = MHAppRuntime(runtimeOnly: .init())
        preview.startIfNeeded()
        return preview
    }()
    let sample = MHHouseAd(
        name: "Reader",
        systemImage: "book",
        message: "Keep your reading list handy.",
        actionTitle: LibraryPromotion.openTitle,
        action: .open(URL(string: "https://example.invalid")!)
    )
    MHHouseAdView(
        ads: [sample],
        hasSavedSubscription: false,
        disclosure: LibraryPromotion.disclosure,
        reportTitle: LibraryPromotion.reportTitle,
        reportURL: LibraryPromotion.reportURL
    )
    .padding()
    .environment(runtime)
}
#endif
