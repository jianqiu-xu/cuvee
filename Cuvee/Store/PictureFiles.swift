import Foundation
import UIKit

enum PictureStoreError: Error {
    case missingBottle
    case couldNotSave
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

    func writePhoto(_ id: UUID, type: WinePhotoType, jpeg: Data) throws -> String {
        let relative = "Photos/\(id.uuidString)/\(type.rawValue)-\(UUID()).jpg"
        try write(jpeg, relative: relative)
        return relative
    }

    func data(relative: String) -> Data? {
        guard let url = try? fileURL(relative) else { return nil }
        return try? Data(contentsOf: url)
    }

    enum Removal: Hashable {
        case folder(UUID)
        case photo(UUID, String)
    }

    func clean(_ removals: Set<Removal>, keeping referenced: Set<String>) throws {
        for removal in removals {
            switch removal {
            case .folder(let id):
                let folder = "Photos/\(id.uuidString)/"
                guard !referenced.contains(where: { $0.hasPrefix(folder) }) else { continue }
                try removeIfPresent(fileURL(folder))
            case .photo(let id, let name):
                let folder = "Photos/\(id.uuidString)/"
                guard !referenced.contains(name), name.hasPrefix(folder),
                      !name.dropFirst(folder.count).contains("/"), name.hasSuffix(".jpg") else { continue }
                try removeIfPresent(fileURL(name))
            }
        }
    }

    private func removeIfPresent(_ url: URL) throws {
        do { try fileManager.removeItem(at: url) }
        catch CocoaError.fileNoSuchFile { return }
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
        guard relative.hasPrefix("Photos/"), !relative.contains("..") else {
            throw PictureStoreError.couldNotSave
        }
        return directory.appending(path: relative)
    }
}
