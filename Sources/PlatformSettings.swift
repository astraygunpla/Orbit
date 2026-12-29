import SwiftUI

struct PlatformSettings: View {
    @Environment(\.candy) private var c
    @Environment(\.accessibilityReduceMotion) private var reduce
    @ObservedObject var m: Model
    @Binding var confirming: SystemID?

    var body: some View {
        ScrollViewReader { proxy in
            CandyScroll {
                VStack(spacing: 8) {
                    if m.configurablePlatforms.isEmpty {
                        Text(
                            m.t(
                                "Use Nova plataforma para adicionar um console.",
                                "Use New platform to add a console.")
                        )
                        .foregroundStyle(c.dim).padding(.vertical, 24)
                    }
                    ForEach(m.configurablePlatforms) { s in
                        VStack(spacing: 8) {
                            CandyAccordionHeader(
                                title: m.prefs.name(s),
                                status: m.prefs.platformStates?[s.id] == .disabled
                                    ? m.t("Desativada", "Disabled") : nil, expanded: m.expandedPlatform == s
                            ) {
                                UISounds.play(.move)
                                withAnimation(reduce ? nil : .easeInOut(duration: 0.18)) {
                                    m.expandedPlatform = m.expandedPlatform == s ? nil : s
                                }
                            }
                            if m.expandedPlatform == s {
                                details(s).padding(.horizontal, 10).padding(.bottom, 4)
                            }
                        }.id(s)
                    }
                }.padding(.horizontal, 3).padding(.vertical, 4)
            }
            .onAppear { if let s = m.expandedPlatform { proxy.scrollTo(s, anchor: .top) } }
            .onChange(of: m.expandedPlatform) { _, s in
                confirming = nil
                if let s {
                    withAnimation(reduce ? nil : .easeInOut(duration: 0.2)) { proxy.scrollTo(s, anchor: .top) }
                }
            }
        }
    }

    func details(_ s: SystemID) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if s == .mac {
                HStack(spacing: 12) {
                    Symbol(.display, size: 34)
                    Text(
                        m.t(
                            "O macOS abre jogos em formato .app diretamente.",
                            "macOS opens .app games directly."))
                }
            } else {
                HStack(spacing: 10) {
                    if let app = m.emulator(s) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: app)).resizable().frame(
                            width: 46, height: 46)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(appName(app)).orbitFont(17, m.platforms.contains(s) ? .bold : .regular)
                                .lineLimit(1)
                            Text(app).orbitFont(12).lineLimit(1).truncationMode(.middle)
                                .foregroundStyle(c.dim).candyTip(app)
                        }
                    } else {
                        Symbol(.gamepad, size: 34).foregroundStyle(c.dim)
                        Text(m.t("Escolha um emulador compatível.", "Choose a compatible emulator."))
                            .foregroundStyle(c.dim)
                    }
                    Spacer()
                    CandySelect(m.t("Selecionar", "Choose")) {
                        [
                            CandyChoice(
                                m.prefs.customPlatforms?[s.id] == nil
                                    ? m.t("Automático", "Automatic") : m.t("Nenhum", "None"),
                                checked: m.prefs.selected[s.id] == nil,
                                divider: true
                            ) { m.setEmulator(s, nil) }
                        ]
                            + m.library.apps.map { path in
                                CandyChoice(
                                    appName(path)
                                        + (s.matches(path) ? m.t("  ·  Recomendado", "  ·  Recommended") : ""),
                                    checked: m.prefs.selected[s.id] == path
                                ) { m.setEmulator(s, path) }
                            } + [
                                CandyChoice(m.t("Outro aplicativo…", "Other application…"), .folder) {
                                    m.chooseApp(s)
                                }
                            ]
                    }.frame(width: 136)
                }
            }
            Text(m.t("Formatos   ", "Formats   ") + m.prefs.formats(s).joined(separator: "   ").uppercased())
                .orbitFont(12).foregroundStyle(c.dim)
            CandySeparator()
            if confirming == s {
                VStack(alignment: .leading, spacing: 10) {
                    Text(m.t("Excluir \(m.prefs.name(s))?", "Delete \(m.prefs.name(s))?")).orbitFont(15, .bold)
                    Text(
                        m.t(
                            "A plataforma e os ajustes serão excluídos sem opção de restaurar. As pastas voltarão à detecção automática. Jogos e favoritos serão mantidos.",
                            "The platform and its settings will be permanently deleted. Folders will use automatic detection. Games and favorites will be kept."
                        )
                    )
                    .orbitFont(13).foregroundStyle(c.dim).fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Spacer()
                        Button(m.t("Cancelar", "Cancel")) { confirming = nil }
                        Button(m.t("Excluir", "Delete")) {
                            confirming = nil
                            m.removePlatform(s)
                        }.buttonStyle(CandyKey(main: true, danger: true, compact: true, padded: true))
                    }.buttonStyle(CandyKey(compact: true, padded: true))
                }
            } else {
                HStack(spacing: 16) {
                    Toggle(
                        m.t("Plataforma ativa", "Enable platform"),
                        isOn: Binding(
                            get: { m.platforms.contains(s) }, set: { m.setEnabled(s, $0) }
                        )
                    ).toggleStyle(CandySwitch()).frame(width: 198)
                    Spacer()
                    if m.prefs.customPlatforms?[s.id] != nil {
                        Button {
                            m.editingPlatform = s
                        } label: {
                            GlyphLabel(m.t("Editar", "Edit"), .edit)
                        }.buttonStyle(CandyKey(compact: true, padded: true))
                    }
                    Button {
                        confirming = s
                    } label: {
                        GlyphLabel(
                            m.prefs.customPlatforms?[s.id] == nil
                                ? m.t("Excluir plataforma", "Delete platform") : m.t("Excluir", "Delete"),
                            .trash)
                    }.buttonStyle(CandyKey(compact: true, padded: true)).lift()
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(16).candyCard(c)
    }
}

private struct CandyAccordionHeader: View {
    @Environment(\.candy) private var c
    @State private var hover = false
    let title: String
    let status: String?
    let expanded: Bool
    let action: () -> Void
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .circular)
        let light = Color.white.opacity(c.dark ? 0.10 : 0.85)
        Button(action: action) {
            HStack {
                Text(title).lineLimit(1).orbitFont(14, expanded && status == nil ? .bold : .regular)
                Spacer()
                if let status { Text(status).orbitFont(12).foregroundStyle(c.dim) }
                Symbol(.down, size: 14).foregroundStyle(c.dim).rotationEffect(
                    .degrees(expanded ? 180 : 0))
            }.padding(.horizontal, 13).frame(height: 38)
                .background(hover ? c.sheet : Color.clear, in: shape)
                .overlay(shape.strokeBorder(light).offset(y: 1).clipShape(shape))
                .overlay(
                    shape.strokeBorder(
                        c.highContrast ? c.ink : c.dark ? .black.opacity(0.62) : Color(0x14141e).opacity(0.2))
                )
                .background(shape.strokeBorder(light).offset(y: 1))
                .contentShape(shape)
        }.buttonStyle(.plain).onHover { hover = $0 }
            .accessibilityRepresentation {
                DisclosureGroup(
                    title, isExpanded: Binding(get: { expanded }, set: { if $0 != expanded { action() } })
                ) { EmptyView() }
            }
    }
}
