import AppIntents
import MHAppRuntime
import MHPlatformCore
import MHPreferencesUI
import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

@main
struct StallyApp: App {
    private static var usesSharedStore: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: StallyDevelopmentPreferences.useSharedStoreKey)
        #else
        true
        #endif
    }

    @Environment(\.scenePhase)
    private var scenePhase
    @AppStorage(\.stallySimpleAppearance)
    private var simpleAppearance
    @State private var showingDiagnostics = false

    private let librarySession: StallyLibrarySession
    private let container: ModelContainer?
    private let startupError: String?
    private let runtimeBootstrap: MHAppRuntimeBootstrap
    private let logging: MHLoggingBootstrap
    private let updates: RemoteUpdateOperations

    var body: some Scene {
        WindowGroup {
            content
                .mhPresentation(simpleAppearance ? .plain : .automatic)
        }
    }

    @ViewBuilder private var content: some View {
        if let container {
            LibraryView(initialFilter: .library, simpleAppearance: $simpleAppearance)
                .modifier(StallyUpdateRequiredModifier())
                .environment(librarySession.writer)
                .id(ObjectIdentifier(librarySession.writer))
                .modelContainer(container)
                .environment(logging)
                .environment(updates)
                .environment(librarySession)
                .mhTheme(.standard)
                .mhAppRuntimeEnvironment(runtimeBootstrap)
                .mhAppRuntimeLifecycle(
                    runtime: runtimeBootstrap.runtime,
                    plan: runtimeBootstrap.lifecyclePlan
                )
                .task(id: scenePhase) {
                    if scenePhase == .active {
                        await StallyRemoteUpdateConfiguration.prepare(updates, logging: logging)
                    }
                }
        } else {
            startupFailure
        }
    }

    private var startupFailure: some View {
        ContentUnavailableView {
            Label(
                "Stally could not open its records",
                systemImage: "externaldrive.badge.exclamationmark"
            )
        } description: {
            Text(startupError ?? "")
                .textSelection(.enabled)
        } actions: {
            Button("Debug", systemImage: "ladybug") {
                showingDiagnostics = true
            }
        }
        .sheet(isPresented: $showingDiagnostics) {
            NavigationStack {
                DiagnosticsView(container: nil, startupError: startupError)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done", systemImage: "checkmark") {
                                showingDiagnostics = false
                            }
                        }
                    }
            }
        }
    }

    init() {
        #if os(iOS)
        MHTheme.standard.configureNativeAppearance()
        #endif
        logging = StallyLogging.makeBootstrap()
        let logger = logging.logger(category: "Persistence", source: #fileID)
        let updateOperations = StallyRemoteUpdateConfiguration.makeOperations(isIsolated: !Self.usesSharedStore)
        updates = updateOperations
        let syncEnabled = Self.usesSharedStore && StallySyncPreferences.isEnabled
        let session = StallyLibrarySession(updates: updateOperations, observesAccount: syncEnabled)
        librarySession = session
        runtimeBootstrap = StallyMonetizationConfiguration.makeBootstrap()
        do {
            let modelContainer = try Self.makeContainer()
            modelContainer.mainContext.autosaveEnabled = false
            container = modelContainer
            startupError = nil
            AppDependencyManager.shared.add { modelContainer }
            AppDependencyManager.shared.add { session }
            logger.notice("model_container.opened")
        } catch {
            container = nil
            startupError = error.localizedDescription
            logger.error("model_container.open_failed", metadata: StallyLogging.errorMetadata(error))
        }
        StallySyncPreferences.observe(runtimeBootstrap.runtime)
        runtimeBootstrap.runtime.startIfNeeded()
    }

    private static func makeContainer() throws -> ModelContainer {
        #if DEBUG
        let defaults = UserDefaults.standard
        StallyDevelopmentPreferences.register(in: defaults)
        if !defaults.bool(forKey: StallyDevelopmentPreferences.useSharedStoreKey) {
            return try StallyDevelopmentStore.open(
                automaticallySeed: defaults.bool(forKey: StallyDevelopmentPreferences.automaticallySeedRecordsKey)
            )
        }
        #endif
        return try StallyModelContainerFactory.persistent(isCloudSyncEnabled: StallySyncPreferences.isEnabled)
    }
}
