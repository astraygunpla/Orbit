import SwiftUI

struct Options: View {
    @Environment(\.candy) private var c
    @ObservedObject var m: Model
    let system: SystemID
    @State private var custom = false
    @State private var args = ""
    @State private var cover: String?
    @State private var revision = 0
    @State private var invalidCover = false
    init(m: Model, system: SystemID) {
        self.m = m
        self.system = system
        let template = m.prefs.directArgs[system.id] ?? ""
        _args = State(initialValue: template)
        _custom = State(initialValue: !template.isEmpty)
        _cover = State(initialValue: m.prefs.wallpapers[system.id])
    }
    @FocusState private var typing: Bool
    private var invalid: Bool { custom && !args.contains("{jogo}") && !args.contains("{game}") }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(m.prefs.name(system)).font(.space(21, .bold)).lineLimit(1).layoutPriority(1)
                    .candyTip(m.prefs.name(system))
                CandyVents().frame(maxWidth: 100).padding(.leading, 10)
                Spacer()
                Icon("xmark", m.t("Fechar", "Close")) { m.panel = nil }
            }.padding(.horizontal, 26).padding(.top, 6).frame(height: 68).foregroundStyle(c.barInk)
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        GlyphLabel(m.t("Capa", "Cover"), "photo").font(.space(16, .bold))
                        Spacer()
                        if cover != nil {
                            Button(m.t("Restaurar", "Reset")) {
                                cover = nil
                                invalidCover = false
                            }
                        }
                        Button(m.t("Trocar capa…", "Change cover…")) {
                            guard let path = m.imagePath() else { return }
                            invalidCover = Art.read(path, refresh: true) == nil
                            if !invalidCover {
                                cover = path
                                revision += 1
                            }
                        }
                    }
                    if invalidCover { GlyphLabel(m.unreadableCover, "exclamationmark.triangle") }
                    Artwork(system: system, override: cover).id(revision).frame(height: 173).clipShape(
                        RoundedRectangle(cornerRadius: 12))
                }
                if system != .mac {
                    CandySeparator()
                    Toggle(
                        m.t("Personalizar argumentos de inicialização", "Customize launch arguments"),
                        isOn: $custom
                    ).toggleStyle(CandySwitch())
                    if custom {
                        Text(
                            m.t(
                                "Um argumento por linha. Inclua {jogo} para o caminho do arquivo, sem aspas.",
                                "One argument per line. Include {game} for the file path, without quotes.")
                        )
                        .font(.space(13, .regular)).foregroundStyle(invalid ? c.ink : c.dim).fixedSize(
                            horizontal: false, vertical: true)
                        TextEditor(text: $args).accessibilityLabel(m.t("Argumentos", "Arguments"))
                            .scrollIndicators(.hidden).font(.space(14, .regular)).focused(
                                $typing
                            )
                            .scrollContentBackground(.hidden).frame(height: 68).padding(10).modifier(
                                CandyField(focused: typing, invalid: invalid))
                    }
                }
                HStack {
                    Button(m.t("Cancelar", "Cancel")) { m.panel = nil }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button(m.t("Concluído", "Done")) {
                        if system != .mac { m.prefs.directArgs[system.id] = custom ? args : nil }
                        m.prefs.wallpapers[system.id] = cover
                        m.save()
                        m.panel = nil
                    }.buttonStyle(CandyKey(main: true, padded: true)).keyboardShortcut(.defaultAction).disabled(
                        invalid)
                }
            }.padding(20).plate(c).padding(.horizontal, c.dialogWall).padding(.bottom, c.dialogWall).padding(
                .top, 6
            ).buttonStyle(CandyKey(compact: true, padded: true))
        }.frame(width: 596).font(.space(14, .regular)).candyPanel(c, header: 68)
    }
}
