import AppIntents
import MHAppRuntime
import MHPlatformCore
import MHPreferencesUI
import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

#if !os(macOS)
@main
#endif
struct StallyApp: App {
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
        #if os(macOS)
        Window(Text(verbatim: "Stally"), id: "library") {
            content.mhPresentation(simpleAppearance ? .plain : .automatic)
        }
        #else
        WindowGroup {
            content.mhPresentation(simpleAppearance ? .plain : .automatic)
        }
        #endif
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
                        await librarySession.prepareUpdates(logging: logging)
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
            #if os(macOS)
            .presentationSizing(.form)
            #endif
        }
    }

    init() {
        #if os(iOS)
        MHTheme.standard.configureNativeAppearance()
        #endif
        logging = StallyLogging.makeBootstrap()
        let logger = logging.logger(category: "Persistence", source: #fileID)
        let updateOperations = StallyRemoteUpdateConfiguration.makeOperations()
        #if DEBUG
        let syncEnabled = false
        #else
        let syncEnabled = StallySyncPreferences.isEnabled
        #endif
        updates = updateOperations
        let session = StallyLibrarySession(updates: updateOperations, observesAccount: syncEnabled)
        librarySession = session
        runtimeBootstrap = StallyMonetizationConfiguration.makeBootstrap()
        do {
            let modelContainer = try Self.makeContainer(syncEnabled: syncEnabled)
            modelContainer.mainContext.autosaveEnabled = false
            #if os(iOS)
            try session.installShareWriter(container: modelContainer, logging: logging)
            #endif
            container = modelContainer
            startupError = nil
            AppDependencyManager.shared.add { modelContainer }
            AppDependencyManager.shared.add { session }
            #if os(macOS)
            StallyLocalMCPAccess.shared.configure(container: modelContainer, session: session)
            #endif
            logger.notice("model_container.opened")
        } catch {
            container = nil
            startupError = error.localizedDescription
            logger.error("model_container.open_failed", metadata: StallyLogging.errorMetadata(error))
        }
        #if !DEBUG
        StallySyncPreferences.observe(runtimeBootstrap.runtime)
        #endif
        runtimeBootstrap.runtime.startIfNeeded()
    }

    private static func makeContainer(syncEnabled: Bool) throws -> ModelContainer {
        #if os(iOS)
        let access = try ShareItemStoreAccess.production()
        return try access.prepareAppStore {
            try openContainer(syncEnabled: syncEnabled)
        }
        #else
        return try openContainer(syncEnabled: syncEnabled)
        #endif
    }

    private static func openContainer(syncEnabled: Bool) throws -> ModelContainer {
        #if DEBUG
        let defaults = UserDefaults.standard
        StallyDevelopmentPreferences.register(in: defaults)
        return try StallyDevelopmentStore.open(
            automaticallySeed: defaults.bool(forKey: StallyDevelopmentPreferences.automaticallySeedRecordsKey)
        )
        #else
        return try StallyModelContainerFactory.persistent(isCloudSyncEnabled: syncEnabled)
        #endif
    }
}
