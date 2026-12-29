import AppKit
import CryptoKit

let files = FileManager.default
let userHome = files.homeDirectoryForCurrentUser
let support = userHome.appendingPathComponent("Library/Application Support")
let astris = userHome.appendingPathComponent("Library/Containers/V380-Ori.Astris/Data/Library")
let astrisCache = astris.appendingPathComponent("Caches/Astris/Library")
func exists(_ path: String) -> Bool { files.fileExists(atPath: path) }
func appName(_ path: String) -> String {
    URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
}

// Keep the original string representation for existing library.json files.
struct SystemID: RawRepresentable, Hashable, Codable, Identifiable {
    let rawValue: String
    static let builtIns: [SystemID] = [
        .wii, .nintendo, .gc, .mac, .snes, .gba, .nes, .n64, .ds, .psp, .ps1, .ps2, .wiiu, .threeDS, .genesis,
    ]
    static let wii = SystemID(rawValue: "wii")
    static let nintendo = SystemID(rawValue: "nintendo")
    static let gc = SystemID(rawValue: "gc")
    static let mac = SystemID(rawValue: "mac")
    static let snes = SystemID(rawValue: "snes")
    static let gba = SystemID(rawValue: "gba")
    static let nes = SystemID(rawValue: "nes")
    static let n64 = SystemID(rawValue: "n64")
    static let ds = SystemID(rawValue: "ds")
    static let psp = SystemID(rawValue: "psp")
    static let ps1 = SystemID(rawValue: "ps1")
    static let ps2 = SystemID(rawValue: "ps2")
    static let wiiu = SystemID(rawValue: "wiiu")
    static let threeDS = SystemID(rawValue: "threeDS")
    static let genesis = SystemID(rawValue: "genesis")
    var id: String { rawValue }
    var name: String {
        switch self {
        case .wii: return "Nintendo Wii"
        case .nintendo: return "Nintendo Switch"
        case .gc: return "Nintendo GameCube"
        case .mac: return "Mac"
        case .snes: return "Super Nintendo"
        case .gba: return "Game Boy Advance"
        case .nes: return "Nintendo NES"
        case .n64: return "Nintendo 64"
        case .ds: return "Nintendo DS"
        case .psp: return "PlayStation Portable"
        case .ps1: return "PlayStation"
        case .ps2: return "PlayStation 2"
        case .wiiu: return "Nintendo Wii U"
        case .threeDS: return "Nintendo 3DS"
        case .genesis: return "Mega Drive"
        default: return rawValue
        }
    }
    var short: String {
        switch self {
        case .wii: return "Wii"
        case .nintendo: return "Switch"
        case .gc: return "GameCube"
        case .gba: return "GBA"
        case .psp: return "PSP"
        case .nes: return "NES"
        case .snes: return "SNES"
        default: return name
        }
    }
    var art: String {
        switch self {
        case .wii, .ds, .wiiu, .nes: return "wii"
        case .nintendo, .gba, .threeDS, .n64: return "switch"
        case .gc, .snes, .genesis: return "gc"
        default: return "mac"
        }
    }
    var formats: [String] {
        let types: String
        switch self {
        case .wii: types = "rvz wbfs iso wia wad ciso gcz dol elf"
        case .gc: types = "gcm rvz iso wia ciso gcz tgc"
        case .nintendo: types = "xci nsp nsz xcz nro nso"
        case .mac: types = "app"
        case .snes: types = "smc sfc fig"
        case .gba: types = "gba gb gbc"
        case .nes: types = "nes fds"
        case .n64: types = "n64 z64 v64"
        case .ds: types = "nds dsi"
        case .psp: types = "iso cso pbp"
        case .ps1: types = "chd cue m3u pbp img"
        case .ps2: types = "iso chd cso bin"
        case .wiiu: types = "wua wud wux rpx"
        case .threeDS: types = "3ds cci cxi 3dsx"
        case .genesis: types = "gen md smd"
        default: return []
        }
        return types.components(separatedBy: " ")
    }
    var apps: [String] {
        switch self {
        case .wii, .gc: return ["Dolphin", "Dolphin Emulator"]
        case .nintendo: return ["Astris", "Ryujinx", "Eden", "Citron", "Sudachi"]
        case .mac: return []
        case .gba: return ["mGBA", "OpenEmu"]
        case .snes: return ["Snes9x", "OpenEmu"]
        case .ds: return ["melonDS", "DeSmuME", "OpenEmu"]
        case .psp: return ["PPSSPP", "OpenEmu"]
        case .ps1: return ["DuckStation", "OpenEmu"]
        case .ps2: return ["PCSX2", "AetherSX2"]
        case .wiiu: return ["Cemu"]
        case .threeDS: return ["Azahar", "Citra"]
        case .nes, .n64, .genesis: return ["OpenEmu"]
        default: return []
        }
    }
    func matches(_ path: String) -> Bool {
        let key = appName(path).lowercased()
        return apps.contains { key == $0.lowercased() || key.hasPrefix($0.lowercased() + "-") }
    }
}

