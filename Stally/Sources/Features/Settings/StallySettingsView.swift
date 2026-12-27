import MHAppRuntime
import MHPlatformCore
import MHPreferencesUI
import MHUI
import StallyLibrary
import SwiftUI

struct StallySettingsView: View {
    private struct AnnouncementSchedule: TimelineSchedule {
        let hasFeed: Bool

        func entries(from startDate: Date, mode: TimelineScheduleMode) -> AnySequence<Date> {
            guard hasFeed else {
                return AnySequence(CollectionOfOne(startDate))
            }
            let seconds = PeriodicTimelineSchedule(from: .init(timeIntervalSince1970: 0), by: 1)
            return AnySequence(seconds.entries(from: startDate, mode: mode))
        }
    }

    let announcements: MHAnnouncementStore
    @Binding var simpleAppearance: Bool

    @Environment(\.dismiss)
    private var dismiss
    @Environment(\.locale)
    private var locale
    @Environment(MHAppRuntime.self)
    private var runtime
    @Environment(StallyLibrarySession.self)
    private var librarySession
    @AppStorage(\.stallyICloudEnabled)
    private var iCloudEnabled
    @AppStorage(\.stallySubscriptionActive)
    private var subscriptionActive

    private var canEnableSync: Bool {
        runtime.premiumStatus == .active
            || (runtime.premiumStatus == .unknown && subscriptionActive)
    }

    private var policyLinks: some View {
        Group {
            Link("Privacy Policy", destination: URL(string: "https://muhiro12.github.io/Stally/privacy.html")!)
            Link(
                "Terms of Use",
                destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
            )
        }
    }

    private var subscriptionSection: some View {
        Section {
            NavigationLink("Subscription") {
                List {
                    runtime.subscriptionSectionView()
                    policyLinks
                }
                .mhListChrome(.native)
                .navigationTitle("Subscription")
            }
        } header: {
            Text("Subscription")
        } footer: {
            Text("Sync your Stally library across your devices with iCloud.")
            Text("A subscription also hides ads, even with sync off.", tableName: "Promotions")
        }
    }

    private var transferSection: some View {
        Section {
            NavigationLink("Import & Export") {
                TransferView(initialURL: nil)
            }
            #if os(macOS)
            NavigationLink {
                StallyMCPSettingsView(access: .shared)
            } label: {
                Text(verbatim: "MCP")
            }
            #endif
        }
    }

    private var aboutSection: some View {
        Section {
            Link("Support", destination: URL(string: "https://muhiro12.github.io/Stally/")!)
            policyLinks
            NavigationLink("Licenses") {
                runtime.licensesView()
            }
        } header: {
            Text("About Stally")
        } footer: {
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
            let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
            Text("Version \(version) (\(build))", comment: "Installed app version followed by its build number.")
                .accessibilityLabel(
                    Text(
                        "Version \(version), build \(build)",
                        comment: "Spoken installed app version and build number."
                    )
                )
        }
    }

    var body: some View {
        NavigationStack {
            TimelineView(AnnouncementSchedule(hasFeed: announcements.hasFeed)) { _ in
                settingsList(at: .now)
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    StallyActionButton(.done) {
                        dismiss()
                    }
                }
            }
        }
        #if os(macOS)
        .presentationSizing(.form)
        #endif
    }

    private func settingsList(at date: Date) -> some View {
        List {
            announcementSection(at: date)
            Section {
                Toggle("Simple Appearance", isOn: $simpleAppearance)
            } footer: {
                Text("Use standard list grouping and form spacing.")
            }
            #if !DEBUG
            StallyICloudSettingsSection(
                hasSubscriptionAccess: canEnableSync,
                isICloudOn: $iCloudEnabled,
                isICloudConfigured: librarySession.isCloudSyncEnabled
            )
            #endif
            transferSection
            #if !DEBUG
            subscriptionSection
            #endif
            aboutSection
            Section {
                NavigationLink("Advanced") {
                    StallyAdvancedSettingsView()
                }
            }
        }
        .mhListChrome(.native)
    }

    @ViewBuilder
    private func announcementSection(at date: Date) -> some View {
        if announcements.hasFeed {
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            let visible = announcements.visibleAnnouncements(
                installedVersion: version.flatMap(MHAppVersion.init),
                at: date,
                appLanguage: locale.identifier(.bcp47)
            )
            if !visible.isEmpty {
                Section("Announcements") {
                    ForEach(visible) { announcement in
                        VStack(alignment: .leading) {
                            Text(verbatim: announcement.title)
                                .font(.headline)
                            Text(verbatim: announcement.body)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}

#Preview("Settings") {
    @Previewable @State var simpleAppearance = false
    StallySettingsView(announcements: .init(), simpleAppearance: $simpleAppearance)
        .environment(MHAppRuntime(runtimeOnly: .init()))
        .environment(StallyLibrarySession(updates: .init(), observesAccount: false))
        .mhTheme(.standard)
}

#Preview("Published announcement") {
    let json = """
        {"schemaVersion":1,"defaultLanguage":"en","items":[{"id":"sample","localizations":{
          "en":{"title":"Service maintenance","body":"Sync may take longer during maintenance."},
          "ja":{"title":"メンテナンスのお知らせ","body":"メンテナンス中は同期に時間がかかることがあります。"}
        }}]}
        """
    let announcements = MHAnnouncementStore()
    if let feed = try? JSONDecoder().decode(MHAnnouncementFeed.self, from: Data(json.utf8)) {
        announcements.receive(.init(value: .value(feed), fetchedAt: .now))
    }
    return StallySettingsView(announcements: announcements, simpleAppearance: .constant(false))
        .environment(MHAppRuntime(runtimeOnly: .init()))
        .environment(StallyLibrarySession(updates: .init(), observesAccount: false))
        .mhTheme(.standard)
}
