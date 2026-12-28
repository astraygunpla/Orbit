import AppKit
import GameController

@main
struct TestPad {
    @MainActor static func main() async throws {
        let pad = GCController.withExtendedGamepad()
        let manager = PadManager()
        let model = Model(settings: Settings(), persist: { _ in })
        model.prefs.manual = [.wii, .gc, .mac, .nintendo]
        model.library.games = (0..<11).map {
            Game(path: "/test/\($0)", system: .wii, name: "Teste \($0)", cover: nil)
        }
        var log: [Input] = []
        manager.onChange = { model.pad = $0 }
        manager.onInput = { e in
            log.append(e)
            model.handle(e)
        }
        manager.options = { model.navigation }
        manager.allowsDpad = { !model.dashboard || model.headerFocus != nil }
        manager.attach(pad)
        precondition(model.pad != nil)
        guard let p = pad.extendedGamepad else { fatalError() }
        func press(_ b: GCControllerButtonInput) async throws {
            b.setValue(1)
            try await Task.sleep(for: .milliseconds(55))
            b.setValue(0)
            try await Task.sleep(for: .milliseconds(55))
        }
        // Shoulders wrap through enabled systems, triggers through the three top tabs.
        try await press(p.leftShoulder)
        precondition(model.page == .home && model.active == .mac && model.filter == nil)
        try await press(p.rightShoulder)
        precondition(model.page == .home && model.active == .wii)
        try await press(p.rightTrigger)
        precondition(model.page == .games && model.active == .wii && model.filter == nil)
        try await press(p.leftTrigger)
        precondition(model.page == .home && model.active == .wii)
        precondition(log == [.filterPrevious, .filterNext, .next, .previous])
        log.removeAll()
        try await press(p.buttonA)
        precondition(model.page == .home && model.platformList == .wii && model.selectedGame?.path == "/test/0")
        model.library.games.append(Game(path: "/other", system: .gc, name: "Teste 0", cover: nil))
        precondition(model.visible.count == 11)
        model.selectFilter(.gc)
        precondition(model.filter == nil && model.visible.allSatisfy { $0.system == .wii })
        p.leftThumbstick.setValueForXAxis(0.27, yAxis: 0.22)
        try await Task.sleep(for: .milliseconds(55))
        precondition(log == [.accept])
        p.dpad.setValueForXAxis(0, yAxis: -1)
        try await Task.sleep(for: .milliseconds(100))
        p.dpad.setValueForXAxis(0, yAxis: 0)
        try await Task.sleep(for: .milliseconds(50))
        precondition(model.selectedGame?.path == "/test/4")
        p.leftThumbstick.setValueForXAxis(1, yAxis: 0)
        try await Task.sleep(for: .milliseconds(440))
        p.leftThumbstick.setValueForXAxis(0, yAxis: 0)
        try await Task.sleep(for: .milliseconds(45))
        precondition(log.suffix(2) == [.right, .right])
        model.handle(.down)
        precondition(model.selectedGame?.path == "/test/10")
        try await press(p.buttonX)
        precondition(model.searchTrigger == 1 && model.prefs.favorites.isEmpty)
        try await press(p.buttonY)
        precondition(
            model.menuTarget == "/test/10" && model.selectedGame?.path == "/test/10" && model.active == .wii
                && model.order == .name)
        model.menuTarget = nil
        let game10 = model.selectedGame!
        model.favorite(game10)
        model.prefs.last[game10.id] = Date()
        for (button, order) in [
            (p.leftShoulder, GameOrder.favorites), (p.rightShoulder, .name),
            (p.rightShoulder, .recent), (p.rightShoulder, .favorites), (p.leftShoulder, .recent),
            (p.leftShoulder, .name),
        ] {
            try await press(button)
            precondition(model.order == order && model.menuTarget == nil && model.platformList == .wii)
            switch order {
            case .name: precondition(model.visible.count == 11)
            case .recent: precondition(model.selectedGame == game10)
            case .favorites: precondition(model.visible == [game10])
            }
        }
        model.search = "Teste 0"
        precondition(model.visible.count == 1)
        try await press(p.buttonB)
        precondition(model.dashboard && model.active == .wii && model.search.isEmpty)
        try await press(p.buttonA)
        try await press(p.rightTrigger)
        precondition(model.page == .games && model.platformList == nil && model.visible.count == 12)
        model.selectFilter(.wii)
        try await press(p.rightTrigger)
        precondition(model.page == .stars && model.filter == .wii && model.visible.count == 1)
        try await press(p.rightShoulder)
        precondition(model.page == .stars && model.filter == .nintendo && model.active == .nintendo)
        try await press(p.leftTrigger)
        precondition(model.page == .games && model.filter == .nintendo)
        try await press(p.leftShoulder)
        precondition(model.page == .games && model.filter == .wii && model.active == .wii)
        try await press(p.leftShoulder)
        precondition(model.page == .games && model.filter == nil)
        try await press(p.buttonB)
        precondition(model.page == .home)
        try await press(p.buttonY)
        precondition(model.dashboard && model.headerFocus == .search)
        p.dpad.setValueForXAxis(1, yAxis: 0)
        try await Task.sleep(for: .milliseconds(60))
        p.dpad.setValueForXAxis(0, yAxis: 0)
        try await Task.sleep(for: .milliseconds(40))
        precondition(model.headerFocus == .refresh && model.active == .wii)
        try await press(p.rightShoulder)
        precondition(model.headerFocus == .settings)
        try await press(p.buttonA)
        precondition(model.headerFocus == nil && model.preferencesTab == .general)
        try await press(p.buttonY)
        try await press(p.leftShoulder)
        precondition(model.headerFocus == .settings)
        try await press(p.buttonB)
        precondition(model.headerFocus == nil && model.dashboard)
        try await press(p.buttonX)
        precondition(model.page == .games && model.searchTrigger == 1 && model.filter == nil)
        try await press(p.buttonB)
        try await press(p.buttonY)
        try await press(p.buttonA)
        precondition(model.page == .games && model.searchTrigger == 1)
        try await press(p.buttonB)
        try await press(p.leftTrigger)
        precondition(model.page == .stars)
        try await press(p.rightTrigger)
        precondition(model.page == .home)
        var presentations = 0
        model.openPreferences = { presentations += 1 }
        model.handle(.themes)
        precondition(model.preferencesTab == .themes && presentations == 1)
        model.chooseTheme(.right)
        precondition(model.palette.id == "Atomic Purple")
        model.chooseTheme(.back)
        precondition(model.palette.id == "Bondi" && model.pendingTheme == nil)
        model.chooseTheme(.down)
        model.chooseTheme(.accept)
        precondition(model.palette.id == "Dot Matrix" && model.pendingTheme == nil)
        model.chooseTheme(.left)
        model.moveSettings(1)
        precondition(model.preferencesTab == .general && model.palette.id == "Dot Matrix")
        model.moveSettings(-1)
        precondition(model.preferencesTab == .themes)
        precondition(Set(Candy.themes.map(\.id)).count == 15)
        for theme in Candy.themes {
            precondition((12...44).contains(theme.edge) && (14...22).contains(theme.dialogWall))
            precondition((0...1).contains(theme.density) && (0...1).contains(theme.opacity))
            precondition(theme.primary != theme.danger)
            precondition(theme.ink != theme.plate && theme.primaryInk != theme.primary)
        }
        precondition(Candy.named("Atomic Purple").edge == 26 && Candy.named("Bondi").opacity == 0)
        let beforeDpad = log.count
        for (x, y): (Float, Float) in [(1, 0), (-1, 0), (0, -1), (0, 1), (0, 0)] {
            p.dpad.setValueForXAxis(x, yAxis: y)
            try await Task.sleep(for: .milliseconds(55))
            precondition(model.active == .wii && log.count == beforeDpad)
        }
        p.leftThumbstick.setValueForXAxis(1, yAxis: 0)
        try await Task.sleep(for: .milliseconds(75))
        p.leftThumbstick.setValueForXAxis(0, yAxis: 0)
        precondition(model.active == .nintendo)
        model.setup(.nintendo)
        precondition(model.panel == .nintendo)
        try await press(p.buttonB)
        precondition(model.panel == nil)
        model.settings(.files)
        precondition(model.preferencesTab == .files && model.panel == nil)
        model.settings(.platforms, system: .wii)
        precondition(model.expandedPlatform == .wii && model.preferencesTab == .platforms && presentations == 3)
        model.setEnabled(.psp, true)
        precondition(model.platforms.contains(.psp))
        model.setEnabled(.psp, false)
        precondition(!model.platforms.contains(.psp))
        model.start(Game(path: #filePath, system: .gba, name: "No emulator", cover: nil))
        precondition(model.expandedPlatform == .gba && presentations == 4 && !model.busy)
        p.dpad.setValueForXAxis(0, yAxis: 0)
        manager.stop()
        model.configureInput { $0.map(.previous, button: "RT") }
        precondition(model.navigation.button(.next) == "LT")
        try await press(p.rightTrigger)
        precondition(model.page == .stars)
        model.configureInput {
            $0.map(.favorite, button: "Y")
            $0.stick = false
        }
        try await press(p.buttonY)
        precondition(log.last == .favorite && model.pendingTheme == nil)
        let before = log.count
        p.leftThumbstick.setValueForXAxis(-1, yAxis: 0)
        try await Task.sleep(for: .milliseconds(90))
        precondition(log.count == before)
        model.configureInput { $0.map(.back, key: 36, label: "↩") }
        precondition(model.navigation.keyboard(53) == .accept && model.navigation.keyboard(76) == .back)
        model.language("en")
        model.language("fr")
        precondition(model.pageTitle(.games) == "Library" && model.countText(2) == "2 games")
        let data = try JSONEncoder().encode(model.prefs)
        let saved = try JSONDecoder().decode(Settings.self, from: data)
        precondition(saved.navigation == model.navigation && saved.language == "en")
        model.language("pt")
        precondition(model.pageTitle(.games) == "Biblioteca" && model.countText(1) == "1 jogo")
        model.configureInput { $0 = NavigationConfig() }
        precondition(model.navigation.keyboard(53) == .back && model.navigation.button(.next) == "RT")
        model.listening = .left
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
            characters: "a", charactersIgnoringModifiers: "a", isARepeat: false, keyCode: 0)!
        model.record(event)
        precondition(model.navigation.keyboard(0) == .left && model.navigation.label(.left) == "A")
        precondition(model.navigation.keyboard(123) == nil && model.listening == nil)
        let legacy = try JSONEncoder().encode(Settings())
        let restored = try JSONDecoder().decode(Settings.self, from: legacy)
        precondition(restored.language == nil && restored.navigation == nil)
        let lifecycle = Model(settings: Settings(), persist: { _ in })
        let game = Game(path: "/test/one.rvz", system: .wii, name: "One", cover: nil)
        lifecycle.library.games = [game]
        lifecycle.library.apps = ["/Applications/Dolphin.app"]
        lifecycle.prefs.selected["wii"] = "/Applications/Dolphin.app"
        lifecycle.prefs.manual = [.wii]
        lifecycle.prefs.directArgs["wii"] = "{game}"
        lifecycle.prefs.wallpapers["wii"] = "cover.jpg"
        lifecycle.prefs.folders = ["/test"]
        lifecycle.prefs.targets["/test"] = .wii
        lifecycle.favorite(game)
        lifecycle.go(.stars, .wii)
        lifecycle.cursor = game.id
        lifecycle.setEnabled(.wii, false)
        precondition(!lifecycle.platforms.contains(.wii) && lifecycle.configurablePlatforms.contains(.wii))
        precondition(lifecycle.filter == nil && lifecycle.cursor == nil && lifecycle.visible.isEmpty)
        precondition(lifecycle.currentPlatform != .wii && lifecycle.titles(.wii).isEmpty)
        lifecycle.start(game)
        precondition(lifecycle.error == nil && !lifecycle.busy)
        lifecycle.setEnabled(.wii, true)
        precondition(lifecycle.visible.count == 1 && lifecycle.prefs.directArgs["wii"] == "{game}")
        lifecycle.removePlatform(.wii)
        precondition(
            lifecycle.prefs.directArgs["wii"] == nil && lifecycle.prefs.selected["wii"] == nil
                && lifecycle.prefs.wallpapers["wii"] == nil)
        precondition(!lifecycle.prefs.manual.contains(.wii) && lifecycle.prefs.targets["/test"] == nil)
        let json = try JSONEncoder().encode(lifecycle.prefs)
        let restart = Model(settings: try JSONDecoder().decode(Settings.self, from: json), persist: { _ in })
        restart.library = lifecycle.library
        restart.reconcilePlatforms()
        precondition(restart.prefs.platformStates?["wii"] == nil && !restart.configurablePlatforms.contains(.wii))
        precondition(!restart.platforms.contains(.wii) && restart.visible.isEmpty)
        precondition(restart.prefs.favorites.contains(game.path) && restart.prefs.folders == ["/test"])
        restart.setEnabled(.wii, true)
        precondition(!restart.platforms.contains(.wii))
        for s in restart.platforms { restart.setEnabled(s, false) }
        precondition(restart.platforms.isEmpty && restart.currentPlatform == nil)
        restart.step(-1)
        restart.handle(.accept)
        precondition(restart.preferencesTab == .platforms)
        let blank = Model(settings: Settings(), persist: { _ in })
        let original = blank.platforms
        blank.setEnabled(.wii, false)
        blank.setEnabled(.wii, true)
        precondition(blank.platforms == original)
        for s in SystemID.builtIns { blank.removePlatform(s) }
        precondition(blank.platforms.isEmpty && blank.configurablePlatforms.isEmpty)
        precondition(blank.prefs.platformStates?.isEmpty == true)
        while blank.scanning { try await Task.sleep(for: .milliseconds(20)) }
        precondition(blank.platforms.isEmpty && blank.visible.isEmpty)
        // Shoulder inputs cancel direction repeats and skip disabled platforms.
        model.configureInput { $0 = NavigationConfig() }
        model.go(.home)
        model.select(.wii)
        model.setEnabled(.nintendo, false)
        p.leftThumbstick.setValueForXAxis(1, yAxis: 0)
        try await Task.sleep(for: .milliseconds(55))
        precondition(model.active == .gc)
        try await press(p.rightShoulder)
        try await Task.sleep(for: .milliseconds(420))
        precondition(model.active == .mac && model.page == .home)
        p.leftThumbstick.setValueForXAxis(0, yAxis: 0)
        model.settings(.platforms, system: .wii)
        model.stepSettingsPlatform(-1)
        precondition(model.expandedPlatform == model.configurablePlatforms.last)
        model.stepSettingsPlatform(1)
        precondition(model.expandedPlatform == .wii && model.preferencesTab == .platforms)
        let archive = Model(settings: Settings(), persist: { _ in })
        archive.library.games = [game]
        archive.viewGames(.wii)
        archive.favorite(game)
        archive.toggleArchive(game)
        precondition(archive.visible.isEmpty && archive.titles(.wii).isEmpty)
        precondition(archive.undoArchive == game)
        archive.undoArchiveChange()
        precondition(archive.visible == [game] && archive.undoArchive == nil)
        archive.toggleArchive(game)
        archive.notice = nil
        archive.undoArchiveChange()
        precondition(archive.undoArchive == nil && archive.visible.isEmpty)
        archive.go(.games)
        precondition(archive.visible.isEmpty)
        archive.go(.stars)
        precondition(archive.visible.isEmpty)
        let snapshot = try JSONEncoder().encode(archive.prefs)
        let recovered = try JSONDecoder().decode(Settings.self, from: snapshot)
        precondition(recovered.archived?.contains(game.path) == true)
        archive.viewGames(.wii)
        precondition(archive.showingArchive && archive.selectedGame == game)
        archive.toggleArchive(game)
        precondition(!archive.showingArchive && archive.selectedGame == game)
        var moved: [String] = []
        archive.moveToTrash = { _ in throw CocoaError(.fileWriteNoPermission) }
        archive.requestDelete(game)
        archive.handle(.right)
        archive.handle(.accept)
        precondition(
            archive.error != nil && archive.visible == [game] && archive.prefs.favorites.contains(game.path))
        archive.error = nil
        archive.moveToTrash = { url in moved.append(url.path) }
        archive.requestDelete(game)
        archive.handle(.accept)
        precondition(archive.deletion == nil && moved.isEmpty)
        archive.requestDelete(game)
        archive.handle(.right)
        archive.handle(.back)
        precondition(moved.isEmpty && archive.visible == [game])
        archive.requestDelete(game)
        archive.handle(.right)
        archive.handle(.accept)
        precondition(moved == [game.path] && archive.visible.isEmpty && archive.prefs.favorites.isEmpty)
        let play = Model(settings: Settings(), persist: { _ in })
        play.library.games = [Game(path: #filePath, system: .gba, name: "Test", cover: nil)]
        play.viewGames(.gba)
        play.handle(.accept)
        precondition(play.expandedPlatform == .gba && play.preferencesTab == .platforms)
        play.setEnabled(.gba, false)
        precondition(play.dashboard)
        var legacyButtons = NavigationConfig()
        legacyButtons.buttons = ["favorite": "Y"]
        precondition(legacyButtons.action("X") == .gameMenu && legacyButtons.action("Y") == .favorite)
        precondition(UISounds.sounds.count == UISounds.Cue.allCases.count)
        manager.detach(pad)
        precondition(model.pad == nil)
        print("OK", log)
    }
}
