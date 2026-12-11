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
            collectionSection
            tagSection
            Section {
                Button("Settings", systemImage: "gearshape", action: showSettings)
            }
        }
        .mhListChrome(.native, background: .native)
        .listStyle(.sidebar)
        .navigationTitle("Stally")
    }

    private var collectionSection: some View {
        Section("Collection") {
            ForEach(LibraryDestination.collections, id: \.self) { destination in
                NavigationLink(value: destination) {
                    Label {
                        Text(destination.title)
                    } icon: {
                        Image(systemName: destination.symbol)
                    }
                    .badge(
                        items.count { item in
                            destination.includes(item, filter: filter)
                        }
                    )
                }
            }
        }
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
