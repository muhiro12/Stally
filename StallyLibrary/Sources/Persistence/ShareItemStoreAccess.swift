import Darwin
import Foundation
import SwiftData

/// A local writer for an existing, app-prepared store. The app alone performs
/// migration and owns CloudKit mirroring.
public struct ShareItemStoreAccess: Sendable {
    public enum Failure: LocalizedError, Equatable {
        case unavailable, notPrepared, busy, sessionChanged, startupBusy

        public var errorDescription: String? {
            switch self {
            case .unavailable:
                String(localized: "Stally’s shared store is unavailable.", bundle: .module)
            case .notPrepared:
                String(localized: "Open Stally first to prepare its library, then try again.", bundle: .module)
            case .busy:
                String(localized: "Another Stally operation is in progress. Try again.", bundle: .module)
            case .sessionChanged:
                String(localized: "Stally’s library session changed. Close and share the text again.", bundle: .module)
            case .startupBusy:
                String(localized: "Stally’s library is busy. Reopen Stally after sharing finishes.", bundle: .module)
            }
        }
    }

    public struct Authorization: Equatable, Sendable {
        public let generation: UUID
        public let ownerSession: UUID
        public let policyDigest: Data?
    }

    struct Readiness: Codable, Equatable {
        let installation: String
        let schema: String
        let fileNumber: UInt64
        let authorization: UUID
        let ownerSession: UUID
        let policyDigest: Data?
    }

    private enum StartupWait {
        // Match the sibling's bounded preparation wait, without suspending an
        // App Intent's synchronous startup or holding a lock while waiting.
        private static let timeoutSeconds = 2
        static let timeout: Duration = .seconds(timeoutSeconds)
        private static let retryMilliseconds: TimeInterval = 50
        private static let millisecondsPerSecond: TimeInterval = 1_000
        static let retryInterval = retryMilliseconds / millisecondsPerSecond
    }

    let storeURL: URL
    let coordinationURL: URL

    var readinessURL: URL {
        coordinationURL.appendingPathComponent("readiness.json")
    }

    private var currentSchema: String {
        StallyDataContract.schemaVersion
    }

