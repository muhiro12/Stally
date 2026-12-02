//
//  StallyLogging.swift
//  Stally
//
//  Created by Codex on 2026/06/27.
//

import Foundation
import MHPlatformCore

enum StallyLogging {
    private static var policy: MHLogPolicy {
        #if DEBUG
        .debugDefault
        #else
        .releaseDefault
        #endif
    }

    @MainActor
    static func makeBootstrap() -> MHLoggingBootstrap {
        .init(
            policy: policy,
            subsystem: Bundle.main.bundleIdentifier
        )
    }

    nonisolated static func errorMetadata(
        _ error: any Error
    ) -> [String: String] {
        let errorValue = error as NSError
        return MHLogMetadata.metadata(
            ("error_type", String(describing: type(of: error))),
            ("error_domain", errorValue.domain),
            ("error_code", String(errorValue.code))
        )
    }
}
