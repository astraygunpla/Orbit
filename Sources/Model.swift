import Combine
import SwiftUI
import UniformTypeIdentifiers

enum Page: String, CaseIterable {
    case home = "Plataformas"
    case games = "Biblioteca"
    case stars = "Favoritos"
}
enum HeaderAction: Int, CaseIterable {
    case search, refresh, settings
}
enum GameOrder: Int, CaseIterable {
    case name, recent, favorites
}
enum SettingsTab: Int, CaseIterable {
    case general, navigation, files, platforms, themes
}

@MainActor
final class Model: ObservableObject {
    @Published var prefs: Settings
    private let persist: (Settings) throws -> Void
    init(settings: Settings = Settings.read(), persist: @escaping (Settings) throws -> Void = { try $0.save() })
    {
        var normalized = settings
        if !["en", "pt"].contains(normalized.language ?? "") { normalized.language = "en" }
        normalized.migrateRemovedPlatforms()
        self.prefs = normalized
        self.persist = persist
    }
    var english: Bool { prefs.language != "pt" }
    func t(_ pt: String, _ en: String) -> String { english ? en : pt }
    func countText(_ count: Int) -> String {
        count == 1 ? t("1 jogo", "1 game") : t("\(count) jogos", "\(count) games")
    }
    func pageTitle(_ p: Page) -> String {
        switch p {
        case .home: return t("Plataformas", "Platforms")
        case .games: return t("Biblioteca", "Library")
        case .stars: return t("Favoritos", "Favorites")
        }
    }
    var openPreferences: () -> Void = {}
    var updateMenu: () -> Void = {}
    func language(_ value: String) {
        guard ["pt", "en"].contains(value) else { return }
        prefs.language = value
        notices.removeAll { $0.undo == nil }
        save()
        updateMenu()
    }
    @Published var preferencesTab = SettingsTab.general {
        didSet {
            listening = nil
            if preferencesTab != .themes { pendingTheme = nil }
            if preferencesTab != .platforms { editingPlatform = nil }
        }
    }
    @Published var expandedPlatform: SystemID?
    @Published var editingPlatform: SystemID?
    func newPlatform() {
        settings(.platforms)
        editingPlatform = SystemID(rawValue: "custom-" + UUID().uuidString)
    }
    func platformNameTaken(_ name: String, except id: SystemID) -> Bool {
        prefs.systems.contains { s in
            s != id
                && [prefs.name(s), prefs.short(s)].contains {
                    $0.localizedCaseInsensitiveCompare(name) == .orderedSame
                }
        }
    }
    @discardableResult
    func savePlatform(
        _ id: SystemID, name input: String, extensions: String, emulator app: String?, folder: String?
    ) -> Bool {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard id.id.hasPrefix("custom-"), !name.isEmpty, name.count <= 48,
            !platformNameTaken(name, except: id), let formats = CustomPlatform.parseFormats(extensions)
        else { return false }
        let creating = prefs.customPlatforms?[id.id] == nil
        if creating { beginPlatformManagement() }
        if prefs.customPlatforms == nil { prefs.customPlatforms = [:] }
        prefs.customPlatforms?[id.id] = CustomPlatform(name: name, formats: formats)
        if creating {
            prefs.manual.append(id)
            prefs.platform = id
        }
        if let app, !prefs.extra.contains(app) { prefs.extra.append(app) }
        if prefs.selected[id.id] != app { prefs.directArgs[id.id] = nil }
        prefs.selected[id.id] = app
        if let folder {
            if !prefs.folders.contains(folder) { prefs.folders.append(folder) }
            prefs.targets[folder] = id
        }
        expandedPlatform = id
        editingPlatform = nil
        save()
        reload(false)
        return true
    }

