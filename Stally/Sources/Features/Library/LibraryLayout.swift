import SwiftUI

enum LibraryLayout {
    static var primaryActionPlacement: ToolbarItemPlacement {
        #if os(iOS) || os(visionOS)
        .topBarPinnedTrailing
        #else
        .primaryAction
        #endif
    }

    static var searchPlacement: SearchFieldPlacement {
        #if os(iOS)
        .navigationBarDrawer
        #else
        .automatic
        #endif
    }

    static let minimumControlSize: CGFloat = 44
    static let photoCaptionDimming = 0.3
    static let placeholderTint = 0.1
    static let placeholderBaseOpacity = 0.4
    static let minimumCompactTextCardWidth: CGFloat = 160
    static let minimumRegularTextCardWidth: CGFloat = 208
    static let minimumPhotoCardWidth: CGFloat = 288
    static let maximumCoverHeight: CGFloat = 480
    static let editorPhotoHeight: CGFloat = 160
    static let captionHeight: CGFloat = 80
    static let detailPhotoHeight: CGFloat = 240
    static let previewLines = 2
    static let noteLines = 4...10
}
