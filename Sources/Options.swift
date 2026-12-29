import SwiftUI

struct Options: View {
    @Environment(\.candy) private var c
    @ObservedObject var m: Model
    let system: SystemID
    @State private var custom = false
    @State private var args = ""
    @State private var cover: String?
    @State private var galleryImage: GalleryImage?
    @State private var credit: CoverCredit?
    @State private var saveFailed = false
    @State private var revision = 0
    @State private var invalidCover = false
    init(m: Model, system: SystemID) {
        self.m = m
        self.system = system
        let template = m.prefs.directArgs[system.id] ?? ""
        _args = State(initialValue: template)
        _custom = State(initialValue: !template.isEmpty)
        _credit = State(initialValue: m.prefs.coverCredits?[system.id])
        _cover = State(initialValue: m.prefs.wallpapers[system.id])
    }
    @FocusState private var typing: Bool
    private var invalid: Bool { custom && !args.contains("{jogo}") && !args.contains("{game}") }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if m.galleryOpen {
                    Icon(.back, m.t("Voltar", "Back")) { m.galleryOpen = false }
                }
                Text((m.galleryOpen ? m.t("Galeria · ", "Gallery · ") : "") + m.prefs.name(system)).orbitFont(
                    21, .bold
                ).lineLimit(1).layoutPriority(1)
                    .candyTip(m.prefs.name(system))
                CandyVents().frame(maxWidth: 100).padding(.leading, 10)
                Spacer()
                Icon(.close, m.t("Fechar", "Close")) { m.panel = nil }
            }.padding(.horizontal, 26).padding(.top, 6).frame(height: 68).foregroundStyle(c.barInk)
            Group {
                if m.galleryOpen {
                    CoverGallery(m: m, system: system) { selection in
                        galleryImage = selection
                        credit = selection.cover.credit
                        invalidCover = false
                        saveFailed = false
                        m.galleryOpen = false
                    }
                } else {
                    form
                }
            }.padding(20).plate(c).padding(.horizontal, c.dialogWall).padding(.bottom, c.dialogWall)
                .padding(.top, 6).buttonStyle(CandyKey(compact: true, padded: true))
        }.frame(width: m.galleryOpen ? 778 : 596).orbitFont(14).candyPanel(c, header: 68)
    }
    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    GlyphLabel(m.t("Capa", "Cover"), .cover).orbitFont(16, .bold)
                    Spacer()
                    if cover != nil || galleryImage != nil {
                        Button(m.t("Restaurar", "Reset")) {
                            cover = nil
                            credit = nil
                            galleryImage = nil
                            saveFailed = false
                            invalidCover = false
                        }
                    }
                    Button {
                        typing = false
                        m.galleryOpen = true
                    } label: {
                        GlyphLabel(m.t("Galeria", "Gallery"), .library)
                    }
                    Button(m.t("Arquivo…", "File…")) {
                        guard let path = m.imagePath() else { return }
                        invalidCover = Art.read(path, refresh: true) == nil
                        if !invalidCover {
                            cover = path
                            credit = nil
                            galleryImage = nil
                            saveFailed = false
                            revision += 1
                        }
                    }
                }
                if invalidCover { GlyphLabel(m.unreadableCover, .warning) }
                if saveFailed {
                    GlyphLabel(
                        m.t(
                            "Não foi possível salvar a capa. Verifique o espaço disponível.",
                            "Could not save the cover. Check available storage."), .warning)
                }
                Group {
                    if let image = galleryImage {
                        GeometryReader { geo in
                            Image(decorative: image.thumbnail, scale: 1).resizable().scaledToFill()
                                .frame(width: geo.size.width, height: geo.size.height)
                        }
                    } else {
                        Artwork(system: system, override: cover).id(revision)
                    }
                }.frame(height: 173).clipShape(RoundedRectangle(cornerRadius: 12))
                if let credit {
                    HStack(alignment: .top, spacing: 10) {
                        Text(credit.pack + m.t(" · por ", " · by ") + credit.byline)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Link("Daijishō ↗", destination: GalleryPack.source).fixedSize()
                    }.orbitFont(13).foregroundStyle(c.dim)
                }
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
                    .orbitFont(13).foregroundStyle(invalid ? c.ink : c.dim).fixedSize(
                        horizontal: false, vertical: true)
                    TextEditor(text: $args).accessibilityLabel(m.t("Argumentos", "Arguments"))
                        .scrollIndicators(.hidden).orbitFont(14).focused(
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
                    if let galleryImage {
                        do { cover = try galleryImage.save() } catch {
                            saveFailed = true
                            return
                        }
                    }
                    if system != .mac { m.prefs.directArgs[system.id] = custom ? args : nil }
                    m.prefs.setWallpaper(cover, for: system, credit: credit)
                    m.save()
                    m.panel = nil
                }.buttonStyle(CandyKey(main: true, padded: true)).keyboardShortcut(.defaultAction).disabled(
                    invalid)
            }
        }
    }
}
