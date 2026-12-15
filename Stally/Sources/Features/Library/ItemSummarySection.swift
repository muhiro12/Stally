import MHUI
import StallyLibrary
import SwiftUI

struct ItemSummarySection: View {
    @Environment(\.openURL)
    private var openURL
    @Environment(Item.self)
    private var item
    let chooseTags: () -> Void
    @State private var linkFailed = false

    private var tags: [Tag] {
        TagOperations.orderedTags(for: item)
    }

    var body: some View {
        if let note = item.note {
            Section {
                Text(note).mhTextStyle(.body).textSelection(.enabled)
            } header: {
                MHSectionHeader("Note")
            }
        }
        Section {
            if item.isArchived {
                Label("Archived", systemImage: "archivebox")
            }
            if let value = item.representativeURL, let url = URL(string: value) {
                Button {
                    openURL(url) { accepted in
                        linkFailed = !accepted
                    }
                } label: {
                    Text(verbatim: value)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityAddTraits(.isLink)
            }
            Button(action: chooseTags) {
                LabeledContent {
                    if tags.isEmpty {
                        Text("Add Tags")
                    } else {
                        Text(tags.map(\.name).formatted(.list(type: .and)))
                    }
                } label: {
                    Label("Tags", systemImage: "tag")
                }
            }
            .mhForegroundStyle(.primaryText)
        }
        .alert("Could Not Open Link", isPresented: $linkFailed) {
            Button("OK", role: .cancel) {
                linkFailed = false
            }
        } message: {
            Text("The destination could not be opened on this device.")
        }
    }
}
