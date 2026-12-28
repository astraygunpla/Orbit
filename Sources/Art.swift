import AppKit

enum Art {
    static let cache = NSCache<NSString, NSImage>()
    static func read(_ path: String?, refresh: Bool = false) -> NSImage? {
        guard let path else { return nil }
        if !refresh, let hit = cache.object(forKey: path as NSString) { return hit }
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
            let result = NSImage(data: data), result.isValid, result.size.width > 0, result.size.height > 0
        else {
            cache.removeObject(forKey: path as NSString)
            return nil
        }
        cache.countLimit = 60
        cache.setObject(result, forKey: path as NSString)
        return result
    }
    static func named(_ name: String, _ ext: String = "jpg") -> NSImage {
        read(Bundle.main.path(forResource: name, ofType: ext)) ?? NSImage(size: NSSize(width: 1, height: 1))
    }
}
