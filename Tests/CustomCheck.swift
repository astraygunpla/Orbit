import AppKit

@main
struct CustomCheck {
    @MainActor static func main() async throws {
        let builtIn = try JSONDecoder().decode(SystemID.self, from: Data("\"threeDS\"".utf8))
        let encoded = try JSONEncoder().encode(builtIn)
        precondition(builtIn == .threeDS && String(decoding: encoded, as: UTF8.self) == "\"threeDS\"")
        precondition(CustomPlatform.parseFormats(" .GDI, cdi CHD; .chd ") == ["gdi", "cdi", "chd"])
        for invalid in ["", " , ", "*.iso", ".app", "../rom", ".gdi ."] {
            precondition(CustomPlatform.parseFormats(invalid) == nil)
        }

        let base = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let folder = base.appendingPathComponent("disc games")
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: base) }
        for file in ["Racer.CHD", "Game.cdi", "Other.sfc"] {
            try Data().write(to: folder.appendingPathComponent(file))
        }
        try Data().write(to: base.appendingPathComponent("Adventure.gdi"))
        try Data().write(to: base.appendingPathComponent("Another.chd"))
        var legacy = Settings()
        legacy.folders = [base.path]
        legacy.targets = [folder.path: .ps1]
        let data = try JSONEncoder().encode(legacy)
        let old = try JSONDecoder().decode(Settings.self, from: data)
        precondition(old.targets[folder.path] == .ps1 && old.customPlatforms == nil)
        var saved = Data()
        let m = Model(settings: old, persist: { saved = try JSONEncoder().encode($0) })
        m.newPlatform()
        let id = m.editingPlatform!
        for name in [" ", "wii", " MAC ", "Nintendo Wii"] {
            precondition(!m.savePlatform(id, name: name, extensions: "gdi", emulator: nil, folder: nil))
        }
        precondition(saved.isEmpty)
        let app = "/Applications/Test Emulator.app"
        precondition(
            m.savePlatform(
                id, name: " Dreamcast ", extensions: "gdi, .CDI chd", emulator: app, folder: folder.path))
        while m.scanning { try await Task.sleep(for: .milliseconds(20)) }
        precondition(m.active == id && m.expandedPlatform == id && m.platforms.contains(id))
        precondition(m.prefs.name(id) == "Dreamcast" && m.prefs.selected[id.id] == app)
        precondition(m.titles(id).count == 3 && m.library.games.count == 4)
        precondition(m.library.games.first(where: { $0.name == "Another" })?.system != id)
        let game = m.titles(id).first { $0.name == "Racer" }!
        let plan = Launch.plan(game, app: app, template: "--play\n{game}")
        precondition(plan == .command(URL(fileURLWithPath: app), ["--play", game.path]))
        m.favorite(game)
        m.go(.stars, id)
        m.search = "dream"
        precondition(m.visible == [game])
        m.prefs.wallpapers[id.id] = "cover.png"
        m.prefs.directArgs[id.id] = "{game}"
        precondition(
            m.savePlatform(id, name: "Sega Dreamcast", extensions: "gdi, chd", emulator: app, folder: nil))
        while m.scanning { try await Task.sleep(for: .milliseconds(20)) }
        precondition(
            m.titles(id).count == 2 && m.prefs.wallpapers[id.id] == "cover.png"
                && m.prefs.directArgs[id.id] == "{game}")
        var persisted = Data()
        let restore = Model(settings: try JSONDecoder().decode(Settings.self, from: saved)) {
            persisted = try JSONEncoder().encode($0)
        }
        restore.library = Library.scan(restore.prefs)
        precondition(restore.prefs.name(id) == "Sega Dreamcast" && restore.prefs.targets[folder.path] == id)
        precondition(restore.platformNameTaken("sega dreamcast", except: .mac))
        restore.setEnabled(id, false)
        precondition(!restore.platforms.contains(id) && restore.titles(id).isEmpty)
        restore.setEnabled(id, true)
        restore.removePlatform(id)
        while restore.scanning { try await Task.sleep(for: .milliseconds(20)) }
        precondition(!restore.configurablePlatforms.contains(id) && restore.visible.allSatisfy { $0.system != id })
        precondition(restore.prefs.customPlatforms?[id.id] == nil && restore.prefs.platformStates?[id.id] == nil)
        precondition(restore.prefs.wallpapers[id.id] == nil && restore.prefs.directArgs[id.id] == nil)
        precondition(restore.prefs.targets[folder.path] == nil && restore.prefs.selected[id.id] == nil)
        precondition(restore.prefs.favorites.contains(game.path) && files.fileExists(atPath: game.path))
        let clean = try JSONEncoder().encode(restore.prefs)
        precondition(!String(decoding: clean, as: UTF8.self).contains(id.id))
        var oldArchive = try JSONDecoder().decode(Settings.self, from: saved)
        oldArchive.platformStates = [id.id: .legacyRemoved, "gc": .legacyRemoved]
        let migrated = Model(settings: oldArchive, persist: { _ in })
        precondition(!migrated.configurablePlatforms.contains(id) && !migrated.configurablePlatforms.contains(.gc))
        precondition(migrated.prefs.platformStates?.isEmpty == true && migrated.prefs.targets[folder.path] == nil)
        restore.newPlatform()
        let replacement = restore.editingPlatform!
        precondition(
            restore.savePlatform(
                replacement, name: "Sega Dreamcast", extensions: "gdi, chd", emulator: nil, folder: folder.path))
        while restore.scanning { try await Task.sleep(for: .milliseconds(20)) }
        restore.go(.home)
        restore.select(replacement)
        restore.handle(.filterNext)
        precondition(restore.active == restore.platforms.first && restore.page == .home)
        restore.handle(.filterPrevious)
        precondition(restore.active == replacement && restore.page == .home)
        restore.handle(.next)
        precondition(restore.page == .games && restore.active == replacement)
        let cover = base.appendingPathComponent("cover.jpg")
        let alternate = base.appendingPathComponent("another.jpg")
        let art = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Art")
        let first = try Data(contentsOf: art.appendingPathComponent("wii.jpg"))
        let second = try Data(contentsOf: art.appendingPathComponent("gc.jpg"))
        try first.write(to: cover)
        try second.write(to: alternate)
        restore.setCover(cover.path, for: game)
        let firstImage = Art.read(cover.path)!
        restore.setCover(alternate.path, for: game)
        precondition(restore.prefs.covers[game.path] == alternate.path)
        try second.write(to: cover, options: .atomic)
        restore.setCover(cover.path, for: game)
        let newImage = Art.read(cover.path)!
        precondition(
            newImage !== firstImage && newImage.tiffRepresentation == Art.read(alternate.path)?.tiffRepresentation)
        Art.cache.removeAllObjects()
        let reopened = Model(settings: try JSONDecoder().decode(Settings.self, from: persisted), persist: { _ in })
        precondition(Art.read(reopened.prefs.covers[game.path])?.tiffRepresentation == newImage.tiffRepresentation)
        restore.setCover(game.path, for: game)
        precondition(restore.error != nil && restore.prefs.covers[game.path] == cover.path)
        print("OK custom platforms and covers")
    }
}
