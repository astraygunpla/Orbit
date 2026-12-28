import SwiftUI

struct OrbitSettings: View {
    @ObservedObject var m: Model
    let resize: (SettingsTab) -> Void
    let close: () -> Void
    @State private var confirming: SystemID?
    private var c: Candy { m.palette }
    private var nav: NavigationConfig { m.navigation }
    private var gamepad: Bool { m.deviceTab == 0 }
    func tab(_ i: SettingsTab, _ label: String, _ symbol: String) -> some View {
        CandyTab(label: label, icon: symbol, active: m.preferencesTab == i, ink: c.ink, lamp: c.lamp) {
            m.preferencesTab = i
            if i == .platforms && m.expandedPlatform == nil { m.expandedPlatform = m.filter ?? m.currentPlatform }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 20) {
                    Text(m.t("Configurações", "Settings")).font(.space(21, .bold))
                    CandyVents().frame(width: 120)
                    Spacer()
                }.frame(maxHeight: .infinity).overlay(WindowHandle())
                Icon("xmark", m.t("Fechar", "Close"), close)
            }.padding(.horizontal, c.dialogWall + 10).padding(.top, 10).frame(height: 68).foregroundStyle(c.barInk)
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 2) {
                    tab(.general, m.t("Geral", "General"), "gearshape")
                    tab(.navigation, m.t("Navegação", "Navigation"), "gamecontroller")
                    tab(.files, m.t("Arquivos", "Files"), "folder")
                    tab(.platforms, m.t("Plataformas", "Platforms"), "square.stack.3d.up")
                    tab(.themes, m.t("Temas", "Themes"), "paintpalette")
                }
                CandySeparator()
                if m.preferencesTab == .platforms, let id = m.editingPlatform {
                    PlatformEditor(m: m, id: id).id(id)
                } else {
                    Group {
                        switch m.preferencesTab {
                        case .general: generalView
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
                                GlyphLabel(m.t("Nova plataforma", "New platform"), "plus")
                            }.buttonStyle(CandyKey(compact: true, padded: true))
                        }
                        if m.preferencesTab == .files {
                            Button {
                                m.chooseFolders()
                            } label: {
                                GlyphLabel(m.t("Adicionar pasta…", "Add folder…"), "folder.badge.plus")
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
            }.padding(.horizontal, 16).padding(.vertical, 14).plate(c).padding(.horizontal, c.dialogWall)
                .padding(.top, 6).padding(.bottom, c.dialogWall)
        }.frame(width: 658, height: m.preferencesTab.contentHeight - 12).font(.space(14, .regular))
            .candyPanel(c, header: 68).environment(\.candy, c)
            .onChange(of: m.preferencesTab) { _, tab in
                confirming = nil
                resize(tab)
            }
            .onChange(of: m.deviceTab) { _, _ in m.listening = nil }
    }
    var generalView: some View {
        VStack(spacing: 15) {
            HStack {
                GlyphLabel(m.t("Idioma", "Language"), "globe")
                Spacer()
                CandySegments(
                    labels: ["Português", "English"],
                    selected: Binding(get: { m.english ? 1 : 0 }, set: { m.language($0 == 1 ? "en" : "pt") })
                ).frame(width: 224)
            }
            CandySeparator()
            Toggle(
                isOn: Binding(
                    get: { m.prefs.interfaceSounds ?? true },
                    set: { enabled in
                        m.prefs.interfaceSounds = enabled
                        UISounds.enabled = enabled
                        UISounds.play(.confirm)
                        m.save()
                    })
            ) {
                GlyphLabel(m.t("Sons da interface", "Interface sounds"), "speaker.wave.2")
            }.toggleStyle(CandySwitch())
        }.padding(16).background(c.sheet, in: RoundedRectangle(cornerRadius: 13))
    }
    func bindings(_ inputs: [Input]) -> some View {
        VStack(spacing: 7) {
            ForEach(inputs, id: \.rawValue) { input in
                HStack {
                    Text(m.inputTitle(input)).font(.space(13, m.listening == input ? .semibold : .regular))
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
                                .frame(width: 98, height: 30)
                        }.buttonStyle(CandyKey(compact: true, latched: m.listening == input)).accessibilityLabel(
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
            .font(.space(13, .regular)).foregroundStyle(m.listening == nil ? c.dim : c.ink)
            CandyScroll {
                VStack(spacing: 7) {
                    if gamepad {
                        VStack(spacing: 4) {
                            Toggle(
                                m.t("Analógico esquerdo", "Left stick"),
                                isOn: Binding(get: { nav.stick }, set: { v in m.configureInput { $0.stick = v } })
                            ).toggleStyle(CandySwitch())
                            CandySlider(
                                title: m.t("Zona morta", "Dead zone"), range: 10...90, step: 1, unit: "%",
                                value: Binding(
                                    get: { nav.deadZone * 100 },
                                    set: { v in m.configureInput { $0.deadZone = v / 100 } })
                            ).disabled(!nav.stick).opacity(nav.stick ? 1 : 0.45)
                            CandySlider(
                                title: m.t("Intervalo de repetição", "Repeat interval"), range: 65...300, step: 5,
                                unit: " ms",
                                value: Binding(
                                    get: { nav.repeatDelay }, set: { v in m.configureInput { $0.repeatDelay = v } }
                                ))
                        }.padding(11).background(c.sheet, in: RoundedRectangle(cornerRadius: 12))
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
                    }.padding(10).background(c.sheet, in: RoundedRectangle(cornerRadius: 12))
                }.padding(.vertical, 3)
            }.id(m.deviceTab)
        }
    }
}
extension Model {
    func keyLabel(_ input: Input) -> String {
        navigation.code(input) == 49 ? t("Espaço", "Space") : navigation.label(input)
    }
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
    var contentHeight: CGFloat { self == .general ? 380 : 618 }
}
