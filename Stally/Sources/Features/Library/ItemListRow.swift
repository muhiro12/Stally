import MHUI
import StallyLibrary
import SwiftUI

struct ItemListRow: View {
    let cover: CGImage?
    @Environment(\.accessibilityReduceTransparency)
    private var reduceTransparency
    @Environment(\.colorSchemeContrast)
    private var contrast
    @Environment(\.mhTheme)
    private var theme
    @Environment(Item.self)
    private var item

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let cover {
                Color.clear
                    .aspectRatio(CGFloat(cover.width) / CGFloat(cover.height), contentMode: .fit)
                    .frame(maxHeight: LibraryLayout.maximumCoverHeight)
            }
            captionPanel
                .padding(theme.spacing.inline)
                .padding(.top, LibraryLayout.minimumControlSize + theme.spacing.inline)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            if let cover {
                Image(decorative: cover, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: LibraryLayout.maximumCoverHeight, alignment: .top)
                    .accessibilityHidden(true)
            } else {
                LinearGradient(
                    colors: [Color.markActionAccent.opacity(LibraryLayout.placeholderTint), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .overlay(alignment: .topLeading) {
                    Image(systemName: "rectangle.stack")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                        .frame(width: LibraryLayout.minimumControlSize, height: LibraryLayout.minimumControlSize)
                        .padding(theme.spacing.inline)
                        .accessibilityHidden(true)
                }
            }
        }
        .clipShape(.rect(cornerRadius: theme.cornerRadius.control))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var captionPanel: some View {
        let shape = RoundedRectangle(cornerRadius: theme.cornerRadius.control)
        let caption = summary
            .padding(theme.spacing.inline)
            .frame(maxWidth: .infinity, alignment: .leading)
        if cover == nil || reduceTransparency || contrast == .increased {
            caption.glassEffect(.regular, in: shape)
        } else {
            caption
                .mhTextAppearance(.native)
                .foregroundStyle(.white)
                .glassEffect(.clear, in: shape)
                .background(.black.opacity(LibraryLayout.photoCaptionDimming), in: shape)
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: theme.spacing.inline) {
            title
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.spacing.control) { activity }
                VStack(alignment: .leading, spacing: theme.spacing.inline) { activity }
            }
            .mhTextStyle(.caption, colorRole: cover == nil ? .secondaryText : .primaryText)
        }
    }

    private var title: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(item.name)
                .mhRowTitle()
                .lineLimit(cover == nil ? nil : LibraryLayout.previewLines)
            Spacer(minLength: theme.spacing.inline)
            if item.isFavorite {
                Image(systemName: "star.fill")
                    .mhForegroundStyle(cover == nil ? .secondaryText : .primaryText)
                    .accessibilityLabel("Favorite")
            }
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
