import Foundation
import Testing
import UniformTypeIdentifiers

@testable import StallyLibrary

@MainActor
struct ShareItemTextOperationsTests {
    @Test
    func stringProviderKeepsSelectedTextExactly() async throws {
        let text = "One Item\nA description"
        let provider = NSItemProvider()
        provider.registerObject(ofClass: String.self, visibility: .all) { completion in
            completion(text, nil)
            return nil
        }
        #expect(try await ShareItemTextOperations.text(from: provider) == text)
    }

    @Test
    func plainTextBytesCanBeDecoded() async throws {
        let text = "日本語のアイテム\n説明"
        let provider = NSItemProvider()
        provider.registerDataRepresentation(
            forTypeIdentifier: UTType.plainText.identifier, visibility: .all
        ) { completion in
            completion(Data(text.utf8), nil)
            return nil
        }
        #expect(try await ShareItemTextOperations.text(from: provider) == text)
    }

    @Test
    func failedStringConversionCanUseSelectedTextBytes() async throws {
        let text = "A source-backed Item"
        let provider = NSItemProvider()
        provider.registerObject(ofClass: String.self, visibility: .all) { completion in
            completion(nil, CocoaError(.fileReadInapplicableStringEncoding))
            return nil
        }
        provider.registerDataRepresentation(
            forTypeIdentifier: UTType.plainText.identifier, visibility: .all
        ) { completion in
            completion(Data(text.utf8), nil)
            return nil
        }
        #expect(try await ShareItemTextOperations.text(from: provider) == text)
    }

    @Test(arguments: [UTType.url.identifier, UTType.fileURL.identifier, UTType.image.identifier])
    func nonTextAttachmentNeverLoadsAsText(_ identifier: String) async throws {
        let provider = NSItemProvider()
        provider.registerDataRepresentation(
            forTypeIdentifier: identifier, visibility: .all
        ) { completion in
            Issue.record("Non-text representation should not be loaded")
            completion(Data("https://example.com".utf8), nil)
            return nil
        }
        #expect(try await ShareItemTextOperations.text(from: provider) == nil)
    }
}
