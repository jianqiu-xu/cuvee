import Foundation
import UIKit

enum PictureStoreError: Error {
    case missingBottle
    case missingPlaceholder
    case couldNotSave
}

enum FlatBottleAsset {
    static let name = "FlatBottle"
}

enum ImageEncoding {
    static func jpeg(_ image: UIImage, maxEdge: CGFloat = 2000, quality: CGFloat = 0.85) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, maxEdge / longest)
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return rendered.jpegData(compressionQuality: quality)
    }
}

struct PictureFiles {
    let directory: URL
    private let fileManager = FileManager.default

    func writeOriginal(_ id: UUID, jpeg: Data) throws -> String {
        let relative = "Photos/\(id.uuidString)/original.jpg"
        try write(jpeg, relative: relative)
        return relative
    }

    /// Copies the single bundled flat bottle into this bottle's folder.
    /// If that file is already there, it is left alone. This is not a generator.
    func storeFlatImageOnce(_ id: UUID) throws -> String {
        let relative = "Photos/\(id.uuidString)/flat.png"
        let url = try fileURL(relative)
        if fileManager.fileExists(atPath: url.path) {
            return relative
        }
        guard let data = UIImage(named: FlatBottleAsset.name)?.pngData() else {
            throw PictureStoreError.missingPlaceholder
        }
        try write(data, relative: relative)
        return relative
    }

    func data(relative: String) -> Data? {
        guard let url = try? fileURL(relative) else { return nil }
        return try? Data(contentsOf: url)
    }

    func deleteBottle(_ id: UUID) {
        let url = directory.appending(path: "Photos/\(id.uuidString)", directoryHint: .isDirectory)
        try? fileManager.removeItem(at: url)
    }

    private func write(_ data: Data, relative: String) throws {
        let url = try fileURL(relative)
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url, options: .atomic)
    }

    private func fileURL(_ relative: String) throws -> URL {
        guard !relative.isEmpty, !relative.contains(".."), !relative.hasPrefix("/") else {
            throw PictureStoreError.couldNotSave
        }
        return directory.appending(path: relative)
    }
}
