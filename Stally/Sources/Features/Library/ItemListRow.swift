import MHUI
import StallyLibrary
import SwiftUI

struct ItemListRow: View {
    private enum ActionEdge: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.bottom] }
    }

    // Align the separate mark button with the title on cards without a photo.
    static let actionEdge = VerticalAlignment(ActionEdge.self)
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
        Group {
            if let cover {
                ZStack(alignment: .bottomLeading) {
                    Color.clear
                        .aspectRatio(CGFloat(cover.width) / CGFloat(cover.height), contentMode: .fit)
                        .frame(maxHeight: LibraryLayout.maximumCoverHeight)
                    photoCaption
                        .padding(theme.spacing.inline)
                        .padding(.top, LibraryLayout.minimumControlSize + theme.spacing.control)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .background(alignment: .top) {
                    Image(decorative: cover, scale: 1)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: LibraryLayout.maximumCoverHeight, alignment: .top)
                        .accessibilityHidden(true)
                }
                // Inset the rectangular image so the rounded card preserves its corner pixels.
                .padding(theme.cornerRadius.control * LibraryLayout.photoCornerInsetFraction)
                .background(.black, in: .rect(cornerRadius: theme.cornerRadius.control))
            } else {
                summary
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(theme.spacing.control)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var photoCaption: some View {
        let shape = RoundedRectangle(cornerRadius: theme.cornerRadius.control)
        let caption = summary
            .padding(theme.spacing.inline)
            .frame(maxWidth: .infinity, alignment: .leading)
        if reduceTransparency || contrast == .increased {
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
            if cover == nil {
                title
                    .padding(.trailing, LibraryLayout.minimumControlSize + theme.spacing.control)
                    .frame(minHeight: LibraryLayout.minimumControlSize + theme.spacing.inline)
                    .alignmentGuide(Self.actionEdge) { $0[.bottom] }
            } else {
                title
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.spacing.control) { activity }
                VStack(alignment: .leading, spacing: theme.spacing.inline) { activity }
            }
            .mhTextStyle(.caption, colorRole: cover == nil ? .secondaryText : .primaryText)
        }
    }

    private var title: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(item.name).mhRowTitle().lineLimit(LibraryLayout.previewLines)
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
