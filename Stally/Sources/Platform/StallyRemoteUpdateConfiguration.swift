import Foundation
import MHPlatformCore
import StallyLibrary

enum StallyRemoteUpdateConfiguration {
    static let appStoreID = SharedRemoteUpdateStorage.appStoreID

    static let appStoreURL = URL(string: "https://apps.apple.com/app/id6760996986")

    @MainActor
    static func makeOperations() -> RemoteUpdateOperations {
        #if DEBUG
        if CommandLine.arguments.contains("--stally-preview-update-required") {
            return StallyRemoteUpdatePreview.makeOperations()
        }
        return .init()
        #else
        guard
            let url = URL(
                string: SharedRemoteUpdateStorage.configurationURL
            )
        else {
            return .init(configurationError: MHRemoteUpdateController.Failure.invalidConfiguration)
        }
        do {
            return try .init(appStoreID: appStoreID, configurationURL: url)
        } catch {
            return .init(configurationError: error)
        }
        #endif
    }

    @MainActor
    static func prepare(
        _ updates: RemoteUpdateOperations,
        logging: MHLoggingBootstrap,
        shareWriter: StallyShareWriter?
    ) async {
        guard updates.isEnabled else {
            return
        }
        let logger = logging.logger(category: "RemoteUpdate", source: #fileID)
        do {
            #if !DEBUG
            try await shareWriter?.suspend()
            #endif
            let preparation = try await updates.prepare()
            #if !DEBUG
            if let preparation, let shareWriter {
                do {
                    try await shareWriter.resume(ifMatching: preparation.evaluation)
                } catch {
                    logger.warning("shared_item_writer.publish_failed", metadata: StallyLogging.errorMetadata(error))
                }
            }
            #endif
            if let error = preparation?.restorationError {
                logger.warning("remote_update.restore_failed", metadata: StallyLogging.errorMetadata(error))
            }
            if let error = preparation?.refreshError {
                logger.warning("remote_update.refresh_failed", metadata: StallyLogging.errorMetadata(error))
            }
            logger.notice("remote_update.evaluated", metadata: MHLogMetadata.metadata(
                ("reason", updates.evaluation?.reason.rawValue),
                ("revision", updates.evaluation?.revision.map(String.init))
            ))
        } catch is CancellationError {
            return
        } catch {
            logger.error("remote_update.prepare_failed", metadata: StallyLogging.errorMetadata(error))
        }
    }
}
