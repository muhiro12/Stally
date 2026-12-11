import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct LibrarySidebar: View {
    let items: [Item]
    let tags: [Tag]
    let filter: ItemCollectionFilter
    @Binding var selection: LibraryDestination?
    let manageTags: () -> Void
    let showSettings: () -> Void

    var body: some View {
        List(selection: $selection) {
            Section("Collection") {
                NavigationLink(value: LibraryDestination.library) {
                    Label("Library", systemImage: "square.stack")
                        .badge(items.count(where: filter.includes))
                }
            }
            tagSection
            Section {
                Button("Settings", systemImage: "gearshape", action: showSettings)
            }
        }
        .mhListChrome(.native, background: .native)
        .listStyle(.sidebar)
        .navigationTitle("Stally")
    }

    private var tagSection: some View {
        Section {
            ForEach(tags) { tag in
                NavigationLink(value: LibraryDestination.tag(tag.persistentModelID)) {
                    Label {
                        TagNameView(tag: tag, tags: tags)
                    } icon: {
                        Image(systemName: "tag")
                    }
                    .badge((tag.items ?? []).count(where: filter.includes))
                }
            }
            Button("Manage Tags", systemImage: "tag", action: manageTags)
        } header: {
            Text("Tags")
        }
    }
}
