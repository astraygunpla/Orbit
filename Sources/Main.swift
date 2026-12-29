import GameController
import SwiftUI

private struct LampCenter: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct MainView: View {
    @State private var lampCenter: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduce
    private var barHeight: CGFloat { max(78, c.edge + 56) }
    @ObservedObject var m: Model
    @Environment(\.colorSchemeContrast) private var contrast
    private var c: Candy { m.palette.contrast(contrast == .increased) }
    func headerButton(_ item: HeaderAction, _ icon: OrbitIcon, _ hint: String) -> some View {
        let focused = m.headerFocus == item
        return Icon(icon, hint) { m.performHeader(item) }
            .overlay {
                if focused {
                    RoundedRectangle(cornerRadius: 13).inset(by: -3)
                        .stroke(c.barInk, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .accessibilityAddTraits(focused ? .isSelected : [])
    }
    var header: some View {
        ZStack {
            HStack(spacing: 6) {
                Brand()
                GeometryReader { space in
                    // Reserve the centre for the tabs and their trigger labels.
                    CandyVents().frame(width: min(80, max(0, space.size.width / 2 - 228)))
                }.frame(height: 22).padding(.leading, 12)
                HStack(spacing: 8) {
                    headerButton(.search, .search, m.t("Buscar jogos  ⌘F", "Search games  ⌘F"))
                    headerButton(
                        .refresh, .sync,
                        m.t("Atualizar biblioteca  ⌘R", "Refresh library  ⌘R"))
                    headerButton(.settings, .settings, m.t("Configurações  ⌘,", "Settings  ⌘,"))
                }
            }
            HStack(spacing: 3) {
                TabShortcut(m: m, input: .previous).offset(y: -5)
                HStack(spacing: 3) {
                    ForEach(Page.allCases, id: \.self) { p in
                        CandyTab(
                            label: m.pageTitle(p), active: m.page == p, ink: c.barInk,
                            lamp: c.barInk == .white ? .white : c.primary
                        ) { m.selectTab(p) }
                        .background {
                            if p == m.page {
                                GeometryReader { geo in
                                    Color.clear.preference(
                                        key: LampCenter.self,
                                        value: geo.frame(in: .named("orbit-case")).midX - c.edge)
                                }
                            }
                        }
                    }
                }.selectionKeys(
                    count: Page.allCases.count,
                    selected: Binding(
                        get: { Page.allCases.firstIndex(of: m.page) ?? 0 },
                        set: { m.selectTab(Page.allCases[$0]) })
                )
                .focusEffectDisabled()
                TabShortcut(m: m, input: .next).offset(y: -5)
            }.environment(\.colorScheme, c.barInk == .white ? .dark : .light)
        }.padding(.horizontal, c.edge + 12).padding(.top, c.edge * 0.5).frame(height: barHeight)
            .foregroundStyle(
                c.barInk)
    }
    func key(_ label: String, _ hint: String) -> some View {
        HStack(spacing: 7) {
            CandyKbd(label: label, dark: c.bayInk == .white)
            Text(hint)
        }
    }
    func gameHint(_ input: Input, _ title: String) -> some View {
        HStack(spacing: 5) {
            if let pad = m.hintPad, !pad.mini {
                Image(systemName: pad.symbol(for: input, navigation: m.navigation)).imageScale(.large)
            } else {
                CandyKbd(label: m.keyLabel(input), dark: c.bayInk == .white)
            }
            Text(title)
        }
    }
    var footer: some View {
        HStack(spacing: 16) {
            if m.scanning || m.busy {
                CandySpinner()
                Text(
                    m.scanning
                        ? m.t("Atualizando biblioteca…", "Refreshing library…")
                        : m.t("Iniciando jogo…", "Starting game…")
                ).orbitFont(13)
            } else if !m.library.issues.isEmpty {
                Button {
                    m.settings(.files)
                } label: {
                    GlyphLabel(m.t("Verificar pastas", "Check folders"), .warning)
                }.buttonStyle(CandyKey(compact: true, padded: true))
            }
            Spacer()
            if m.platformList != nil {
                HStack(spacing: 14) {
                    gameHint(.accept, m.t("Jogar", "Play"))
                    gameHint(.back, m.t("Voltar", "Back"))
                    gameHint(.favorite, m.t("Buscar", "Search"))
                    gameHint(.gameMenu, m.t("Opções", "Options"))
                    HStack(spacing: 5) {
                        if m.usesPadTabShortcuts {
                            ForEach([Input.filterPrevious, .filterNext], id: \.rawValue) { key in
                                Text(m.tabShortcut(key)).orbitFont(12)
                                    .frame(minWidth: 22, minHeight: 16)
                                    .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(lineWidth: 1.3))
                            }
                        } else {
                            CandyKbd(
                                label: [Input.filterPrevious, .filterNext].map(m.keyLabel).joined(
                                    separator: "  "),
                                dark: c.bayInk == .white)
                        }
                        Text(m.t("Ordenar", "Sort"))
                    }
                }.fixedSize()
            } else if let focused = m.headerFocus {
                let labels = [
                    m.t("Buscar", "Search"), m.t("Atualizar", "Refresh"), m.t("Configurações", "Settings"),
                ]
                if m.hintPad != nil {
                    Symbol(.dpad, size: 18)
                } else {
                    key(
                        [Input.left, .right].map(m.keyLabel).joined(separator: "  "), m.t("Navegar", "Navigate")
                    )
                }
                gameHint(.accept, labels[focused.rawValue])
                gameHint(.back, m.t("Voltar", "Back"))
            } else if m.dashboard {
                if m.hintPad == nil {
                    key(
                        [Input.left, .right].map(m.keyLabel).joined(separator: "  "), m.t("Navegar", "Navigate")
                    )
                }
                gameHint(
                    .accept,
                    m.platforms.isEmpty
                        ? m.t("Gerenciar plataformas", "Manage platforms") : m.t("Ver jogos", "View games"))
                gameHint(.favorite, m.t("Buscar", "Search"))
                gameHint(.gameMenu, "Menu")
            } else if let pad = m.hintPad {
                HStack(spacing: 6) {
                    Symbol(.dpad, size: 18)
                    Text(m.t("Navegar", "Navigate")).padding(.trailing, 9)
                    Image(systemName: pad.symbol(for: .accept, navigation: m.navigation))
                    Text(m.t("Jogar", "Play")).padding(.trailing, 9)
                    Image(systemName: pad.symbol(for: .back, navigation: m.navigation))
                    Text(m.t("Voltar", "Back")).padding(.trailing, 9)
                    if !pad.mini {
                        Image(systemName: pad.symbol(for: .favorite, navigation: m.navigation))
                        Text(m.page == .stars ? m.t("Remover", "Remove") : m.t("Favoritar", "Add favorite"))
                    }
                }.imageScale(.large)
            } else {
                key(m.keyLabel(.back), m.t("Voltar", "Back"))
                key("⌘ F", m.t("Buscar", "Search"))
            }
        }.orbitFont(13).foregroundStyle(c.bayInk.opacity(0.93))
            .frame(height: 44).padding(.bottom, c.edge * 0.45).padding(.horizontal, c.edge + 8)
    }
    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                if m.dashboard { Dashboard(m: m) } else { Catalog(m: m).padding(18) }
            }.clipShape(RoundedRectangle(cornerRadius: 9)).foregroundStyle(c.ink)
                .environment(\.colorScheme, c.dark ? .dark : .light)
                .padding(.horizontal, c.edge).padding(.top, 6)
            footer
        }.coordinateSpace(name: "orbit-case")
            .onPreferenceChange(LampCenter.self) { lampCenter = $0 }
            .padding(24)
            .background(
                GlassWeb(kind: .main, c: c, header: barHeight, lamp: lampCenter).allowsHitTesting(false)
                    .accessibilityHidden(true)
            )
            .background(c.desk)
            .frame(minWidth: 920, minHeight: 614)
            .orbitFont(14).preferredColorScheme(.dark)
            .overlay(alignment: .bottom) {
                VStack(spacing: 8) {
                    ForEach(m.notices.suffix(3)) { notice in
                        CandyNotice(m: m, item: notice, c: c)
                            .transition(reduce ? .identity : .opacity)
                    }
                }.padding(.bottom, m.dashboard ? 138 : 88)
            }.animation(reduce ? nil : .easeOut(duration: 0.14), value: m.notices.map(\.id))
            .sheet(item: $m.deletion) { game in
                TrashConfirmation(m: m, game: game).presentationBackground(.clear)
            }
            .sheet(item: $m.panel) { system in Options(m: m, system: system).presentationBackground(.clear) }
            .sheet(
                isPresented: Binding(
                    get: { m.error != nil && m.panel == nil }, set: { if !$0 { m.error = nil } })
            ) { CandyAlert(m: m).presentationBackground(.clear) }
            .environment(\.candy, c)
    }
}

