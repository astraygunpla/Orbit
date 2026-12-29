import AppKit
import CryptoKit
import ImageIO

// The public gallery uses this repository for its index and artwork. Only the
// index travels with Orbit. A platform's games and folder names stay local.
struct GalleryCover: Identifiable {
    let url: URL
    let credit: CoverCredit
    let generic: Bool
    var id: URL { url }
}

struct GalleryPack: Decodable {
    let folder: String
    let title: String
    let authors: [String]
    let images: [String: String]

    static let source = URL(string: "https://daijishou.github.io/Gallery/")!
    private static let root = URL(
        string: "https://raw.githubusercontent.com/TapiocaFox/Daijishou/main/themes/platform_wallpapers_packs/")!
    static let catalog: [GalleryPack] = {
        guard let file = Bundle.main.url(forResource: "Gallery", withExtension: "json"),
            let data = try? Data(contentsOf: file)
        else { return [] }
        return (try? JSONDecoder().decode([Self].self, from: data)) ?? []
    }()

    static func key(_ system: SystemID, name: String) -> String {
        let aliases = ["nintendo": "switch", "ds": "nds", "ps1": "psx", "threeDS": "3ds"]
        if SystemID.builtIns.contains(system) { return aliases[system.id] ?? system.id }
        let key = name.lowercased().filter { $0.isLetter || $0.isNumber }
        return [
            "segadreamcast": "dreamcast", "nintendoswitch": "switch", "gamecube": "gc",
            "nintendogamecube": "gc", "nintendods": "nds", "nintendo3ds": "3ds", "megadrive": "genesis",
            "segagenesis": "genesis", "playstation": "psx", "ps1": "psx", "playstation2": "ps2",
            "gameboy": "gb", "gameboycolor": "gbc", "gameboyadvance": "gba", "segasaturn": "saturn",
            "nintendowii": "wii", "nintendo64": "n64", "supernintendo": "snes",
        ][key] ?? key
    }

    func cover(for key: String) -> GalleryCover? {
        let exact = images[key]
        guard let file = exact ?? images["*"], !authors.isEmpty else { return nil }
        let url = Self.root.appendingPathComponent(folder).appendingPathComponent(file)
        guard url.standardized.absoluteString.hasPrefix(Self.root.absoluteString),
            ["jpg", "png", "jpeg"].contains(url.pathExtension.lowercased())
        else { return nil }
        return GalleryCover(url: url, credit: CoverCredit(pack: title, authors: authors), generic: exact == nil)
    }
    static func covers(for key: String, in catalog: [GalleryPack] = catalog) -> [GalleryCover] {
        let covers = catalog.compactMap { $0.cover(for: key) }
        // Let different artists appear before alternate versions of the same set.
        return [false, true].flatMap { generic -> [GalleryCover] in
            let group = covers.filter { $0.generic == generic }
            var authors = Set<String>()
            var rest = [GalleryCover]()
            let first = group.filter {
                if authors.insert($0.credit.byline).inserted { return true }
                rest.append($0)
                return false
            }
            return first + rest
        }
    }
}

struct GalleryImage {
    let cover: GalleryCover
    let data: Data
    let thumbnail: CGImage

    init(_ cover: GalleryCover, bytes: Data) throws {
        guard bytes.count <= 24 * 1024 * 1024,
            let source = CGImageSourceCreateWithData(bytes as CFData, nil),
            let type = CGImageSourceGetType(source) as String?, ["public.png", "public.jpeg"].contains(type),
            let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = info[kCGImagePropertyPixelWidth] as? Int,
            let height = info[kCGImagePropertyPixelHeight] as? Int,
            width > 0, height > 0, width <= 12000, height <= 12000, width * height <= 50_000_000,
            let thumb = CGImageSourceCreateThumbnailAtIndex(
                source, 0,
                [
                    kCGImageSourceThumbnailMaxPixelSize: 640,
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceShouldCacheImmediately: true,
                ] as CFDictionary)
        else { throw URLError(.cannotDecodeContentData) }
        self.cover = cover
        self.data = bytes
        self.thumbnail = thumb
    }

    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 40
        config.httpMaximumConnectionsPerHost = 4
        config.urlCache = URLCache(
            memoryCapacity: 16 << 20, diskCapacity: 150 << 20,
            directory: files.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent(
                "OrbitGallery"))
        return URLSession(configuration: config)
    }()
    static func load(_ cover: GalleryCover) async throws -> Self {
        let request = URLRequest(url: cover.url, cachePolicy: .returnCacheDataElseLoad)
        let (url, response) = try await session.download(for: request)
        try Task.checkCancellation()
        guard (response as? HTTPURLResponse)?.statusCode == 200, response.url?.scheme == "https",
            response.url?.host == cover.url.host,
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 24 << 20
        else { throw URLError(.badServerResponse) }
        return try Self(cover, bytes: Data(contentsOf: url))
    }
    // Save the original only on Done. The chosen file survives URL cache eviction.
    func save(
        in directory: URL = Settings.location.deletingLastPathComponent().appendingPathComponent("Wallpapers")
    ) throws -> String {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let key = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        let file = directory.appendingPathComponent(key).appendingPathExtension(cover.url.pathExtension)
        try data.write(to: file, options: .atomic)
        return file.path
    }
}