struct NavigationConfig: Codable, Equatable {
    var keys: [String: UInt16] = [:]
    var labels: [String: String] = [:]
    var buttons: [String: String] = [:]
    var stick = true
    var deadZone = 0.56
    var repeatDelay = 135.0
}
enum PlatformState: String, Codable {
    case disabled
    case legacyRemoved = "removed"
}
struct CustomPlatform: Codable, Equatable {
    let name: String
    let formats: [String]

    static func parseFormats(_ input: String) -> [String]? {
        let tokens = input.lowercased().split { $0.isWhitespace || ",;".contains($0) }
        guard !tokens.isEmpty else { return nil }
        var formats: [String] = []
        for token in tokens {
            let ext = String(token.hasPrefix(".") ? token.dropFirst() : token)
            guard !ext.isEmpty, ext != "app",
                ext.allSatisfy({ $0.isLetter || $0.isNumber || "-_+".contains($0) })
            else { return nil }
            if !formats.contains(ext) { formats.append(ext) }
        }
        return formats
    }
}

struct CoverCredit: Codable, Equatable {
    let pack: String
    let authors: [String]
    var byline: String { authors.joined(separator: ", ") }
}

struct Settings: Codable {
    var customPlatforms: [String: CustomPlatform]?
    // Store the remaining built-in catalog only after a built-in is deleted.
    var builtInPlatforms: [SystemID]?
    var builtIns: [SystemID] { builtInPlatforms ?? SystemID.builtIns }
    func containsPlatform(_ s: SystemID) -> Bool {
        customPlatforms?[s.id] != nil || builtIns.contains(s)
    }
    mutating func deletePlatform(_ s: SystemID) {
        if builtIns.contains(s) { builtInPlatforms = builtIns.filter { $0 != s } }
        customPlatforms?[s.id] = nil
        platformStates?[s.id] = nil
        selected[s.id] = nil
        manual.removeAll { $0 == s }
        setWallpaper(nil, for: s)
        directArgs[s.id] = nil
        targets = targets.filter { $0.value != s }
        if platform == s { platform = systems.first ?? .wii }
    }
    mutating func migrateRemovedPlatforms() {
        for (key, state) in platformStates ?? [:] where state == .legacyRemoved {
            deletePlatform(SystemID(rawValue: key))
        }
    }
    var systems: [SystemID] {
        let custom = (customPlatforms ?? [:]).sorted {
            $0.value.name.localizedStandardCompare($1.value.name) == .orderedAscending
        }
        return builtIns + custom.map { SystemID(rawValue: $0.key) }
    }
    func name(_ s: SystemID) -> String { customPlatforms?[s.id]?.name ?? s.name }
    func short(_ s: SystemID) -> String { customPlatforms?[s.id]?.name ?? s.short }
    func formats(_ s: SystemID) -> [String] { customPlatforms?[s.id]?.formats ?? s.formats }

