import StallyLibrary
import SwiftUI

struct ShareItemPreview: View {
    let draft: ItemDraft
    let source: String
    let edit: () -> Void

    var body: some View {
        Form {
            Section("Item") {
                LabeledContent("Name", value: draft.name)
                if !draft.note.isEmpty {
                    LabeledContent("Note", value: draft.note)
                }
                if !draft.representativeURL.isEmpty {
                    LabeledContent("Link", value: draft.representativeURL)
                }
                Button("Edit", action: edit)
                    .accessibilityIdentifier("SharedItemEdit")
            }
            Section {
                DisclosureGroup("Source Text") {
                    Text(verbatim: source)
                        .textSelection(.enabled)
                }
            } footer: {
                Text("Review the Item before creating it. No Marks or periods will be added.")
            }
        }
    }
}
