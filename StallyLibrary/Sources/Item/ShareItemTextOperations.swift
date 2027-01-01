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
        // Some system share providers advertise NSString conversion but cannot
        // supply it. Fall back only to the selected text representation.
        if provider.canLoadObject(ofClass: String.self),
           let text = try await recoverableText({ try await stringObject(from: provider) }) {
            return text
        }
        if let text = try await recoverableText({ try await stringData(from: provider, identifier: identifier) }) {
            return text
        }

        // System ShareLink providers can return neither an NSString object nor
        // decodable UTF-8 bytes. Preserve the established Share intake contract
        // by loading the same selected text type as Cookle and Incomes.
        let value = try await provider.loadItem(forTypeIdentifier: identifier, options: nil)
        try Task.checkCancellation()
        return value as? String ?? (value as? Data).flatMap { String(data: $0, encoding: .utf8) }
    }

    private static func recoverableText(_ operation: () async throws -> String?) async throws -> String? {
        do {
            let text = try await operation()
            try Task.checkCancellation()
            return text
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try Task.checkCancellation()
            return nil
        }
    }

    private static func stringObject(from provider: NSItemProvider) async throws -> String? {
        try await withCheckedThrowingContinuation { continuation in
            _ = provider.loadObject(ofClass: String.self) { value, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: value)
                }
            }
        }
    }

    private static func stringData(from provider: NSItemProvider, identifier: String) async throws -> String? {
        let data: Data? = try await withCheckedThrowingContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: identifier) { value, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: value)
                }
            }
        }
        return data.flatMap { String(data: $0, encoding: .utf8) }
    }
}
