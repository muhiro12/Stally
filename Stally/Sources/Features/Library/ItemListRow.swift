import MHUI
import StallyLibrary
import SwiftUI

struct ItemListRow: View {
    @Environment(\.mhTheme)
    private var theme
    @Environment(Item.self)
    private var item

    private var coverData: Data? {
        ItemOperations.orderedPhotos(for: item).lazy.compactMap { photo in
            photo.thumbnailData ?? photo.imageData
        }.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.control) {
            if let coverData {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        PhotoPreview(data: coverData, contentMode: .fill)
                    }
                    .clipShape(.rect(cornerRadius: theme.cornerRadius.control))
                    .accessibilityHidden(true)
            }
            summary
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.spacing.control)
        .background(.quaternary, in: .rect(cornerRadius: theme.cornerRadius.control))
        .accessibilityElement(children: .combine)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: theme.spacing.inline) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.name).mhRowTitle().lineLimit(LibraryLayout.previewLines)
                Spacer(minLength: theme.spacing.inline)
                if item.isFavorite {
                    Image(systemName: "star.fill")
                        .mhForegroundStyle(.secondaryText)
                        .accessibilityLabel("Favorite")
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.spacing.control) { activity }
                VStack(alignment: .leading, spacing: theme.spacing.inline) { activity }
            }
            .mhTextStyle(.caption, colorRole: .secondaryText)
        }
    }

    @ViewBuilder private var activity: some View {
        let marks = item.marks ?? []
        Label("\(marks.count) Marks", systemImage: "checkmark.circle")
        if let last = marks.lazy.map(\.localDateTime).max() {
            let day = String(last.prefix(RecordDateDraft.Precision.day.rawValue))
            Label {
                Text(verbatim: RecordDateDraft.display(day))
            } icon: {
                Image(systemName: "calendar")
            }
            .accessibilityLabel("Last Mark Date")
            .accessibilityValue(RecordDateDraft.display(last))
        }
        if item.isArchived {
            Label("Archived", systemImage: "archivebox")
        } else if !item.isMarkRecordingEnabled {
            Label("Recording Paused", systemImage: "pause.circle")
        }
    }
}
