import Foundation
import MHFilePackage

/// Immutable record values and operation-owned media, independent of the original provider.
public struct TransferArchive: Sendable {
    private enum Storage: Sendable {
        case memory([String: Data])
        case staged(TransferStaging)
        case imported(MHFilePackage.StagedSnapshot)
    }

    /// Suggested filename without an extension, derived from the timestamp stored in this archive.
    public var suggestedFilename: String {
        MHExportFilename.stem(appName: "Stally", exportedAt: manifest.exportedAt)
    }

    let manifest: TransferManifest
    private let storage: Storage

    init(manifest: TransferManifest, media: [String: Data]) {
        self.manifest = manifest
        storage = .memory(media)
    }

    init(manifest: TransferManifest, staging: TransferStaging) {
        self.manifest = manifest
        storage = .staged(staging)
    }

    init(manifest: TransferManifest, snapshot: MHFilePackage.StagedSnapshot) {
        self.manifest = manifest
        storage = .imported(snapshot)
    }

    func imageData(path: String) throws -> Data {
        switch storage {
        case .memory(let media):
            guard let data = media[path] else { throw TransferError.invalidFile }
            return data
        case .staged(let staging):
            return try staging.data(path: path)
        case .imported(let snapshot):
            guard let url = snapshot.files[path] else {
                throw TransferError.invalidFile
            }
            return try TransferStaging.mappedData(at: url, owner: snapshot)
        }
    }

    /// Compatibility adapter; normal app and Intent exports use the URL writer.
    public func fileWrapper() throws -> FileWrapper {
        let budget = TransferBudget.current
        let package = try budget.filePackage()
        var files: [String: Data] = [:]
        for photo in manifest.itemPhotos {
            if let path = photo.image.path {
                files[path] = try imageData(path: path)
            }
        }
        return try package.fileWrapper(manifest: TransferCodec.encode(manifest, budget: budget), files: files)
    }
}
