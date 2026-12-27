import MHAppRuntime
import MHHouseAds
import MHPreferencesUI
import StallyLibrary
import SwiftUI

struct LibraryPromotion: View {
    static let offers: [MHHouseAd] = {
        let viewOnStore = LocalizedStringResource("View on the App Store", table: "Promotions")
        var promotions: [MHHouseAd] = [
            .init(
                name: "Incomes",
                systemImage: "chart.bar",
                message: .init("Keep track of your income and expenses.", table: "Promotions"),
                actionTitle: viewOnStore,
                action: .open(URL(string: "https://apps.apple.com/app/id1584472982")!)
            ),
            .init(
                name: "Cookle",
                systemImage: "fork.knife",
                message: .init("Save recipes and keep a diary of what you cook.", table: "Promotions"),
                actionTitle: viewOnStore,
                action: .open(URL(string: "https://apps.apple.com/app/id6483363226")!)
            )
        ]
        if let url = StallyRemoteUpdateConfiguration.appStoreURL {
            promotions.append(otherPlatformOffer(url: url))
        }
        return promotions
    }()

    @Environment(\.isSearching)
    private var isSearching
    @AppStorage(\.stallySubscriptionActive)
    private var subscriptionActive

    var body: some View {
        if !isSearching {
            Self.placement(Self.offers, subscribed: subscriptionActive)
        }
    }

    static func placement(_ offers: [MHHouseAd], subscribed: Bool) -> some View {
        MHHouseAdView(
            ads: offers,
            hasSavedSubscription: subscribed,
            disclosure: .init("Ad", table: "Promotions"),
            reportTitle: .init("Report this ad on X", table: "Promotions"),
            reportURL: URL(string: "https://x.com/muhiro_12")!
        )
    }

    private static func otherPlatformOffer(url: URL) -> MHHouseAd {
        #if os(macOS)
        let symbol = "iphone"
        let message = LocalizedStringResource(
            "Record a Mark on the go with Stally for iPhone.", table: "Promotions"
        )
        #else
        let symbol = "macbook"
        let message = LocalizedStringResource(
            "Use Stally on Mac with your favorite MCP client.", table: "Promotions"
        )
        #endif
        return .init(
            name: "Stally",
            systemImage: symbol,
            message: message,
            actionTitle: .init("Share App Store link", table: "Promotions"),
            action: .share(url)
        )
    }
}

#if DEBUG
#Preview("Library promotions") {
    let runtime = MHAppRuntime(runtimeOnly: .init())
    ScrollView {
        VStack {
            ForEach(LibraryPromotion.offers.indices, id: \.self) { index in
                LibraryPromotion.placement([LibraryPromotion.offers[index]], subscribed: false)
                Divider()
            }
        }
        .padding()
    }
    .environment(runtime)
    .onAppear { runtime.startIfNeeded() }
}
#endif
