import StallyLibrary
import SwiftUI

struct PhotoDetailView: View {
    @Environment(\.dismiss)
    private var dismiss
    let photo: ItemDraft.Photo
    @State private var image: CGImage?
    @State private var errorMessage: String?

    private var photoContent: some View {
        Group {
            if let image {
                Image(image, scale: 1, label: Text(photo.caption.isEmpty ? String(localized: "Photo") : photo.caption))
                    .resizable()
                    .scaledToFit()
            } else if let errorMessage {
                ContentUnavailableView("Photo unavailable", systemImage: "photo", description: Text(errorMessage))
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .safeAreaInset(edge: .bottom) {
            if !photo.caption.isEmpty {
                ViewThatFits(in: .vertical) {
                    Text(photo.caption)
                    ScrollView { Text(photo.caption) }
                }
                .frame(maxHeight: LibraryLayout.captionHeight)
                .padding(.horizontal)
            }
        }
    }

    var body: some View {
        NavigationStack {
            photoContent
                .navigationTitle("Photo")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        StallyActionButton(.done) {
                            dismiss()
                        }
                    }
                }
                .task {
                    do {
                        guard let data = photo.imageData else {
                            throw RecordError.invalidPhoto
                        }
                        image = try await PhotoOperations.image(data: data)
                    } catch is CancellationError {
                        return
                    } catch {
                        errorMessage = error.localizedDescription
                    }
                }
        }
        #if os(macOS)
        .presentationSizing(.page)
        #endif
    }
}
