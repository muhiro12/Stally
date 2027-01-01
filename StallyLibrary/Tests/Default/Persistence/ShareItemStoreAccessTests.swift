import Dispatch
import Foundation
import SwiftData
import Testing

@testable import StallyLibrary

@MainActor
struct ShareItemStoreAccessTests {
    private enum TestWait {
        static let timeout: DispatchTimeInterval = .seconds(5)
        static let releaseDelay: DispatchTimeInterval = .milliseconds(100)
    }

    @Test
    func missingStoreAndStaleGenerationNeverOpenWriter() throws {
        let access = try makeAccess()
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build1")
        }
        #expect(!FileManager.default.fileExists(atPath: access.storeURL.path))
        let owner = try access.prepareAppStore {
            try StallyModelContainerFactory.disk(at: access.storeURL)
        }
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build1")
        }
        let ownerSession = UUID()
        try access.markReady(installation: "build1", container: owner, ownerSession: ownerSession, policyDigest: nil)
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build2")
        }
        let stale = try access.extensionAuthorization(installation: "build1")
        try access.markReady(installation: "build1", container: owner, ownerSession: ownerSession, policyDigest: nil)
        let current = try access.extensionAuthorization(installation: "build1")
        #expect(stale.generation != current.generation)
        #expect(current.ownerSession == stale.ownerSession)
        #expect(
            try access.extensionAuthorization(installation: "build1", ownerSession: stale.ownerSession).generation
                == current.generation
        )
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) {
            try access.withExtensionWriter(installation: "build1", authorization: stale.generation) { _ in
                Issue.record("Stale authorization opened writer")
            }
        }
        #expect(throws: ShareItemStoreAccess.Failure.busy) {
            try access.withExclusiveAccess {
                try access.withExtensionWriter(installation: "build1", authorization: current.generation) { _ in
                    Issue.record("Overlapping writer opened")
                }
            }
        }
        try access.prepareAppStore {
            // No readiness is published during a failed or interrupted setup.
        }
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build1", ownerSession: ownerSession)
        }
        try access.markReady(installation: "build1", container: owner, ownerSession: UUID(), policyDigest: nil)
        #expect(throws: ShareItemStoreAccess.Failure.sessionChanged) {
            _ = try access.extensionAuthorization(installation: "build1", ownerSession: ownerSession)
        }
    }

    @Test
    func explicitCreateUsesSameGraphAndFailureRetainsDraft() throws {
        let access = try makeAccess()
        let owner = try access.prepareAppStore {
            try StallyModelContainerFactory.disk(at: access.storeURL)
        }
        _ = try ItemOperations.create(context: owner.mainContext, name: "Existing")
        let ownerSession = UUID()
        try access.markReady(installation: "build1", container: owner, ownerSession: ownerSession, policyDigest: nil)
        let authorization = try access.extensionAuthorization(installation: "build1")
        var draft = try ShareItemDraftOperations.fallback(text: "Purchased in November 2026\nSynthetic description.")
        #expect(draft.name.isEmpty)
        #expect(draft.periods.isEmpty)
        #expect(try ItemOperations.items(context: owner.mainContext).count == 1)

        draft.name = "Reviewed"
        draft.representativeURL = "invalid URL"
        #expect(throws: RecordError.invalidURL) {
            try access.withExtensionWriter(installation: "build1", authorization: authorization.generation) { context in
                try ShareItemDraftOperations.create(draft, context: context)
            }
        }
        draft.representativeURL = "https://example.com/item"
        try access.withExtensionWriter(installation: "build1", authorization: authorization.generation) { context in
            #expect(!context.autosaveEnabled)
            #expect(try ItemOperations.items(context: context).count == 1)
            try ShareItemDraftOperations.create(draft, context: context)
        }
        let reopened = try StallyModelContainerFactory.disk(at: access.storeURL)
        let items = try ItemOperations.items(context: reopened.mainContext)
        #expect(Set(items.map(\.name)) == ["Existing", "Reviewed"])
        let saved = try #require(items.first { $0.name == "Reviewed" })
        #expect(saved.note == draft.note)
        #expect(saved.representativeURL == draft.representativeURL)
        #expect((saved.marks ?? []).isEmpty && (saved.periods ?? []).isEmpty)
        #expect((saved.tags ?? []).isEmpty && (saved.photos ?? []).isEmpty)

        try access.invalidateReadiness()
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) {
            try access.withExtensionWriter(installation: "build1", authorization: authorization.generation) { _ in
                Issue.record("Invalidated authorization opened writer")
            }
        }
    }

    @Test
    func ownerMutationAndExtensionWriterUseSameExclusiveAccess() async throws {
        let access = try makeAccess()
        let owner = try access.prepareAppStore { try StallyModelContainerFactory.disk(at: access.storeURL) }
        let ownerSession = UUID()
        try access.markReady(installation: "build1", container: owner, ownerSession: ownerSession, policyDigest: nil)
        let generation = try access.extensionAuthorization(installation: "build1").generation
        let session = RecordWriteSession(updates: .init(), shareAccess: access)
        try await session.performMutation {
            #expect(throws: ShareItemStoreAccess.Failure.busy) {
                try access.withExtensionWriter(installation: "build1", authorization: generation) { _ in
                    Issue.record("Shared writer overlapped owner write")
                }
            }
            _ = try ItemOperations.create(context: owner.mainContext, name: "Owner")
        }
        let reopened = try StallyModelContainerFactory.disk(at: access.storeURL)
        #expect(try ItemOperations.items(context: reopened.mainContext).map(\.name) == ["Owner"])
    }

    @Test
    func startupWaitsOnlyForLockAndRunsStorePreparationOnce() throws {
        let access = try makeAccess()
        let ready = DispatchSemaphore(value: 0)
        let release = DispatchSemaphore(value: 0)
        let finished = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            defer { finished.signal() }
            do {
                try access.withExclusiveAccess {
                    ready.signal()
                    _ = release.wait(timeout: .now() + TestWait.timeout)
                }
            } catch {
                Issue.record("Synthetic writer could not acquire lock: \(error)")
                ready.signal()
            }
        }
        defer { release.signal() }
        try #require(ready.wait(timeout: .now() + TestWait.timeout) == .success)
        DispatchQueue.global().asyncAfter(deadline: .now() + TestWait.releaseDelay) {
            release.signal()
        }
        var opens = 0
        let result = try access.prepareAppStore {
            opens += 1
            return try StallyModelContainerFactory.disk(at: access.storeURL)
        }
        #expect(opens == 1)
        #expect(result.configurations.first?.url == access.storeURL)
        #expect(finished.wait(timeout: .now() + TestWait.timeout) == .success)
    }

    @Test
    func startupTimeoutNeverOpensOrInvalidatesStoreWhileWriterOwnsLock() throws {
        let access = try makeAccess()
        let owner = try access.prepareAppStore { try StallyModelContainerFactory.disk(at: access.storeURL) }
        let ownerSession = UUID()
        try access.markReady(installation: "build1", container: owner, ownerSession: ownerSession, policyDigest: nil)
        let before = try access.extensionAuthorization(installation: "build1")
        _ = try access.withExclusiveAccess {
            #expect(throws: ShareItemStoreAccess.Failure.startupBusy) {
                try access.prepareAppStore {
                    Issue.record("Store preparation ran without acquiring the lock")
                }
            }
        }
        #expect(try access.extensionAuthorization(installation: "build1") == before)
    }

    @Test
    func mirrorBindsExistingDefaultStorefrontAndRejectsChangedEvidence() throws {
        let root = PersistentTestDirectory.makeURL()
        let source = root.appendingPathComponent("app")
        let destination = root.appendingPathComponent("shared")
        let storage = SharedRemoteUpdateStorage(destination: destination, source: source, appIdentifier: "test.stally")
        let path = "test.stally/6760996986/default/snapshot.json"
        let original = source.appendingPathComponent(path)
        let mirror = destination.appendingPathComponent(path)
        #expect(try storage.refreshMirror() == nil)
        try storage.validateMirror(digest: nil)
        try FileManager.default.createDirectory(
            at: original.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        let prior = Data("synthetic-policy".utf8)
        try prior.write(to: original)
        let digest = try #require(try storage.refreshMirror())
        try storage.validateMirror(digest: digest)
        #expect(try Data(contentsOf: mirror) == prior)
        let latest = Data("newer-policy".utf8)
        try latest.write(to: original)
        let updated = try #require(try storage.refreshMirror())
        #expect(digest != updated)
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) { try storage.validateMirror(digest: digest) }
        #expect(try Data(contentsOf: original) == latest)
        try FileManager.default.removeItem(at: mirror)
        #expect(throws: ShareItemStoreAccess.Failure.notPrepared) { try storage.validateMirror(digest: updated) }
    }

    private func makeAccess() throws -> ShareItemStoreAccess {
        let url = try PersistentTestDirectory.makeStoreURL("local.store")
        return .init(storeURL: url, coordinationURL: url.deletingLastPathComponent().appendingPathComponent("access"))
    }
}
