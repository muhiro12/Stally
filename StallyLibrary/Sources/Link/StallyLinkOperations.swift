//
//  StallyLinkOperations.swift
//  StallyLibrary
//
//  Created by Codex on 2026/06/26.
//

import Foundation
import MHPlatformCore

/// Cross-surface shareable link use cases.
public enum StallyLinkOperations {
    /// Product URL scheme.
    public static let scheme = "stally"

    /// Builds a shareable URL for a supported Stally link.
    public static func url(for link: StallyLink) -> URL {
        guard let url = codec.preferredURL(for: link) else {
            preconditionFailure("A supported Stally route must produce a valid URL.")
        }
        return url
    }

    /// Parses an incoming URL into a supported Stally link.
    public static func parse(_ url: URL) -> StallyLinkParseResult {
        guard let link = codec.parse(url) else {
            return .unsupported
        }
        return .supported(link)
    }
}

private extension StallyLinkOperations {
    static let codec = MHDeepLinkCodec<StallyLink>(
        configuration: .strict(
            customScheme: scheme,
            universalLinkHost: "muhiro12.github.io",
            universalLinkPathPrefix: "Stally"
        )
    )
}
