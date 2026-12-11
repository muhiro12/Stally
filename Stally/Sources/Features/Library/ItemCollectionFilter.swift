import Foundation
import StallyLibrary

enum ItemCollectionFilter: CaseIterable {
    case all
    case library
    case favorites
    case archive

    var title: LocalizedStringResource {
        switch self {
        case .all:
            "All Items"
        case .library:
            "Library"
        case .favorites:
            "Favorites"
        case .archive:
            "Archive"
        }
    }

    func includes(_ item: Item) -> Bool {
        switch self {
        case .all:
            true
        case .library:
            !item.isArchived
        case .favorites:
            item.isFavorite
        case .archive:
            item.isArchived
        }
    }
}
