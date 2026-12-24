import CryptoKit
import ImageIO
import UIKit

actor NewsImageCache {
    static let shared = NewsImageCache()
    typealias Download = @Sendable (URL) async throws -> Data

    private let directory: URL
    private let capacity: Int
    private let download: Download
    private let memory = NSCache<NSURL, UIImage>()
    private var pending: [URL: Task<UIImage?, Never>] = [:]

    init(directory: URL = URL.cachesDirectory.appendingPathComponent("NewsImages", isDirectory: true),
         capacity: Int = 100 * 1024 * 1024,
         download: @escaping Download = { url in
             let request = URLRequest(url: url, timeoutInterval: 15)
             let (data, response) = try await URLSession.shared.data(for: request)
             guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode)
             else { throw URLError(.badServerResponse) }
             return data
         }) {
        self.directory = directory
        self.capacity = capacity
        self.download = download
        memory.totalCostLimit = 40 * 1024 * 1024
    }

    func image(for url: URL, online: Bool) async -> UIImage? {
        if let hit = memory.object(forKey: url as NSURL) { return hit }
        if let task = pending[url] { return await task.value }

        let key = SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
        let file = directory.appendingPathComponent(key)
        if let data = try? Data(contentsOf: file), let image = decode(data) {
            try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: file.path)
            remember(image, for: url)
            return image
        }
        guard online else { return nil }

        let task = Task<UIImage?, Never> {
            guard let data = try? await download(url), let image = decode(data) else { return nil }
            remember(image, for: url)
            if data.count <= capacity {
                do {
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    try data.write(to: file, options: .atomic)
                    trimDisk()
                } catch {
                    // A full disk should not prevent the downloaded image from appearing.
                }
            }
            return image
        }
        pending[url] = task
        defer { pending[url] = nil }
        return await task.value
    }

    private func remember(_ image: UIImage, for url: URL) {
        guard let cg = image.cgImage else { return }
        memory.setObject(image, forKey: url as NSURL, cost: cg.bytesPerRow * cg.height)
    }

    private func decode(_ data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetStatus(source) == .statusComplete else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1280,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        return UIImage(cgImage: thumbnail)
    }

    private func trimDisk() {
        let keys: Set<URLResourceKey> = [.fileSizeKey, .contentModificationDateKey]
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles
        ) else { return }
        let entries = files.compactMap { url -> (url: URL, size: Int, date: Date)? in
            guard let values = try? url.resourceValues(forKeys: keys), let size = values.fileSize else { return nil }
            return (url, size, values.contentModificationDate ?? .distantPast)
        }
        var total = entries.reduce(0) { $0 + $1.size }
        guard total > capacity else { return }
        for entry in entries.sorted(by: { $0.date < $1.date }) {
            if total <= capacity { break }
            if (try? FileManager.default.removeItem(at: entry.url)) != nil { total -= entry.size }
        }
    }
}
