import StallyLibrary
import SwiftData
import SwiftUI

enum LibraryDestination: Hashable {
    case library
    case tag(PersistentIdentifier)

    var title: LocalizedStringResource {
        switch self {
        case .library:
            "Library"
        case .tag:
            "Tag"
        }
    }

    func includes(_ item: Item, filter: ItemCollectionFilter) -> Bool {
        switch self {
        case .library:
            filter.includes(item)
        case .tag(let identifier):
            filter.includes(item) && (item.tags ?? []).contains { tag in
                tag.persistentModelID == identifier
            }
        }
    }
}
