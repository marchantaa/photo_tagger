import AppKit
import ImageIO

/// Finds and caches small preview images from the Photos library's derivatives folder.
/// Shared by the Tag selection strip and the Filters preview. Read-only: it only opens files.
@MainActor
final class ThumbnailLoader {
    private var cache: [String: NSImage] = [:]   // asset UUID → image
    private var cachedLibraryPath: String?
    private let cacheLimit = 300

    /// `id` may be a bare asset UUID ("ABC-123") or a Photos media item id ("ABC-123/L0/001").
    func thumbnail(for id: String, libraryPath: String) -> NSImage? {
        guard PhotosBoundaryAudit.permit(.thumbnail) else { return nil }
        if libraryPath != cachedLibraryPath {
            cache.removeAll()
            cachedLibraryPath = libraryPath
        }
        let uuid = Self.assetUUID(from: id)
        guard !uuid.isEmpty else { return nil }
        if let img = cache[uuid] { return img }

        for path in Self.candidatePaths(uuid: uuid, libraryPath: libraryPath) {
            if FileManager.default.fileExists(atPath: path), let img = NSImage(contentsOfFile: path) {
                if cache.count > cacheLimit { cache.removeAll() }
                cache[uuid] = img
                return img
            }
        }
        return nil
    }

    /// Decode selection previews away from the main actor. The caller swaps the
    /// selection and its ready thumbnails together after checking the input generation.
    func prepare(selection: [SelectedItem], libraryPath: String) async -> [SelectionThumbnail] {
        guard PhotosBoundaryAudit.permit(.thumbnail) else { return [] }
        if libraryPath != cachedLibraryPath {
            cache.removeAll()
            cachedLibraryPath = libraryPath
        }
        let selected = Array(selection.prefix(8))
        let missing = selected.filter { cache[Self.assetUUID(from: $0.id)] == nil }.map(\.id)
        let decoded = await Task.detached(priority: .userInitiated) {
            var result: [String: CGImage] = [:]
            for id in missing {
                if Task.isCancelled { break }
                let uuid = Self.assetUUID(from: id)
                for path in Self.candidatePaths(uuid: uuid, libraryPath: libraryPath) {
                    let url = URL(fileURLWithPath: path)
                    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { continue }
                    let options: [CFString: Any] = [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 600,
                        kCGImageSourceShouldCacheImmediately: true
                    ]
                    if let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
                        result[uuid] = image
                        break
                    }
                }
            }
            return result
        }.value
        guard cachedLibraryPath == libraryPath else { return [] }
        for (uuid, image) in decoded {
            if cache.count >= cacheLimit { cache.removeAll() }
            cache[uuid] = NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
        }
        return selected.map {
            SelectionThumbnail(id: $0.id, filename: $0.filename, image: cache[Self.assetUUID(from: $0.id)])
        }
    }

    nonisolated static func assetUUID(from id: String) -> String {
        String(id.split(separator: "/").first ?? "")
    }

    nonisolated static func candidatePaths(uuid: String, libraryPath: String) -> [String] {
        guard let c = uuid.first else { return [] }
        let base = libraryPath + "/resources/derivatives/"
        return [
            "\(c)/\(uuid)_1_105_c.jpeg", "\(c)/\(uuid)_1_102_o.jpeg", "\(c)/\(uuid)_1_100_o.jpeg",
            "\(c)/\(uuid)_1_102_a.jpeg", "\(c)/\(uuid)_4_5005_c.jpeg", "masters/\(c)/\(uuid)_4_5005_c.jpeg",
        ].map { base + $0 }
    }
}