    // Absent in legacy libraries. An override also takes precedence over a newly detected emulator.
    var platformStates: [String: PlatformState]?

    var language: String? = "en"
    var navigation: NavigationConfig?
    var candyTheme: String?
    var folders: [String] = []
    var selected: [String: String] = [:]
    var extra: [String] = []
    var manual: [SystemID] = []
    var targets: [String: SystemID] = [:]
    var archived: Set<String>?
    var interfaceSounds: Bool?
    var favorites: Set<String> = []
    var last: [String: Date] = [:]
    var platform = SystemID.wii
    var directArgs: [String: String] = [:]
    var covers: [String: String] = [:]
    var wallpapers: [String: String] = [:]
    var coverCredits: [String: CoverCredit]?
    mutating func setWallpaper(_ path: String?, for system: SystemID, credit: CoverCredit? = nil) {
        wallpapers[system.id] = path
        if credit != nil && coverCredits == nil { coverCredits = [:] }
        coverCredits?[system.id] = path == nil ? nil : credit
    }
    static let location = support.appendingPathComponent("OrbitLauncher/library.json")
    static func read() -> Settings {
        if let data = try? Data(contentsOf: location),
            let saved = try? JSONDecoder().decode(Self.self, from: data)
        {
            return saved
        }
        var initial = Settings()
        initial.folders = Library.suggestedFolders()
        return initial
    }
    func save() throws {
        try files.createDirectory(
            at: Self.location.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: Self.location, options: .atomic)
    }
}

struct Game: Identifiable, Equatable {
    let path: String
    var id: String { path }
    let system: SystemID
    let name: String
    let cover: String?
    var ext: String { URL(fileURLWithPath: path).pathExtension.uppercased() }
}

struct Library {
    var games: [Game] = []
    var issues: [String] = []
    var apps: [String] = []

