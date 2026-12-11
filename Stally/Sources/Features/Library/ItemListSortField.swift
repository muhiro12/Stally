import Foundation
import MHPlatformCore
import StallyLibrary

enum ItemListSortField: String, CaseIterable {
    case lastMarked
    case name
    case dateAdded

    enum Direction: String, CaseIterable {
        case descending
        case ascending

        static let preference = MHStringPreferenceDescriptor(
            storageKey: "stally.library.sortDirection",
            defaultSelection: .suite(StallyModelContainerFactory.appGroupIdentifier)
        )
    }

    static let preference = MHStringPreferenceDescriptor(
        storageKey: "stally.library.sortField",
        defaultSelection: .suite(StallyModelContainerFactory.appGroupIdentifier)
    )

    var title: LocalizedStringResource {
        switch self {
        case .lastMarked:
            "Last Mark Date"
        case .name:
            "Name"
        case .dateAdded:
            "Date Added"
        }
    }

    func title(for direction: Direction) -> LocalizedStringResource {
        switch (self, direction) {
        case (.name, .ascending):
            "Ascending"
        case (.name, .descending):
            "Descending"
        case (_, .ascending):
            "Oldest First"
        case (_, .descending):
            "Newest First"
        }
    }

    func matching(_ items: [Item], query: ItemQuery, direction: Direction) -> [Item] {
        var query = query
        switch self {
        case .dateAdded:
            query.order = direction == .descending ? .newest : .oldest
            return query.matching(items)
        case .name:
            query.order = .name
            let matches = query.matching(items)
            return direction == .ascending ? matches : matches.reversed()
        case .lastMarked:
            query.order = .newest
        }

        // The stable sort retains newest-Item order for equal or missing Marks.
        let matches = query.matching(items)
        return matches.map { item in
            let latest = item.marks?.lazy.map { ($0.localDateTime, $0.createdAt) }.max(by: <)
            return (item: item, latest: latest)
        }
        .sorted { first, second in
            switch (first.latest, second.latest) {
            case let (first?, second?):
                direction == .descending ? first > second : first < second
            case (_?, nil):
                true
            default:
                false
            }
        }
        .map(\.item)
    }
}
