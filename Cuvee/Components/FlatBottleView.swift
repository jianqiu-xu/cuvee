import SwiftUI
import UIKit

enum FlatBottleImage {
    static func uiImage(filename: String?, data: Data?) -> UIImage? {
        guard let filename, let data else { return nil }
        return ImageCache.shared.image(data: data, key: filename)
    }
}

struct FlatBottleView: View {
    let filename: String?
    let data: Data?

    var body: some View {
        if let image = FlatBottleImage.uiImage(filename: filename, data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .accessibilityLabel("Flat bottle")
        }
    }
}

private final class ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, UIImage>()

    func image(data: Data, key: String) -> UIImage? {
        let cacheKey = key as NSString
        if let cached = cache.object(forKey: cacheKey) {
            return cached
        }
        guard let image = UIImage(data: data) else { return nil }
        cache.setObject(image, forKey: cacheKey)
        return image
    }
}