    /// Resolves the verified App Group location for the live store.
    public static func production() throws -> Self {
        guard let group = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: StallyModelContainerFactory.appGroupIdentifier
        ) else {
            throw Failure.unavailable
        }
        let store = try StallyModelContainerFactory.sharedConfiguration(isCloudSyncEnabled: false).url
        guard store.standardizedFileURL.path.hasPrefix(group.standardizedFileURL.path + "/") else {
            throw Failure.unavailable
        }
        return .init(
            storeURL: store,
            coordinationURL: group.appendingPathComponent("StallyShareAccess", isDirectory: true)
        )
    }

    /// The same app build and schema must have completed startup before sharing.
    public static func installationIdentity(bundle: Bundle) throws -> String {
        guard let identifier = bundle.bundleIdentifier,
              let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
            throw Failure.unavailable
        }
        return "\(identifier)|\(version)|\(build)"
    }

    static func isMissing(_ error: any Error) -> Bool {
        let failure = error as NSError
        guard failure.domain == NSCocoaErrorDomain else {
            return false
        }
        return failure.code == CocoaError.fileNoSuchFile.rawValue
            || failure.code == CocoaError.fileReadNoSuchFile.rawValue
    }

    /// Serializes canonical app mutations with the separate extension process.
    /// Preview and temporary test stores do not participate.
    public static func withAppWriteAccess<Value>(
        context: ModelContext?,
        _ operation: () throws -> Value
    ) throws -> Value {
        guard let context,
              context.container.configurations.contains(where: { configuration in
                configuration.groupAppContainerIdentifier == StallyModelContainerFactory.appGroupIdentifier
              }), let access = try? production(),
              context.container.configurations.contains(where: { configuration in
                configuration.url.standardizedFileURL == access.storeURL.standardizedFileURL
              }) else {
            return try operation()
        }
        return try access.withExclusiveAccess(operation)
    }

    /// Acquires a nonblocking process lock. Never suspend an asynchronous
    /// operation while owning it, since an extension may be terminated.
    public func withExclusiveAccess<Value>(_ operation: () throws -> Value) throws -> Value {
        try withExclusiveAccess(waitingForStartup: false, operation)
    }

    private func withExclusiveAccess<Value>(
        waitingForStartup: Bool, _ operation: () throws -> Value
    ) throws -> Value {
        try FileManager.default.createDirectory(at: coordinationURL, withIntermediateDirectories: true)
        let lockURL = coordinationURL.appendingPathComponent("writer.lock")
        let descriptor = open(lockURL.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            throw Failure.unavailable
        }
        defer { close(descriptor) }
        let deadline = ContinuousClock.now + StartupWait.timeout
        while flock(descriptor, LOCK_EX | LOCK_NB) != 0 {
            guard errno == EWOULDBLOCK else {
                throw Failure.unavailable
            }
            guard waitingForStartup else {
                throw Failure.busy
            }
            guard ContinuousClock.now < deadline else {
                throw Failure.startupBusy
            }
            // No lock is held; do not retry the store-open operation itself.
            Thread.sleep(forTimeInterval: StartupWait.retryInterval)
            guard ContinuousClock.now < deadline else {
                throw Failure.startupBusy
            }
        }
        defer { flock(descriptor, LOCK_UN) }
        return try operation()
    }

    /// App-only store setup: retry transient lock contention before any store work.
    /// The synchronous startup remains usable for headless App Intents, with a bounded wait.
    public func prepareAppStore<Value>(_ operation: () throws -> Value) throws -> Value {
        try withExclusiveAccess(waitingForStartup: true) {
            try removeReadiness()
            return try operation()
        }
    }

    /// Pause extension writes before the app can accept newer evidence.
    public func invalidateReadiness() throws {
        try withExclusiveAccess {
            try removeReadiness()
        }
    }

    private func removeReadiness() throws {
        do {
            try FileManager.default.removeItem(at: readinessURL)
        } catch {
            guard Self.isMissing(error) else {
                throw error
            }
        }
    }

    /// App-only readiness is published after the store and shared update
    /// evidence controller are both installed successfully.
    public func markReady(
        installation: String, container: ModelContainer, ownerSession: UUID, policyDigest: Data?
    ) throws {
        try withExclusiveAccess {
            guard container.configurations.count == 1,
                  container.configurations.first?.url.standardizedFileURL == storeURL.standardizedFileURL else {
                throw Failure.unavailable
            }
            let readiness = Readiness(
                installation: installation,
                schema: currentSchema,
                fileNumber: try currentFileNumber(),
                authorization: .init(),
                ownerSession: ownerSession,
                policyDigest: policyDigest
            )
            try JSONEncoder().encode(readiness).write(to: readinessURL, options: .atomic)
        }
    }

    /// Captures the readiness generation before the asynchronous policy check.
    public func extensionAuthorization(installation: String) throws -> Authorization {
        try withExclusiveAccess {
            let recorded = try readiness(installation: installation)
            return .init(
                generation: recorded.authorization,
                ownerSession: recorded.ownerSession,
                policyDigest: recorded.policyDigest
            )
        }
    }

    /// A review created in an earlier owner session must not become eligible after
    /// a later app startup or account transition. Policy changes in the same session may be retried.
    public func extensionAuthorization(installation: String, ownerSession: UUID) throws -> Authorization {
        let current = try extensionAuthorization(installation: installation)
        guard current.ownerSession == ownerSession else {
            throw Failure.sessionChanged
        }
        return current
    }

    /// Opens a current, initialized store without a migration plan or CloudKit.
    /// A policy refresh or store reinitialization invalidates an older check.
    /// Keeps the fresh context and synchronous save inside the same lock.
    @preconcurrency
    @MainActor
    public func withExtensionWriter<Value>(
        installation: String,
        authorization: UUID,
        _ operation: (ModelContext) throws -> Value
    ) throws -> Value {
        try withExclusiveAccess {
            guard try readiness(installation: installation).authorization == authorization else {
                throw Failure.notPrepared
            }
            // Refuse a store that the current read-only schema cannot open.
            _ = try readOnlyContainer()
            let container = try ModelContainer(
                for: StallyModelContainerFactory.schema,
                configurations: .init(url: storeURL, allowsSave: true, cloudKitDatabase: .none)
            )
            let context = ModelContext(container)
            context.autosaveEnabled = false
            do {
                return try operation(context)
            } catch {
                context.rollback()
                throw error
            }
        }
    }

    private func readOnlyContainer() throws -> ModelContainer {
        try ModelContainer(
            for: StallyModelContainerFactory.schema,
            configurations: .init(url: storeURL, allowsSave: false, cloudKitDatabase: .none)
        )
    }

    private func readiness(installation: String) throws -> Readiness {
        guard let data = try? Data(contentsOf: readinessURL),
              let recorded = try? JSONDecoder().decode(Readiness.self, from: data),
              recorded.installation == installation,
              recorded.schema == currentSchema,
              recorded.fileNumber == (try currentFileNumber()) else {
            throw Failure.notPrepared
        }
        return recorded
    }

    private func currentFileNumber() throws -> UInt64 {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: storeURL.path),
              let fileNumber = attributes[.systemFileNumber] as? UInt64 else {
            throw Failure.notPrepared
        }
        return fileNumber
    }
}