    static func suggestedFolders() -> [String] {
        var results = [String]()
        let prefs = astris.appendingPathComponent("Preferences/V380-Ori.Astris.plist")
        if let data = try? Data(contentsOf: prefs),
            let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let bookmarks = dict["LibraryBookmarks"] as? [String: Any]
        {
            for key in bookmarks.keys {
                if let url = URL(string: key), url.isFileURL { results.append(url.path) }
            }
        }
        if let ini = try? String(
            contentsOf: support.appendingPathComponent("Dolphin/Config/Dolphin.ini"), encoding: .utf8)
        {
            for line in ini.components(separatedBy: .newlines)
            where line.range(of: "^ISOPath[0-9]+\\s*=", options: .regularExpression) != nil {
                results.append(
                    line.split(separator: "=", maxSplits: 1).last.map {
                        $0.trimmingCharacters(in: .whitespaces)
                    }
                        ?? "")
            }
        }
        for app in ["Ryujinx", "ryujinx"] {
            if let data = try? Data(contentsOf: support.appendingPathComponent(app + "/Config.json")),
                let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                let paths = obj["game_dirs"] as? [String]
            {
                results += paths
            }
        }
        let roots = results.filter { $0.hasPrefix("/") && $0 != "/" && $0 != userHome.path }
        return Array(Set(roots)).sorted()
    }
    static func discover(_ settings: Settings) -> [String] {
        var found = Set(settings.extra.filter(exists))
        for root in [URL(fileURLWithPath: "/Applications"), userHome.appendingPathComponent("Applications")] {
            guard
                let items = files.enumerator(
                    at: root, includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles, .skipsPackageDescendants])
            else { continue }
            for case let url as URL in items {
                if items.level > 2 { items.skipDescendants() }
                if url.pathExtension == "app", SystemID.builtIns.contains(where: { $0.matches(url.path) }) {
                    found.insert(url.path)
                }
            }
        }
        for id in [
            "org.dolphin-emu.dolphin", "V380-Ori.Astris", "org.openemu.OpenEmu", "org.ryujinx.Ryujinx",
            "org.ppsspp.ppsspp",
        ] {
            if let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id),
                !app.path.hasPrefix("/Volumes/") || !found.contains(where: { appName($0) == appName(app.path) })
            {
                found.insert(app.path)
            }
        }
        return found.sorted()
    }
    static func system(
        for u: URL, forced: SystemID?, available: [SystemID], settings: Settings, types: [SystemID]
    )
        -> SystemID?
    {
        let ext = u.pathExtension.lowercased()
        if let forced { return types.contains(forced) ? forced : nil }
        // Check shared disc headers even when only one of the two platforms remains.
        if types.contains(.gc) || types.contains(.wii),
            SystemID.gc.formats.contains(ext), SystemID.wii.formats.contains(ext),
            let handle = try? FileHandle(forReadingFrom: u)
        {
            defer { try? handle.close() }
            if let bytes = try? handle.read(upToCount: 128) {
                for offset in [0, 88] where bytes.count >= offset + 32 {
                    if bytes[offset + 24..<offset + 28].elementsEqual([0x5d, 0x1c, 0x9e, 0xa3]) {
                        return types.contains(.wii) ? .wii : nil
                    }
                    if bytes[offset + 28..<offset + 32].elementsEqual([0xc2, 0x33, 0x9f, 0x3d]) {
                        return types.contains(.gc) ? .gc : nil
                    }
                }
            }
        }
        guard types.count > 1 else { return types.first }
        let folders = u.deletingLastPathComponent().path.lowercased().components(separatedBy: "/")
        // Shared extensions must not silently move existing games to a new platform.
        for folder in folders.reversed() {
            if let match = types.first(where: { settings.customPlatforms?[$0.id]?.name.lowercased() == folder })
            {
                return match
            }
        }
        let builtIns = types.filter { settings.customPlatforms?[$0.id] == nil }
        for type in builtIns {
            if folders.contains(where: { $0 == type.rawValue || $0.contains(type.short.lowercased()) }) {
                return type
            }
        }
        if ext == "iso" { return [.ps2, .psp].first { available.contains($0) } }
        return builtIns.first { available.contains($0) } ?? builtIns.first
    }
    static func scan(_ cfg: Settings) -> Library {
        var lib = Library()
        lib.apps = discover(cfg)
        let available = cfg.builtIns.filter { s in lib.apps.contains(where: s.matches) }
        var byExtension: [String: [SystemID]] = [:]
        for s in cfg.systems {
            for ext in cfg.formats(s) { byExtension[ext, default: []].append(s) }
        }
        var index = [String: [String: Any]]()
        if let data = try? Data(contentsOf: astrisCache.appendingPathComponent("index.json")),
            let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let entries = dict["entries"] as? [String: [String: Any]]
        {
            index = entries
        }
        var seen = Set<String>()
        for path in cfg.folders.sorted(by: { $0.count > $1.count }) {
            let root = URL(fileURLWithPath: path)
            var failed = false
            guard
                let items = files.enumerator(
                    at: root,
                    includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .isDirectoryKey],
                    options: [.skipsPackageDescendants, .skipsHiddenFiles],
                    errorHandler: { _, _ in
                        failed = true
                        return true
                    })
            else {
                lib.issues.append(path)
                continue
            }
            for case let u as URL in items {
                let ext = u.pathExtension.lowercased()
                let leaf = u.lastPathComponent
                if leaf.hasSuffix("_build") || ["node_modules", "__MACOSX"].contains(leaf) {
                    items.skipDescendants()
                    continue
                }
                guard
                    let attrs = try? u.resourceValues(forKeys: [
                        .isSymbolicLinkKey, .isRegularFileKey, .isDirectoryKey,
                    ]), attrs.isSymbolicLink != true
                else { continue }
                if ext == "app" { items.skipDescendants() }
                guard attrs.isRegularFile == true || (ext == "app" && attrs.isDirectory == true),
                    seen.insert(u.path).inserted,
                    let system = system(
                        for: u, forced: cfg.targets[path], available: available, settings: cfg,
                        types: byExtension[ext] ?? [])
                else { continue }
                var name = u.deletingPathExtension().lastPathComponent
                var cover: String?
                if system == .mac {
                    guard let app = Bundle(url: u), app.executableURL != nil,
                        cfg.targets[path] == .mac || app.bundleIdentifier?.hasPrefix("org.nxnative.") == true
                            || app.infoDictionary?["LSApplicationCategoryType"] as? String
                                == "public.app-category.games"
                    else { continue }
                    name = app.infoDictionary?["CFBundleDisplayName"] as? String ?? name
                    cover = app.url(forResource: "AppIcon", withExtension: "icns")?.path
                } else if system == .nintendo {
                    if let game = index[u.path]?["game"] as? [String: Any] {
                        name = game["title"] as? String ?? name
                        let key = SHA256.hash(data: Data(u.path.utf8)).prefix(16).map {
                            String(format: "%02x", $0)
                        }.joined()
                        let icon = astrisCache.appendingPathComponent("icons/\(key).bin").path
                        if exists(icon) { cover = icon }
                    } else if index[u.path]?["contentTitleId"] != nil
                        || name.range(
                            of: #"(?i)(\b(update|dlc|patch|upd)\b|\bv[1-9][0-9]{4,}\b|[0-9a-f]{13}800\])"#,
                            options: .regularExpression) != nil
                    {
                        continue
                    }
                }
                if system == .ps2 && ext == "bin"
                    && exists(u.deletingPathExtension().appendingPathExtension("cue").path)
                {
                    continue
                }
                if cover == nil {
                    cover = ["jpg", "png", "jpeg", "webp"].map {
                        u.deletingPathExtension().appendingPathExtension($0).path
                    }.first(where: exists)
                }
                lib.games.append(Game(path: u.path, system: system, name: name, cover: cover))
            }
            if failed { lib.issues.append(path) }
        }
        lib.games.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return lib
    }
}

