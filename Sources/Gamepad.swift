import GameController
import SwiftUI

enum Input: String, CaseIterable, Equatable {
    case themes, left, right, up, down, accept, back, favorite, previous, next, filterPrevious, filterNext
    // Preserve existing Y and keyboard bindings saved in Orbit 1.8.
    case gameMenu = "sort"
    static func direction(_ x: Float, _ y: Float, held: Bool, threshold: Float = 0.56) -> Input? {
        guard max(abs(x), abs(y)) > (held ? threshold * 0.65 : threshold) else { return nil }
        if abs(x) >= abs(y) { return x > 0 ? .right : .left }
        return y > 0 ? .up : .down
    }
}

struct PadLabels: Equatable {
    var symbols: [String: String] = [:]
    var mini = false
    init(_ controller: GCController) {
        if let pad = controller.extendedGamepad {
            for (tag, b) in [
                ("A", pad.buttonA), ("B", pad.buttonB), ("X", pad.buttonX), ("Y", pad.buttonY),
                ("LB", pad.leftShoulder), ("RB", pad.rightShoulder), ("LT", pad.leftTrigger),
                ("RT", pad.rightTrigger),
            ] {
                symbols[tag] = b.sfSymbolsName
            }
        } else {
            mini = true
            symbols = ["A": "a.circle", "B": "x.circle"]
        }
    }
}

