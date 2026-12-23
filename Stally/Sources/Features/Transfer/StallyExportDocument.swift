import StallyLibrary
import SwiftUI
import UniformTypeIdentifiers

final class StallyExportDocument: WritableDocument {
    enum Contents: Sendable {
        case package(TransferArchive)
        case records(TransferArchive)
    }

    struct Writer: DocumentWriter {
        @concurrent
        func write(
            snapshot: sending Contents,
            to destination: URL,
            previous _: sending Contents?,
            progress _: consuming Subprogress
        ) async throws {
            switch snapshot {
            case .package(let archive):
                try await TransferFileOperations.write(archive, to: destination)
            case .records(let archive):
                try await TransferFileOperations.writeRecords(archive, to: destination)
            }
        }
    }

    #if DEBUG
    nonisolated static let contentType = UTType(
        importedAs: StallyDataContract.fileTypeIdentifier,
        conformingTo: .package
    )
    #else
    nonisolated static let contentType = UTType(
        exportedAs: StallyDataContract.fileTypeIdentifier,
        conformingTo: .package
    )
    #endif

    static var writableContentTypes: [UTType] { [contentType, .json] }

    let contents: Contents
    let suggestedFilename: String

    init(archive: TransferArchive) {
        suggestedFilename = archive.suggestedFilename
        contents = .package(archive)
    }

    init(records: TransferArchive) {
        suggestedFilename = records.suggestedFilename
        contents = .records(records)
    }

    nonisolated func writer(configuration _: sending WriteConfiguration) -> sending Writer { Writer() }

    func snapshot(contentType _: UTType) -> sending Contents {
        contents
    }
}
