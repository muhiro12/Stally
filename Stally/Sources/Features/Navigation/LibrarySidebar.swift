import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

struct LibrarySidebar: View {
    let items: [Item]
    let title: String
    @Binding var selection: PersistentIdentifier?

    var body: some View {
        ScrollViewReader { proxy in
            List(items, selection: $selection) { item in
                NavigationLink(value: item.persistentModelID) {
                    HStack {
                        thumbnail(for: item)
                        Text(item.name)
                    }
                }
            }
            .mhListChrome(.native, background: .native)
            .listStyle(.sidebar)
            .navigationTitle(title)
            .onChange(of: selection, initial: true) { _, identifier in
                if let identifier {
                    proxy.scrollTo(identifier)
                }
            }
        }
    }

    @ViewBuilder
    private func thumbnail(for item: Item) -> some View {
        if let photo = ItemOperations.orderedPhotos(for: item).first {
            PhotoPreview(data: photo.thumbnailData ?? photo.imageData)
                .frame(width: LibraryLayout.minimumControlSize, height: LibraryLayout.minimumControlSize)
                .accessibilityHidden(true)
        } else {
            Image(systemName: "rectangle.stack")
                .frame(width: LibraryLayout.minimumControlSize, height: LibraryLayout.minimumControlSize)
                .accessibilityHidden(true)
        }
    }
}