final class SettingsWindow: NSWindow {
    // The shadow is drawn from the outer silhouette rather than the window's rectangular bounds.
    static let shadowMargin: CGFloat = 18
    func resize(for tab: SettingsTab) {
        let height = tab.contentHeight + 2 * SettingsWindow.shadowMargin
        guard frame.height != height else { return }
        var rect = frame
        rect.origin.y = max(frame.maxY - height, screen?.visibleFrame.minY ?? frame.maxY - height)
        rect.size.height = height
        setFrame(rect, display: true)
    }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func performClose(_ sender: Any?) { close() }
}

@main
@MainActor
final class OrbitApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model = Model()
    let pads = PadManager()
    var window: NSWindow!
    var monitor: Any?
    var preferences: SettingsWindow?
    static func main() {
        let app = NSApplication.shared
        let delegate = OrbitApp()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
    func setupMenu() {
        let m = model
        preferences?.title = m.t("Configurações", "Settings")
        let bar = NSMenu()
        bar.font = OrbitFont.regular.native(14)
        func menu(_ title: String, _ entries: [(String, Selector, String)]) {
            let item = NSMenuItem()
            bar.addItem(item)
            let sub = NSMenu(title: title)
            sub.font = bar.font
            item.submenu = sub
            for (title, sel, key) in entries { sub.addItem(withTitle: title, action: sel, keyEquivalent: key) }
        }
        menu(
            "Orbit",
            [
                (m.t("Configurações…", "Settings…"), #selector(configure), ","),
                (m.t("Temas Candyglass…", "Candyglass themes…"), #selector(themes), "t"),
                (m.t("Ocultar Orbit", "Hide Orbit"), #selector(NSApplication.hide(_:)), "h"),
                (m.t("Encerrar Orbit", "Quit Orbit"), #selector(NSApplication.terminate(_:)), "q"),
            ])
        menu(
            m.t("Biblioteca", "Library"),
            [
                (m.t("Buscar jogos", "Search games"), #selector(search), "f"),
                (m.t("Atualizar", "Refresh"), #selector(refresh), "r"),
                (m.t("Emuladores…", "Emulators…"), #selector(emulators), "e"),
                (m.t("Arquivos…", "Files…"), #selector(folders), "o"),
                (m.t("Adicionar plataforma…", "Add platform…"), #selector(addPlatform), "n"),
            ])
        menu(
            m.t("Editar", "Edit"),
            [
                (m.t("Desfazer", "Undo"), Selector(("undo:")), "z"),
                (m.t("Recortar", "Cut"), #selector(NSText.cut(_:)), "x"),
                (m.t("Copiar", "Copy"), #selector(NSText.copy(_:)), "c"),
                (m.t("Colar", "Paste"), #selector(NSText.paste(_:)), "v"),
                (m.t("Selecionar tudo", "Select all"), #selector(NSText.selectAll(_:)), "a"),
            ])
        menu(
            m.t("Janela", "Window"),
            [
                (m.t("Minimizar", "Minimize"), #selector(NSWindow.miniaturize(_:)), "m"),
                (m.t("Fechar", "Close"), #selector(NSWindow.performClose(_:)), "w"),
                (m.t("Tela cheia", "Full screen"), #selector(NSWindow.toggleFullScreen(_:)), ""),
            ])
        NSApp.mainMenu = bar
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        UISounds.enabled = model.prefs.interfaceSounds ?? true
        NSApp.appearance = NSAppearance(named: .darkAqua)
        model.openPreferences = { [weak self] in self?.presentSettings() }
        model.updateMenu = { [weak self] in self?.setupMenu() }
        setupMenu()
        let frame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1400, height: 900)
        let size = NSSize(width: min(1240, frame.width - 50), height: min(790, frame.height - 60))
        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.delegate = self
        window.title = "Orbit"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(srgbRed: 0.102, green: 0.102, blue: 0.122, alpha: 1)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: MainView(m: model))
        host.sizingOptions = [.minSize]
        window.contentView = host
        window.setContentSize(size)
        window.center()
        window.setFrameAutosaveName("OrbitWindow")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        model.reload(false)
        pads.allowsDpad = { [weak self] in
            guard let self else { return false }
            return !self.model.dashboard || self.model.headerFocus != nil
                || self.preferences?.isKeyWindow == true
                || CandyPopup.shared.showingMenu
        }
        pads.options = { [weak self] in self?.model.navigation ?? NavigationConfig() }
        pads.onChange = { [weak self] pad in self?.model.pad = pad }
        pads.onInput = { [weak self] key in
            guard let self, NSApp.isActive else { return }
            self.model.noteInput(.controller)
            if self.model.deletion != nil {
                guard let sheet = self.window.attachedSheet, sheet.isKeyWindow else { return }
                UISounds.input(key)
                self.pads.stop()
                self.model.handle(key)
                return
            }
            guard NSApp.modalWindow == nil else { return }
            UISounds.input(key)
            if CandyPopup.shared.showingMenu {
                let sort =
                    self.model.platformList != nil && self.window.isKeyWindow
                    && (key == .filterPrevious || key == .filterNext)
                CandyPopup.shared.navigate(key)
                if sort { self.model.handle(key) }
                return
            }
            if self.model.error != nil && self.model.panel == nil {
                if key == .back || key == .accept { self.model.error = nil }
                return
            }
            if self.preferences?.isKeyWindow == true {
                guard NSApp.modalWindow == nil else { return }
                self.settingsInput(key)
                return
            }
            if self.model.panel != nil {
                if self.model.galleryOpen {
                    self.model.galleryInput.send(key)
                    return
                }
                if key == .back && self.window.attachedSheet?.attachedSheet == nil && NSApp.modalWindow == nil {
                    self.model.panel = nil
                }
                return
            }
            guard self.window.isKeyWindow, self.window.attachedSheet == nil, NSApp.modalWindow == nil else {
                return
            }
            if self.window.firstResponder is NSTextView { self.window.makeFirstResponder(nil) }
            if key == .accept || key == .back { self.pads.stop() }
            self.model.handle(key)
        }
        pads.begin()
        monitor = NSEvent.addLocalMonitorForEvents(matching: [
            .keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel,
        ]) { [weak self] e in
            if e.type == .keyDown { self?.model.noteInput(.keyboard) }
            if CandyPopup.shared.intercept(e) { return nil }
            if let self, e.type == .keyDown, e.window === self.window, self.window.attachedSheet == nil,
                !(self.window.firstResponder is NSTextView),
                e.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
                e.charactersIgnoringModifiers == "z", self.model.undoArchive != nil
            {
                self.model.undoArchiveChange()
                return nil
            }
            if e.type == .leftMouseDown || e.type == .rightMouseDown, self?.model.headerFocus != nil {
                self?.model.headerFocus = nil
            }
            guard e.type == .keyDown else { return e }
            guard let self, e.modifierFlags.intersection([.command, .control, .option]).isEmpty else {
                return e
            }
            if self.model.galleryOpen, let sheet = self.window.attachedSheet, e.window === sheet,
                !(sheet.firstResponder is NSTextView)
            {
                let actions: [UInt16: Input] = [
                    123: .left, 124: .right, 125: .down, 126: .up, 36: .accept,
                    76: .accept, 116: .filterPrevious, 121: .filterNext, 53: .back,
                ]
                if let action = actions[e.keyCode] {
                    self.model.galleryInput.send(action)
                    return nil
                }
            }
            if let prefs = self.preferences, e.window === prefs {
                if self.model.listening != nil {
                    if !e.isARepeat && !e.modifierFlags.contains(.shift) { self.model.record(e) }
                    return nil
                }
                if self.model.editingPlatform != nil && self.model.preferencesTab == .platforms {
                    if e.keyCode == 53 {
                        self.model.editingPlatform = nil
                        return nil
                    }
                    return e
                }
                if e.keyCode == 53 {
                    prefs.close()
                    return nil
                }
                if SelectionKeys.handles(e) || GlassWeb.ownsNavigation(e) { return e }
                if self.model.preferencesTab == .general && (e.keyCode == 36 || e.keyCode == 76) {
                    prefs.close()
                    return nil
                }
                if let key = self.model.navigation.keyboard(e.keyCode),
                    key == .previous || key == .next
                        || (self.model.preferencesTab == .platforms
                            && (key == .filterNext || key == .filterPrevious))
                        || (self.model.preferencesTab == .themes
                            && (key.isDirection || key == .accept || key == .back))
                {
                    if !e.isARepeat || key.isDirection {
                        UISounds.input(key)
                        self.settingsInput(key)
                    }
                    return nil
                }
                return e
            }
            guard e.window === self.window, self.model.panel == nil, self.window.attachedSheet == nil else {
                return e
            }
            if self.window.firstResponder is NSTextView {
                if e.keyCode == 53 {
                    self.window.makeFirstResponder(nil)
                    return nil
                }
                return e
            }
            if SelectionKeys.handles(e) { return e }
            guard let input = self.model.navigation.keyboard(e.keyCode) else { return e }
            if !e.isARepeat || input.isDirection {
                UISounds.input(input)
                self.model.handle(input)
            }
            return nil
        }
    }
    func settingsInput(_ key: Input) {
        if model.editingPlatform != nil && model.preferencesTab == .platforms {
            if key == .back { model.editingPlatform = nil }
            return
        }
        if model.preferencesTab == .themes && (key.isDirection || key == .accept) {
            model.chooseTheme(key)
            return
        }
        switch key {
        case .back: preferences?.close()
        case .filterPrevious: model.stepSettingsPlatform(-1)
        case .filterNext: model.stepSettingsPlatform(1)
        case .left, .previous: model.moveSettings(-1)
        case .right, .next: model.moveSettings(1)
        default: break
        }
    }
    @objc func themes() { model.settings(.themes) }
    @objc func addPlatform() { model.newPlatform() }
    @objc func configure() { model.settings(.general) }
    @objc func emulators() { model.settings(.platforms, system: model.filter ?? model.currentPlatform) }
    @objc func folders() { model.settings(.files) }
    func presentSettings() {
        if preferences == nil {
            let panel = SettingsWindow(
                contentRect: NSRect(
                    x: 0, y: 0, width: 688 + 2 * SettingsWindow.shadowMargin,
                    height: SettingsTab.platforms.contentHeight + 2 * SettingsWindow.shadowMargin),
                styleMask: .borderless,
                backing: .buffered, defer: false)
            panel.isReleasedWhenClosed = false
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.hasShadow = false
            panel.title = model.t("Configurações", "Settings")
            panel.delegate = self
            let host = NSHostingView(
                rootView: OrbitSettings(m: model, resize: { [weak panel] tab in panel?.resize(for: tab) }) {
                    [weak panel] in panel?.close()
                })
            host.sizingOptions = []
            panel.contentView = host
            panel.center()
            preferences = panel
        }
        preferences?.resize(for: model.preferencesTab)
        preferences?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification: Notification) {
        if notification.object as? NSWindow === window { preferences?.close() }
        if notification.object as? NSWindow === preferences {
            model.pendingTheme = nil
            model.editingPlatform = nil
            model.listening = nil
        }
    }
    func windowDidResignKey(_ notification: Notification) {
        CandyPopup.shared.close()
        model.headerFocus = nil
        if notification.object as? NSWindow === preferences { model.listening = nil }
    }
    @objc func search() {
        window.makeKeyAndOrderFront(nil)
        model.pendingTheme = nil
        model.findGames()
    }
    @objc func refresh() { model.reload() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
extension PadLabels {
    func symbol(for input: Input, navigation: NavigationConfig) -> String {
        let key = mini ? input.defaultButton : navigation.button(input)
        return symbols[key] ?? [
            "LT": "lt.rectangle.roundedtop", "RT": "rt.rectangle.roundedtop",
            "LB": "lb.rectangle.roundedbottom",
            "RB": "rb.rectangle.roundedbottom",
        ][key] ?? key.lowercased() + ".circle"
    }
}
