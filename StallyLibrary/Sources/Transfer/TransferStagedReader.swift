import Darwin
import Foundation
import MHFilePackage
import Synchronization

enum TransferStagedReader {
    static func read(_ url: URL) async throws -> TransferArchive {
        guard url.isFileURL, !url.path.utf8.contains(0) else {
            throw TransferError.invalidFile
        }
        let accessible = url.startAccessingSecurityScopedResource()
        defer {
            if accessible { url.stopAccessingSecurityScopedResource() }
        }
        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isSymbolicLink != true else {
            throw TransferError.invalidFile
        }
        if values.isDirectory == true {
            return try await readPackage(url)
        }
        return try await TransferFileOperations.readRecords(readJSON(url))
    }

    private static func readPackage(_ url: URL) async throws -> TransferArchive {
        let budget = TransferBudget.current
        let package = try budget.filePackage()
        // Validate before opening assets and retain the decoded graph for review.
        let decoded = Mutex<TransferManifest?>(nil)
        let snapshot: MHFilePackage.StagedSnapshot
        do {
            snapshot = try await package.stage(at: url) { bytes in
                let manifest = try TransferCodec.decode(bytes, budget: budget)
                let references = try manifest.itemPhotos.compactMap { try reference(for: $0.image) }
                let size = references.reduce(0) { $0 + ($1.byteCount ?? 0) }
                try TransferStaging.checkSpace(bytes: size, at: .temporaryDirectory)
                decoded.withLock { $0 = manifest }
                return references
            }
        } catch MHFilePackage.Failure.limitExceeded {
            throw TransferError.limitExceeded
        } catch is MHFilePackage.Failure {
            throw TransferError.invalidFile
        }
        guard let manifest = decoded.withLock({ $0 }) else {
            throw TransferError.invalidFile
        }
        guard !snapshot.files.isEmpty else {
            return .init(manifest: manifest, media: [:])
        }
        let archive = TransferArchive(manifest: manifest, snapshot: snapshot)
        for photo in manifest.itemPhotos {
            try Task.checkCancellation()
            if let path = photo.image.path {
                try autoreleasepool {
                    let data = try archive.imageData(path: path)
                    guard try path.hasSuffix(".\(TransferMedia.fileExtension(data))") else {
                        throw TransferError.invalidFile
                    }
                }
            }
        }
        return archive
    }

    private static func reference(for image: TransferImage) throws -> MHFilePackage.Reference? {
        guard let path = image.path, let hex = image.sha256, let count = image.byteCount else {
            return nil
        }
        let digitsPerByte = 2
        let hexadecimalRadix = 16
        var digest = Data()
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: digitsPerByte)
            guard let byte = UInt8(hex[index..<next], radix: hexadecimalRadix) else {
                throw TransferError.invalidFile
            }
            digest.append(byte)
            index = next
        }
        return .init(path: path, byteCount: count, sha256: digest)
    }

    private static func readJSON(_ url: URL) throws -> Data {
        var coordinationError: NSError?
        var result: Result<Data, any Error>?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinated in
            result = Result { try readRegularFile(coordinated, limit: TransferBudget.current.jsonBytes) }
        }
        try Task.checkCancellation()
        if let coordinationError { throw coordinationError }
        guard let result else { throw TransferError.invalidFile }
        return try result.get()
    }

    private static func readRegularFile(_ url: URL, limit: Int) throws -> Data {
        let descriptor = open(url.path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK)
        guard descriptor >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        let reader = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        var info = stat()
        guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
            throw TransferError.invalidFile
        }
        guard info.st_size <= limit else { throw TransferError.limitExceeded }
        let staging = try TransferStaging()
        let filename = StallyDataContract.manifestFilename
        try TransferStaging.checkSpace(bytes: Int(info.st_size), at: staging.directory)
        let destination = staging.directory.appending(path: filename)
        let output = open(destination.path, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, mode_t(0o600))
        guard output >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        let writer = FileHandle(fileDescriptor: output, closeOnDealloc: true)
        let chunkSize = 65_536
        var remaining = limit
        while true {
            try Task.checkCancellation()
            let count = try autoreleasepool {
                guard let chunk = try reader.read(upToCount: min(chunkSize, remaining + 1)), !chunk.isEmpty else {
                    return 0
                }
                guard chunk.count <= remaining else { throw TransferError.limitExceeded }
                try writer.write(contentsOf: chunk)
                return chunk.count
            }
            if count == 0 { break }
            remaining -= count
        }
        try writer.close()
        return try staging.data(path: filename)
    }
}
