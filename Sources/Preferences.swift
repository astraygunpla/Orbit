import SwiftUI

struct OrbitSettings: View {
    @ObservedObject var m: Model
    let resize: (SettingsTab) -> Void
    let close: () -> Void
    @State private var confirming: SystemID?
    @Environment(\.colorSchemeContrast) private var contrast
    private var c: Candy { m.palette.contrast(contrast == .increased) }
    private var nav: NavigationConfig { m.navigation }
    private var gamepad: Bool { m.deviceTab == 0 }
    var body: some View {
        let side = c.settingsWall
        ZStack(alignment: .topLeading) {
            GlassWeb(
                kind: .settings, c: c, tab: m.preferencesTab.rawValue, english: m.english,
                sound: m.prefs.interfaceSounds ?? true, model: m, close: close)
            WindowHandle().frame(width: 565, height: 42)
                .padding(.top, side).padding(.leading, 30)
            if m.preferencesTab != .general {
                VStack(alignment: .leading, spacing: 10) {
                    if m.preferencesTab == .platforms, let id = m.editingPlatform {
                        PlatformEditor(m: m, id: id).id(id)
                    } else {
                        Group {
                            switch m.preferencesTab {
                            case .general: EmptyView()
                            case .navigation: navigationView
                            case .files: GameFolders(m: m)
                            case .platforms: PlatformSettings(m: m, confirming: $confirming)
                            case .themes: ThemeSelector(m: m)
                            }
                        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        HStack {
                            if m.preferencesTab == .platforms {
                                Button {
                                    m.newPlatform()
                                } label: {
                                    GlyphLabel(m.t("Nova plataforma", "New platform"), .add)
                                }.buttonStyle(CandyKey(compact: true, padded: true))
                            }
                            if m.preferencesTab == .files {
                                Button {
                                    m.chooseFolders()
                                } label: {
                                    GlyphLabel(m.t("Adicionar pasta…", "Add folder…"), .folderAdd)
                                }.buttonStyle(CandyKey(compact: true, padded: true))
                            }
                            if m.preferencesTab == .themes && m.pendingTheme != nil {
                                Button(m.t("Cancelar", "Cancel")) { m.chooseTheme(.back) }.buttonStyle(
                                    CandyKey(compact: true, padded: true))
                            }
                            if m.preferencesTab == .navigation {
                                Button(m.t("Restaurar padrões", "Restore defaults")) {
                                    m.configureInput { $0 = NavigationConfig() }
                                }.buttonStyle(CandyKey(compact: true, padded: true))
                            }
                            Spacer()
                            Button(m.t("Concluído", "Done")) {
                                if m.preferencesTab == .themes { m.chooseTheme(.accept) }
                                close()
                            }.buttonStyle(CandyKey(main: confirming == nil, padded: true))
                                .keyboardShortcut(.defaultAction)
                        }
                    }
                }.padding(.horizontal, 20 + side)
                    .padding(.top, 130 + side).padding(.bottom, 20 + side * 1.2)
                    .foregroundStyle(c.ink).environment(\.colorScheme, c.dark ? .dark : .light)
            }
        }.frame(width: 688, height: m.preferencesTab.contentHeight)
            .floatingShell(wall: side, margin: SettingsWindow.shadowMargin)
            .orbitFont(14).environment(\.candy, c).preferredColorScheme(.dark)
            .onChange(of: m.preferencesTab) { _, tab in
                confirming = nil
                resize(tab)
            }
            .onChange(of: m.deviceTab) { _, _ in m.listening = nil }
    }
    func bindings(_ inputs: [Input]) -> some View {
        VStack(spacing: 7) {
            ForEach(inputs, id: \.rawValue) { input in
                HStack {
                    Text(m.inputTitle(input)).orbitFont(13, m.listening == input ? .bold : .regular)
                        .lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 4)
                    if gamepad {
                        CandySelect(nav.button(input)) {
                            ["A", "B", "X", "Y", "LB", "RB", "LT", "RT"].map { button in
                                CandyChoice(button, checked: nav.button(input) == button) {
                                    m.configureInput { $0.map(input, button: button) }
                                }
                            }
                        }.frame(width: 82).accessibilityLabel(m.inputTitle(input))
                    } else {
                        Button {
                            m.listening = m.listening == input ? nil : input
                        } label: {
                            Text(m.listening == input ? m.t("Aguardando…", "Listening…") : m.keyLabel(input))
                                .orbitFont(13).frame(width: 98, height: 30)
                        }.buttonStyle(CandyKey(compact: true, latched: m.listening == input))
                            .accessibilityLabel(
                                m.inputTitle(input)
                            ).accessibilityValue(m.keyLabel(input))
                    }
                }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
    var navigationView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                CandySegments(
                    labels: [m.t("Controle", "Gamepad"), m.t("Teclado", "Keyboard")], selected: $m.deviceTab
                ).frame(width: 200)
                Spacer()
                if gamepad {
                    Circle().fill(m.pad == nil ? c.dim : c.primary).frame(width: 7, height: 7)
                    Text(m.pad == nil ? m.t("Desconectado", "Disconnected") : m.t("Conectado", "Connected"))
                        .foregroundStyle(c.dim)
                }
            }
            Text(
                m.listening == nil
                    ? m.t(
                        "Se a entrada já estiver em uso, as duas ações trocam de atalho.",
                        "Choosing an input already in use swaps the two bindings.")
                    : m.t(
                        "Pressione uma tecla sem modificadores ou clique de novo para cancelar.",
                        "Press a key without modifiers or click again to cancel.")
            )
            .orbitFont(13).foregroundStyle(m.listening == nil ? c.dim : c.ink)
            CandyScroll {
                VStack(spacing: 7) {
                    if gamepad {
                        VStack(spacing: 4) {
                            Toggle(
                                m.t("Analógico esquerdo", "Left stick"),
                                isOn: Binding(
                                    get: { nav.stick }, set: { v in m.configureInput { $0.stick = v } })
                            ).toggleStyle(CandySwitch())
                            CandySlider(
                                title: m.t("Zona morta", "Dead zone"), range: 10...90, step: 1, unit: "%",
                                value: Binding(
                                    get: { nav.deadZone * 100 },
                                    set: { v in m.configureInput { $0.deadZone = v / 100 } })
                            ).disabled(!nav.stick).opacity(nav.stick ? 1 : 0.45)
                            CandySlider(
                                title: m.t("Intervalo de repetição", "Repeat interval"), range: 65...300,
                                step: 5,
                                unit: " ms",
                                value: Binding(
                                    get: { nav.repeatDelay },
                                    set: { v in m.configureInput { $0.repeatDelay = v } }
                                ))
                        }.padding(11).candyCard(c)
                        CandySeparator(title: m.t("Botões", "Buttons"))
                    }
                    HStack(spacing: 12) {
                        bindings(
                            gamepad
                                ? [.accept, .back, .favorite, .gameMenu]
                                : Input.directions + [.accept, .back, .gameMenu])
                        CandySeparator(vertical: true)
                        bindings(
                            gamepad
                                ? [.previous, .next, .filterPrevious, .filterNext]
                                : [.previous, .next, .filterPrevious, .filterNext, .favorite])
                    }.padding(10).candyCard(c)
                }.padding(.vertical, 3)
            }.id(m.deviceTab)
        }
    }
}
extension Model {
    func inputTitle(_ input: Input) -> String {
        switch input {
        case .left: return t("Esquerda", "Left")
        case .right: return t("Direita", "Right")
        case .up: return t("Cima", "Up")
        case .down: return t("Baixo", "Down")
        case .accept: return t("Confirmar / jogar", "Confirm / play")
        case .back: return t("Voltar", "Back")
        case .favorite: return t("Buscar / favoritar", "Search / favorite")
        case .gameMenu: return t("Menu / opções", "Menu / options")
        case .previous: return t("Aba superior anterior", "Previous top tab")
        case .next: return t("Próxima aba superior", "Next top tab")
        case .filterPrevious: return t("Plataforma / ordem anterior", "Previous platform / sort")
        case .filterNext: return t("Próxima plataforma / ordem", "Next platform / sort")
        case .themes: return t("Temas", "Themes")
        }
    }
}

private struct WindowHandle: NSViewRepresentable {
    final class Handle: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
    func makeNSView(context: Context) -> Handle { Handle() }
    func updateNSView(_ nsView: Handle, context: Context) {}
}

extension SettingsTab {
    var contentHeight: CGFloat { self == .general ? 439 : 658 }
}
