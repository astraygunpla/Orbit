import AppKit

@main
struct Check {
    static func main() throws {
        let small = FaderMetrics(extent: 260, page: 260, offset: 0)
        precondition(!small.visible)
        var fader = FaderMetrics(extent: 1200, page: 400, offset: 400)
        precondition(fader.visible && fader.track == 372 && fader.length == 124 && fader.position == 124)
        precondition(fader.target(400, -124) == 0 && fader.target(0, 248) == 800)
        fader.extent = 20000
        precondition(fader.length == 28 && fader.target(15, -100) == 0)
        fader.offset = fader.maximum
        precondition(fader.position == fader.travel)

        if CommandLine.arguments.contains("--local") {
            let settings = Settings.read()
            let lib = Library.scan(settings)
            print(settings.folders, lib.apps, lib.issues)
            for game in lib.games {
                let app = lib.apps.first(where: game.system.matches) ?? ""
                print(game.system, game.name, game.cover != nil, Launch.plan(game, app: app, template: nil))
            }
            return
        }
        let tmp = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try files.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: tmp) }
        let nested = tmp.appendingPathComponent("Pasta 1")
        try files.createDirectory(at: nested, withIntermediateDirectories: true)
        for name in [
            "Dois & mais.xci", "Dois & mais v131072.nsp", "Dois & mais [DLC].nsp", ".hidden.sfc", "jogo.SFC",
            "jogo.jpg", "teste.WBFS", "Mario.gcm", "no.txt", "um.iso",
        ] {
            try Data().write(to: nested.appendingPathComponent(name))
        }
        var header = Data(repeating: 0, count: 128)
        header.replaceSubrange(116..<120, with: [0xc2, 0x33, 0x9f, 0x3d])
        try header.write(to: nested.appendingPathComponent("cubo.rvz"))
        var cfg = Settings()
        cfg.folders = [tmp.path, nested.path]
        let lib = Library.scan(cfg)
        let games = lib.games.filter { $0.ext != "ISO" }
        precondition(games.count == 5)
        precondition(games.filter { $0.system == .gc }.count == 2)
        precondition(games.first { $0.system == .snes }?.cover != nil)
        let game = games.first { $0.system == .nintendo }!
        let app = URL(fileURLWithPath: "/Applications/Astris.app")
        precondition(
            Launch.plan(game, app: app.path, template: nil) == .document(URL(fileURLWithPath: game.path), app))
        let dol = URL(fileURLWithPath: "/Applications/Dolphin.app")
        let wii = games.first { $0.system == .wii }!
        precondition(Launch.plan(wii, app: dol.path, template: nil) == .command(dol, ["-b", "-e", wii.path]))
        precondition(
            Launch.plan(game, app: app.path, template: "--file\n{jogo}") == .command(app, ["--file", game.path]))
        precondition(
            Launch.plan(game, app: app.path, template: "--file\n{game}") == .command(app, ["--file", game.path]))
        var withoutCube = cfg
        withoutCube.deletePlatform(.gc)
        precondition(!Library.scan(withoutCube).games.contains { $0.name == "cubo" || $0.system == .gc })
        var withoutWii = cfg
        withoutWii.deletePlatform(.wii)
        header.replaceSubrange(112..<120, with: [0x5d, 0x1c, 0x9e, 0xa3, 0, 0, 0, 0])
        try header.write(to: nested.appendingPathComponent("cubo.rvz"))
        precondition(!Library.scan(withoutWii).games.contains { $0.name == "cubo" || $0.system == .wii })
        cfg.targets[nested.path] = .ps2
        precondition(Library.scan(cfg).games.map(\.ext) == ["ISO"])
        print("OK")
    }
}
