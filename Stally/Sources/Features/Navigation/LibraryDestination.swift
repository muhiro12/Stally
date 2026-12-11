import StallyLibrary
import SwiftData
import SwiftUI

enum LibraryDestination: Hashable {
    case library
    case favorites
    case recording
    case archive
    case all
    case tag(PersistentIdentifier)

    static let collections: [Self] = [.library, .favorites, .archive, .all, .recording]

    var title: LocalizedStringResource {
        switch self {
        case .library:
            "Library"
        case .favorites:
            "Favorites"
        case .recording:
            "Mark Recording"
        case .archive:
            "Archive"
        case .all:
            "All Items"
        case .tag:
            "Tag"
        }
    }

    var symbol: String {
        switch self {
        case .library:
            "square.stack"
        case .favorites:
            "star"
        case .recording:
            "checkmark.circle"
        case .archive:
            "archivebox"
        case .all:
            "tray.full"
        case .tag:
            "tag"
        }
    }

    var groupsArchivedItems: Bool {
        switch self {
        case .favorites, .tag:
            true
        default:
            false
        }
    }

    func includes(_ item: Item) -> Bool {
        switch self {
        case .library:
            !item.isArchived
        case .favorites:
            item.isFavorite
        case .recording:
            !item.isArchived && item.isMarkRecordingEnabled
        case .archive:
            item.isArchived
        case .all:
            true
        case .tag(let identifier):
            (item.tags ?? []).contains { tag in
                tag.persistentModelID == identifier
            }
        }
    }
}
