#if DEBUG
import MHAppRuntime
import MHUI
import StallyLibrary
import SwiftData
import SwiftUI

#Preview("Development records") {
    LibraryPreview(showsPhoto: false)
}

#Preview("Cards with and without a photo") {
    LibraryPreview(showsPhoto: true)
}

private struct LibraryPreview: View {
    let showsPhoto: Bool
    private let librarySession = StallyLibrarySession(updates: .init(), observesAccount: false)
    @State private var result: Result<ModelContainer, Error>
    @State private var simpleAppearance = false

    var body: some View {
        switch result {
        case .success(let container):
            LibraryView(initialFilter: showsPhoto ? .all : .library, simpleAppearance: $simpleAppearance)
                .modelContainer(container)
                .environment(RemoteUpdateOperations())
                .environment(librarySession)
                .environment(librarySession.writer)
                .environment(MHAppRuntime(runtimeOnly: .init()))
                .mhTheme(.standard)
                .mhPresentation(simpleAppearance ? .plain : .automatic)
        case .failure(let error):
            Text(verbatim: error.localizedDescription)
        }
    }

    init(showsPhoto: Bool) {
        self.showsPhoto = showsPhoto
        _result = State(initialValue: Result {
            guard showsPhoto else {
                return try StallyDevelopmentStore.preview()
            }
            guard let url = Bundle.main.url(forResource: "preview-backpack", withExtension: "jpg") else {
                throw CocoaError(.fileReadNoSuchFile)
            }
            return try StallyDevelopmentStore.preview(backpackPhotoData: Data(contentsOf: url))
        })
    }
}
#endif