enum Launch: Equatable {
    case native(URL)
    case document(URL, URL)
    case command(URL, [String])
    static func plan(_ game: Game, app: String, template: String?) -> Launch {
        let url = URL(fileURLWithPath: game.path)
        let target = URL(fileURLWithPath: app)
        if game.system == .mac { return .native(url) }
        if let template, template.contains("{jogo}") || template.contains("{game}") {
            return .command(
                target,
                template.components(separatedBy: "\n").filter { !$0.isEmpty }.map {
                    $0.replacingOccurrences(of: "{game}", with: "{jogo}").replacingOccurrences(
                        of: "{jogo}", with: game.path)
                })
        }
        let label = appName(app).lowercased()
        if label.hasPrefix("dolphin") { return .command(target, ["-b", "-e", game.path]) }
        if label.hasPrefix("pcsx2") { return .command(target, ["-batch", game.path]) }
        if label.hasPrefix("cemu") { return .command(target, ["-g", game.path]) }
        if [
            "ryujinx", "ppsspp", "duckstation", "azahar", "citra", "eden", "sudachi", "citron", "mgba",
            "melonds",
            "aethersx2",
        ].contains(where: label.hasPrefix) {
            return .command(target, [game.path])
        }
        return .document(url, target)
    }
    func run(completion: @escaping (Error?) -> Void) {
        let conf = NSWorkspace.OpenConfiguration()
        conf.activates = true
        switch self {
        case .native(let game):
            NSWorkspace.shared.openApplication(at: game, configuration: conf) { _, err in completion(err) }
        case .document(let file, let app):
            NSWorkspace.shared.open([file], withApplicationAt: app, configuration: conf) { _, err in
                completion(err)
            }
        case .command(let app, let args):
            conf.arguments = args
            conf.createsNewApplicationInstance = true
            NSWorkspace.shared.openApplication(at: app, configuration: conf) { _, err in completion(err) }
        }
    }
}