@MainActor
final class PadManager: NSObject {
    private var devices = [GCController]()
    private var repeating: Task<Void, Never>?
    private var held: Input?
    private var source: ObjectIdentifier?
    var allowsDpad: () -> Bool = { true }
    var options: () -> NavigationConfig = { NavigationConfig() }
    var onInput: (Input) -> Void = { _ in }
    var onChange: (PadLabels?) -> Void = { _ in }
    func begin() {
        GCController.shouldMonitorBackgroundEvents = false
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(connected), name: .GCControllerDidConnect, object: nil)
        center.addObserver(self, selector: #selector(disconnected), name: .GCControllerDidDisconnect, object: nil)
        center.addObserver(
            self, selector: #selector(stop), name: NSApplication.didResignActiveNotification, object: nil)
        center.addObserver(self, selector: #selector(stop), name: NSWindow.didResignKeyNotification, object: nil)
        GCController.controllers().forEach(attach)
    }
    @objc private func connected(_ note: Notification) { if let c = note.object as? GCController { attach(c) } }
    @objc private func disconnected(_ note: Notification) { if let c = note.object as? GCController { detach(c) } }
    @objc func stop() {
        repeating?.cancel()
        repeating = nil
        held = nil
        source = nil
    }
    func detach(_ c: GCController) {
        stop()
        devices.removeAll { $0 === c }
        onChange(devices.last.map(PadLabels.init))
    }
    func attach(_ c: GCController) {
        guard !devices.contains(where: { $0 === c }) else { return }
        c.handlerQueue = .main
        func bind(_ b: GCControllerButtonInput, _ button: String, fixed: Input? = nil) {
            b.pressedChangedHandler = { [weak self, weak c] _, _, pressed in
                guard pressed, let c else { return }
                Task { @MainActor in
                    guard let self, let action = fixed ?? self.options().action(button) else { return }
                    self.send(action, c)
                }
            }
        }
        func axis(_ d: GCControllerDirectionPad, analog: Bool = false) {
            d.valueChangedHandler = { [weak self, weak c] pad, x, y in
                guard let c else { return }
                let id = ObjectIdentifier(pad)
                Task { @MainActor in
                    guard let self else { return }
                    if analog ? !self.options().stick : !self.allowsDpad() {
                        if self.source == id { self.stop() }
                        return
                    }
                    self.move(id, x, y, c, analog: analog)
                }
            }
        }
        if let pad = c.extendedGamepad {
            axis(pad.dpad)
            axis(pad.leftThumbstick, analog: true)
            bind(pad.buttonA, "A")
            bind(pad.buttonB, "B")
            bind(pad.buttonX, "X")
            bind(pad.buttonY, "Y")
            bind(pad.leftShoulder, "LB")
            bind(pad.rightShoulder, "RB")
            bind(pad.leftTrigger, "LT")
            bind(pad.rightTrigger, "RT")
        } else if let pad = c.microGamepad {
            axis(pad.dpad)
            bind(pad.buttonA, "A", fixed: .accept)
            bind(pad.buttonX, "X", fixed: .back)
        } else {
            return
        }
        devices.append(c)
        onChange(PadLabels(c))
    }
    private func send(_ input: Input, _ c: GCController) {
        guard devices.contains(where: { $0 === c }) else { return }
        if devices.last !== c {
            devices.removeAll { $0 === c }
            devices.append(c)
            onChange(PadLabels(c))
        }
        // Don't let a held stick repeat a move in the newly selected tab.
        if input.isTabShortcut || input == .gameMenu { stop() }
        onInput(input)
    }
    private func move(_ id: ObjectIdentifier, _ x: Float, _ y: Float, _ c: GCController, analog: Bool) {
        guard devices.contains(where: { $0 === c }) else { return }
        guard
            let key = Input.direction(
                x, y, held: source == id, threshold: analog ? Float(options().deadZone) : 0.56)
        else {
            if source == id { stop() }
            return
        }
        if source == id && held == key { return }
        stop()
        source = id
        held = key
        send(key, c)
        repeating = Task { [weak self, weak c] in
            do {
                try await Task.sleep(for: .milliseconds(370))
                while !Task.isCancelled {
                    guard let self, let c, analog ? self.options().stick : self.allowsDpad() else { return }
                    self.send(key, c)
                    try await Task.sleep(for: .milliseconds(Int(self.options().repeatDelay)))
                }
            } catch {}
        }
    }
}

extension Model {
    var selectedGame: Game? {
        let games = visible
        if let cursor, let match = games.first(where: { $0.id == cursor }) { return match }
        return games.first
    }
    func handle(_ key: Input) {
        guard !busy else { return }
        if deletion != nil {
            switch key {
            case .left, .up: trashSelected = false
            case .right, .down: trashSelected = true
            case .back: deletion = nil
            case .accept: if trashSelected { confirmDelete() } else { deletion = nil }
            default: break
            }
            return
        }
        if panel != nil {
            if key == .back { panel = nil }
            return
        }
        if key == .themes {
            settings(.themes)
            return
        }
        if dashboard, let focused = headerFocus {
            switch key {
            case .left, .up, .right, .down, .filterPrevious, .filterNext:
                let delta = key == .left || key == .up || key == .filterPrevious ? -1 : 1
                let actions = HeaderAction.allCases
                headerFocus = actions[(focused.rawValue + delta + actions.count) % actions.count]
                return
            case .accept:
                performHeader(focused)
                return
            case .back, .gameMenu:
                headerFocus = nil
                return
            default: break
            }
        }
        if platformList != nil {
            switch key {
            case .back:
                if showingArchive, let platformList, !titles(platformList).isEmpty {
                    toggleArchiveView()
                } else {
                    go(.home)
                }
                return
            case .favorite:
                findGames()
                return
            case .filterPrevious, .filterNext:
                let orders = GameOrder.allCases
                let delta = key == .filterPrevious ? -1 : 1
                order = orders[(order.rawValue + delta + orders.count) % orders.count]
                return
            case .gameMenu:
                if let game = selectedGame {
                    requestGameMenu(game)
                } else if let platformList, showingArchive || hasArchive(platformList) {
                    toggleArchiveView()
                }
                return
            default: break
            }
        }
        switch key {
        case .previous, .next:
            let tabs = Page.allCases
            let idx = tabs.firstIndex(of: page) ?? 0
            selectTab(tabs[(idx + (key == .next ? 1 : -1) + tabs.count) % tabs.count])
            return
        case .filterPrevious, .filterNext:
            let delta = key == .filterNext ? 1 : -1
            if dashboard {
                step(delta)
            } else {
                let choices: [SystemID?] = [nil] + platforms.map { Optional($0) }
                let idx = choices.firstIndex(of: filter) ?? 0
                selectFilter(choices[(idx + delta + choices.count) % choices.count])
            }
            return
        default: break
        }
        if dashboard {
            switch key {
            case .left, .up: step(-1)
            case .right, .down: step(1)
            case .accept: if let currentPlatform { viewGames(currentPlatform) } else { settings(.platforms) }
            case .favorite: performHeader(.search)
            case .gameMenu: headerFocus = .search
            default: break
            }
            return
        }
        if key == .back {
            if !search.isEmpty { search = "" } else { go(.home) }
            return
        }
        let list = visible
        guard !list.isEmpty else { return }
        let idx = list.firstIndex(where: { $0.id == cursor }) ?? 0
        var dest = idx
        switch key {
        case .accept:
            start(list[idx])
            return
        case .favorite:
            favorite(list[idx])
            if page == .stars { cursor = visible.isEmpty ? nil : visible[min(idx, visible.count - 1)].id }
            return
        case .left: dest -= 1
        case .right: dest += 1
        case .up: dest = idx >= columns ? idx - columns : idx
        case .down: if (idx / columns + 1) * columns < list.count { dest = min(idx + columns, list.count - 1) }
        default: return
        }
        cursor = list[max(0, min(dest, list.count - 1))].id
    }
}

extension Input {
    static let directions: [Input] = [.left, .right, .up, .down]
    static let actions: [Input] = [
        .accept, .back, .favorite, .gameMenu, .previous, .next, .filterPrevious, .filterNext,
    ]
    var isTabShortcut: Bool {
        self == .previous || self == .next || self == .filterPrevious || self == .filterNext
    }
    var isDirection: Bool { Self.directions.contains(self) }
    var defaultButton: String {
        switch self {
        case .accept: return "A"
        case .back: return "B"
        case .favorite: return "X"
        case .gameMenu: return "Y"
        case .previous: return "LT"
        case .next: return "RT"
        case .filterPrevious: return "LB"
        case .filterNext: return "RB"
        default: return ""
        }
    }
    var defaultKey: (UInt16, String) {
        switch self {
        case .left: return (123, "←")
        case .right: return (124, "→")
        case .up: return (126, "↑")
        case .down: return (125, "↓")
        case .accept: return (36, "↩")
        case .back: return (53, "Esc")
        case .favorite: return (3, "F")
        case .gameMenu: return (1, "S")
        case .previous: return (12, "Q")
        case .next: return (14, "E")
        case .filterPrevious: return (33, "[")
        case .filterNext: return (30, "]")
        case .themes: return (65535, "⌘ T")
        }
    }
}
extension NavigationConfig {
    func button(_ input: Input) -> String {
        // Legacy mappings could assign Y before the game menu action existed.
        if input == .gameMenu, buttons[input.rawValue] == nil {
            let used = Input.actions.filter { $0 != .gameMenu }.map { buttons[$0.rawValue] ?? $0.defaultButton }
            return ["Y", "X", "A", "B", "LB", "RB", "LT", "RT"].first { !used.contains($0) } ?? "Y"
        }
        return buttons[input.rawValue] ?? input.defaultButton
    }
    func action(_ button: String) -> Input? { Input.actions.first { self.button($0) == button } }
    mutating func map(_ input: Input, button value: String) {
        guard Input.actions.contains(input), ["A", "B", "X", "Y", "LB", "RB", "LT", "RT"].contains(value) else {
            return
        }
        let old = button(input)
        if let previous = action(value) { buttons[previous.rawValue] = old }
        buttons[input.rawValue] = value
    }
    func code(_ input: Input) -> UInt16 { keys[input.rawValue] ?? input.defaultKey.0 }
    func label(_ input: Input) -> String { labels[input.rawValue] ?? input.defaultKey.1 }
    func keyboard(_ code: UInt16) -> Input? {
        (Input.directions + Input.actions).first { self.code($0) == (code == 76 ? 36 : code) }
    }
    mutating func map(_ input: Input, key: UInt16, label name: String) {
        let key = key == 76 ? UInt16(36) : key
        if let previous = keyboard(key) {
            keys[previous.rawValue] = code(input)
            labels[previous.rawValue] = label(input)
        }
        keys[input.rawValue] = key
        labels[input.rawValue] = name
    }
}
extension Model {
    func keyLabel(_ input: Input) -> String {
        navigation.code(input) == 49 ? t("Espaço", "Space") : navigation.label(input)
    }
    var navigation: NavigationConfig { prefs.navigation ?? NavigationConfig() }
    func configureInput(_ edit: (inout NavigationConfig) -> Void) {
        var draft = navigation
        edit(&draft)
        prefs.navigation = draft
        listening = nil
        save()
    }
    func record(_ event: NSEvent) {
        guard let input = listening else { return }
        let code = event.keyCode
        let special: [UInt16: String] = [
            123: "←", 124: "→", 125: "↓", 126: "↑", 53: "Esc", 36: "↩", 76: "↩", 49: t("Espaço", "Space"), 51: "⌫",
            48: "Tab", 117: "⌦", 115: "Home", 119: "End", 116: "PgUp", 121: "PgDn",
        ]
        guard let name = special[code] ?? event.charactersIgnoringModifiers?.uppercased(), !name.isEmpty else {
            return
        }
        configureInput { $0.map(input, key: code, label: name) }
    }
}
