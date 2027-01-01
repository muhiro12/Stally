import Foundation
import UniformTypeIdentifiers

/// Loads only the selected text representation of one item provider.
@preconcurrency
@MainActor
public enum ShareItemTextOperations {
    /// Reads a String or UTF-8 text bytes without opening URLs or files.
    public static func text(from provider: NSItemProvider) async throws -> String? {
        let identifier: String
        if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            identifier = UTType.plainText.identifier
        } else if provider.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
            identifier = UTType.text.identifier
        } else {
            return nil
        }
        // The current SDK's object API retains NSString representations; the
        // data representation covers providers that deliver only UTF-8 bytes.
        if provider.canLoadObject(ofClass: String.self) {
            let text: String? = try await withCheckedThrowingContinuation { continuation in
                _ = provider.loadObject(ofClass: String.self) { value, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: value)
                    }
                }
            }
            try Task.checkCancellation()
            if let text {
                return text
            }
        }
        let data: Data? = try await withCheckedThrowingContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: identifier) { value, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: value)
                }
            }
        }
        try Task.checkCancellation()
        return data.flatMap { String(data: $0, encoding: .utf8) }
    }
}
