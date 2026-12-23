import Foundation
import MHPlatformCore
import StallyLibrary

enum StallyAppLinks {
    #if DEBUG
    private static let codec = MHDeepLinkCodec<StallyLink>(
        configuration: .init(
            customScheme: "stally-debug",
            preferredUniversalLinkHost: "",
            allowedUniversalLinkHosts: [],
            universalLinkPathPrefix: "",
            preferredTransport: .customScheme
        )
    )

    static func url(for link: StallyLink) -> URL {
        guard let url = codec.url(for: link, transport: .customScheme) else {
            preconditionFailure("A supported development route must produce a valid URL.")
        }
        return url
    }

    static func parse(_ url: URL) -> StallyLinkParseResult {
        guard let link = codec.parse(url) else {
            return .unsupported
        }
        return .supported(link)
    }
    #else
    static func url(for link: StallyLink) -> URL {
        StallyLinkOperations.url(for: link)
    }

    static func parse(_ url: URL) -> StallyLinkParseResult {
        StallyLinkOperations.parse(url)
    }
    #endif
}
