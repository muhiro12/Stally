import StallyLibrary
import SwiftData
import SwiftUI

enum LibraryDestination: Hashable {
    case library
    case recording
    case tag(PersistentIdentifier)

    static let collections: [Self] = [.library, .recording]

    var title: LocalizedStringResource {
        switch self {
        case .library:
            "Library"
        case .recording:
            "Mark Recording"
        case .tag:
            "Tag"
        }
    }

    var symbol: String {
        switch self {
        case .library:
            "square.stack"
        case .recording:
            "checkmark.circle"
        case .tag:
            "tag"
        }
    }

    func includes(_ item: Item, filter: ItemCollectionFilter) -> Bool {
        switch self {
        case .library:
            filter.includes(item)
        case .recording:
            !item.isArchived && item.isMarkRecordingEnabled
        case .tag(let identifier):
            filter.includes(item) && (item.tags ?? []).contains { tag in
                tag.persistentModelID == identifier
            }
        }
    }
}