    func settings(_ tab: SettingsTab, system: SystemID? = nil) {
        headerFocus = nil
        editingPlatform = nil
        preferencesTab = tab
        if tab == .platforms { expandedPlatform = system }
        openPreferences()
    }
    func moveSettings(_ delta: Int) {
        let tabs = SettingsTab.allCases
        preferencesTab = tabs[(preferencesTab.rawValue + delta + tabs.count) % tabs.count]
    }
    func stepSettingsPlatform(_ offset: Int) {
        guard preferencesTab == .platforms, editingPlatform == nil else { return }
        let choices = configurablePlatforms
        guard !choices.isEmpty else { return }
        if let expandedPlatform, let index = choices.firstIndex(of: expandedPlatform) {
            self.expandedPlatform = choices[(index + offset + choices.count) % choices.count]
        } else {
            expandedPlatform = offset < 0 ? choices.last : choices.first
        }
    }
    @Published var deviceTab = 0
    @Published var listening: Input?
    @Published var library = Library()
    @Published var page = Page.home
    @Published var filter: SystemID?
    @Published var search = ""
    let galleryInput = PassthroughSubject<Input, Never>()
    @Published var galleryOpen = false
    @Published var panel: SystemID? {
        didSet { if panel != oldValue { galleryOpen = false } }
    }
    @Published var pendingTheme: String?
    var palette: Candy {
        Candy.named(pendingTheme ?? prefs.candyTheme ?? "Bondi")
            .contrast(NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast)
    }
    func chooseTheme(_ action: Input) {
        let all = Candy.themes
        let index = all.firstIndex(where: { $0.id == palette.id }) ?? 0
        switch action {
        case .accept:
            guard let pending = pendingTheme else { return }
            prefs.candyTheme = pending
            pendingTheme = nil
            save()
        case .back, .themes: pendingTheme = nil
        case .left, .right, .up, .down:
            let offset = (action == .left ? -1 : action == .right ? 1 : action == .up ? -5 : 5)
            pendingTheme = all[(index + offset + all.count) % all.count].id
        default: break
        }
    }
    @Published var scanning = false
    @Published var busy = false
    struct Notice: Identifiable {
        let id = UUID()
        let message: String
        let undo: Game?
        var duration: TimeInterval { undo == nil ? 4 : 8 }
    }
    @Published private(set) var notices: [Notice] = []
    var undoArchive: Game? { notices.last(where: { $0.undo != nil })?.undo }
    func dismiss(_ id: UUID) { notices.removeAll { $0.id == id } }
    func clearNotices() { notices.removeAll() }
    func undoArchiveChange(_ id: UUID? = nil) {
        guard let item = notices.last(where: { $0.undo != nil && (id == nil || $0.id == id) }),
            let game = item.undo
        else { return }
        dismiss(item.id)
        guard library.games.contains(where: { $0.id == game.id }) else { return }
        toggleArchive(game, offerUndo: false)
    }
    @Published var error: String?
    @Published private(set) var platformList: SystemID?
    var dashboard: Bool { page == .home && platformList == nil }
    @Published var headerFocus: HeaderAction?
    func performHeader(_ action: HeaderAction) {
        headerFocus = nil
        switch action {
        case .search: findGames()
        case .refresh: reload()
        case .settings: settings(.general)
        }
    }
    @Published var order: GameOrder = .name {
        didSet { cursor = nil }
    }
    @Published var showingArchive = false
    @Published var menuTarget: String?
    func requestGameMenu(_ game: Game) {
        guard platformList == game.system else { return }
        cursor = game.id
        menuTarget = game.id
    }
    @Published var deletion: Game?
    @Published var trashSelected = false
    var moveToTrash: (URL) throws -> Void = { url in
        try files.trashItem(at: url, resultingItemURL: nil)
    }
    @Published var searchTrigger = 0
    @Published var pad: PadLabels?
    // The connected controller remains available while the keyboard drives navigation.
    enum HintDevice { case keyboard, controller }
    @Published private var hintDevice: HintDevice?
    func noteInput(_ device: HintDevice) {
        if hintDevice != device { hintDevice = device }
    }
    var hintPad: PadLabels? { hintDevice == .keyboard ? nil : pad }
    var usesPadTabShortcuts: Bool { hintPad?.mini == false }
    func tabShortcut(_ input: Input) -> String {
        usesPadTabShortcuts ? navigation.button(input) : keyLabel(input)
    }
    @Published var cursor: String? {
        didSet { if let menuTarget, cursor != menuTarget { self.menuTarget = nil } }
    }
    var columns = 4
    private var ticket = 0
    var active: SystemID { prefs.platform }
    func detected(_ s: SystemID) -> Bool {
        library.apps.contains(where: s.matches) || library.games.contains { $0.system == s }
            || prefs.selected[s.id] != nil
    }
    var configurablePlatforms: [SystemID] { prefs.systems }
    func isEnabled(_ s: SystemID) -> Bool {
        prefs.platformStates?[s.id] == nil && prefs.containsPlatform(s)
    }
    var platforms: [SystemID] {
        let supported = prefs.systems.filter { prefs.manual.contains($0) || detected($0) }
        let defaults: [SystemID] = [.wii, .nintendo, .gc, .mac]
        let candidates = supported.isEmpty && prefs.platformStates == nil ? defaults : supported
        return candidates.filter(isEnabled)
    }
    var currentPlatform: SystemID? {
        let systems = platforms
        return systems.contains(active) ? active : systems.first
    }
    var visible: [Game] {
        let scope = platformList ?? filter
        let items = library.games.filter { game in
            isEnabled(game.system) && (scope == nil || scope == game.system)
                && isArchived(game) == showingArchive
                && ((page != .stars && order != .favorites) || prefs.favorites.contains(game.path))
                && (search.isEmpty || game.name.localizedStandardContains(search)
                    || prefs.name(game.system).localizedStandardContains(search))
        }
        return order == .recent
            ? items.sorted { (prefs.last[$0.path] ?? .distantPast) > (prefs.last[$1.path] ?? .distantPast) }
            : items
    }
    func titles(_ s: SystemID) -> [Game] {
        isEnabled(s) ? library.games.filter { $0.system == s && !isArchived($0) } : []
    }
    func emulator(_ s: SystemID) -> String? {
        if let app = prefs.selected[s.id] { return exists(app) ? app : nil }
        return library.apps.first(where: s.matches)
    }
    func save() {
        do { try persist(prefs) } catch {
            self.error =
                t("Não foi possível salvar os ajustes. ", "Could not save settings. ")
                + error.localizedDescription
        }
    }
    func notify(_ message: String, undo: Game? = nil) {
        // A new action on the same game supersedes its previous inverse.
        notices.removeAll { $0.undo == nil || (undo != nil && $0.undo?.id == undo?.id) }
        let item = Notice(message: message, undo: undo)
        notices.append(item)
        DispatchQueue.main.asyncAfter(deadline: .now() + item.duration) { [weak self] in
            self?.dismiss(item.id)
        }
    }
    func reload(_ announce: Bool = true) {
        Art.cache.removeAllObjects()
        ticket += 1
        let request = ticket
        let settings = prefs
        scanning = true
        Task {
            let result = await Task.detached(priority: .userInitiated) { Library.scan(settings) }.value
            guard request == ticket else { return }
            library = result
            reconcilePlatforms()
            scanning = false
            if !result.issues.isEmpty {
                notify(t("Confira o acesso às pastas da biblioteca", "Check access to the library folders"))
            } else if announce {
                notify(t("Biblioteca atualizada", "Library refreshed"))
            }
        }
    }
    func select(_ s: SystemID) {
        headerFocus = nil
        guard platforms.contains(s) else { return }
        prefs.platform = s
        save()
    }
    func step(_ offset: Int) {
        let all = platforms
        guard !all.isEmpty else { return }
        select(all[((all.firstIndex(of: active) ?? 0) + offset + all.count) % all.count])
    }
    func selectTab(_ target: Page) {
        headerFocus = nil
        guard target != page || platformList != nil else { return }
        go(target, target == .home ? nil : filter)
    }
    func viewGames(_ s: SystemID) {
        guard platforms.contains(s) else { return }
        if active != s { select(s) }
        go(.home)
        platformList = s
        order = .name
        showingArchive = titles(s).isEmpty && hasArchive(s)
    }
    func findGames() {
        if dashboard { go(.games) }
        searchTrigger += 1
    }
    func selectFilter(_ system: SystemID?) {
        guard platformList == nil else { return }
        filter = system
        cursor = nil
        if let system, active != system { select(system) }
    }
    func go(_ target: Page, _ s: SystemID? = nil) {
        if platformList != nil || order == .favorites { order = .name }
        headerFocus = nil
        menuTarget = nil
        platformList = nil
        showingArchive = false
        searchTrigger = 0
        page = target
        filter = s
        search = ""
        cursor = nil
    }
    func setup(_ s: SystemID) {
        headerFocus = nil
        panel = s
    }
    private func beginPlatformManagement() {
        guard prefs.platformStates == nil else { return }
        if prefs.manual.isEmpty && !prefs.systems.contains(where: detected) {
            prefs.manual = platforms
        }
        prefs.platformStates = [:]
    }
    func setEnabled(_ s: SystemID, _ enabled: Bool) {
        guard prefs.containsPlatform(s) else { return }
        beginPlatformManagement()
        if enabled {
            prefs.platformStates?[s.id] = nil
            if (prefs.customPlatforms?[s.id] != nil || !detected(s)) && !prefs.manual.contains(s) {
                prefs.manual.append(s)
            }
        } else {
            prefs.platformStates?[s.id] = .disabled
        }
        reconcilePlatforms()
        save()
    }
    func removePlatform(_ s: SystemID) {
        guard prefs.containsPlatform(s) else { return }
        beginPlatformManagement()
        prefs.deletePlatform(s)
        library.games.removeAll { $0.system == s }
        notices.removeAll { $0.undo?.system == s }
        if panel == s { panel = nil }
        if editingPlatform == s { editingPlatform = nil }
        if expandedPlatform == s { expandedPlatform = nil }
        if deletion?.system == s { deletion = nil }
        reconcilePlatforms()
        save()
        if scanning || !prefs.folders.isEmpty { reload(false) }
    }
    func reconcilePlatforms() {
        let systems = platforms
        if !systems.contains(active), let first = systems.first { prefs.platform = first }
        if let selected = filter, !systems.contains(selected) { filter = nil }
        if let platformList, !systems.contains(platformList) { go(.home) }
        if let cursor, !visible.contains(where: { $0.id == cursor }) { self.cursor = nil }
    }
    func isArchived(_ game: Game) -> Bool { prefs.archived?.contains(game.path) == true }
    func hasArchive(_ s: SystemID) -> Bool {
        library.games.contains { $0.system == s && isArchived($0) }
    }
    func toggleArchiveView() {
        showingArchive.toggle()
        order = .name
        search = ""
        cursor = nil
    }
    func toggleArchive(_ game: Game, offerUndo: Bool = true) {
        let restore = isArchived(game)
        if restore {
            prefs.archived?.remove(game.path)
        } else {
            if prefs.archived == nil { prefs.archived = [] }
            prefs.archived?.insert(game.path)
        }
        afterRemoval(game)
        notify(
            restore ? t("Jogo restaurado", "Game restored") : t("Jogo arquivado", "Game archived"),
            undo: offerUndo ? game : nil)
    }
    private func afterRemoval(_ game: Game) {
        if cursor == game.id { cursor = nil }
        if showingArchive && !hasArchive(game.system) { toggleArchiveView() }
        save()
    }
    func requestDelete(_ game: Game) {
        trashSelected = false
        deletion = game
    }
    func confirmDelete() {
        guard let game = deletion else { return }
        deletion = nil
        guard library.games.contains(game) else { return }
        do {
            try moveToTrash(URL(fileURLWithPath: game.path))
            library.games.removeAll { $0.path == game.path }
            notices.removeAll { $0.undo?.path == game.path }
            prefs.archived?.remove(game.path)
            prefs.favorites.remove(game.path)
            prefs.covers[game.path] = nil
            prefs.last[game.path] = nil
            reconcilePlatforms()
            afterRemoval(game)
            if scanning { reload(false) }
            notify(t("Jogo movido para o Lixo", "Game moved to Trash"))
        } catch {
            self.error =
                t("Não foi possível mover o jogo para o Lixo. ", "Could not move game to Trash. ")
                + error.localizedDescription
        }
    }
    func favorite(_ g: Game) {
        if prefs.favorites.contains(g.path) {
            prefs.favorites.remove(g.path)
        } else {
            prefs.favorites.insert(g.path)
        }
        save()
    }
    func start(_ game: Game) {
        guard !busy, isEnabled(game.system) else { return }
        guard exists(game.path) else {
            error = t(
                "O jogo foi movido ou a unidade está desconectada.",
                "The game was moved or the drive is disconnected.")
            reload(false)
            return
        }
        let system = game.system
        let app = emulator(system) ?? ""
        if system != .mac && app.isEmpty {
            settings(.platforms, system: system)
            return
        }
        busy = true
        let plan = Launch.plan(game, app: app, template: prefs.directArgs[system.id])
        plan.run { issue in
            DispatchQueue.main.async {
                self.busy = false
                if let issue {
                    self.error =
                        self.t("Não foi possível abrir \(game.name). ", "Could not open \(game.name). ")
                        + issue.localizedDescription
                } else {
                    self.prefs.last[game.path] = Date()
                    self.save()
                }
            }
        }
    }
    func chooseFolders() {
        let pick = NSOpenPanel()
        pick.canChooseDirectories = true
        pick.canChooseFiles = false
        pick.allowsMultipleSelection = true
        pick.prompt = t("Adicionar", "Add")
        pick.message = t("Selecione as pastas dos seus jogos", "Select your game folders")
        if pick.runModal() == .OK {
            for url in pick.urls where !prefs.folders.contains(url.path) { prefs.folders.append(url.path) }
            save()
            reload()
        }
    }
    func pickEmulator(_ name: String) -> URL? {
        let pick = NSOpenPanel()
        pick.allowedContentTypes = [.applicationBundle]
        pick.directoryURL = URL(fileURLWithPath: "/Applications")
        pick.prompt = t("Selecionar", "Select")
        pick.message =
            name.isEmpty
            ? t("Escolha um emulador", "Choose an emulator")
            : t("Escolha o emulador para \(name)", "Choose the emulator for \(name)")
        return pick.runModal() == .OK ? pick.url : nil
    }
    func chooseApp(_ s: SystemID) {
        if let url = pickEmulator(prefs.name(s)) {
            if !prefs.extra.contains(url.path) { prefs.extra.append(url.path) }
            if !library.apps.contains(url.path) { library.apps.append(url.path) }
            setEmulator(s, url.path)
        }
    }
    func setEmulator(_ s: SystemID, _ path: String?) {
        let previous = emulator(s)
        prefs.selected[s.id] = path
        if previous != emulator(s) { prefs.directArgs[s.id] = nil }
        reconcilePlatforms()
        save()
    }
    var unreadableCover: String {
        t(
            "Não foi possível ler a capa. Escolha outra imagem.",
            "Could not read this cover. Choose another image.")
    }
    func imagePath() -> String? {
        let pick = NSOpenPanel()
        pick.allowedContentTypes = [.image]
        pick.prompt = t("Usar imagem", "Use image")
        return pick.runModal() == .OK ? pick.url?.path : nil
    }
    func chooseArt(game: Game) {
        guard let path = imagePath() else { return }
        setCover(path, for: game)
    }
    func setCover(_ path: String, for game: Game) {
        guard Art.read(path, refresh: true) != nil else {
            error = unreadableCover
            return
        }
        prefs.covers[game.path] = path
        save()
    }
}
