import SwiftUI

struct Catalog: View {
    @Environment(\.candy) private var c
    @ObservedObject var m: Model
    @FocusState private var focus: Bool
    private var favoritesOnly: Bool { m.page == .stars || m.order == .favorites }
    private var searchField: some View {
        HStack(spacing: 10) {
            Symbol("magnifyingglass", size: 18)
            TextField(
                m.showingArchive
                    ? m.t("Buscar arquivados", "Search archive") : m.t("Buscar jogos", "Search games"),
                text: $m.search
            ).textFieldStyle(.plain).focused(
                $focus
            )
            .onSubmit {
                let results = m.visible
                if results.count == 1, let game = results.first { m.start(game) }
            }
            if !m.search.isEmpty {
                Button {
                    m.search = ""
                } label: {
                    Symbol("xmark.circle.fill", size: 17).frame(width: 24, height: 24)
                }.buttonStyle(.plain).accessibilityLabel(m.t("Limpar busca", "Clear search")).candyTip(
                    m.t("Limpar busca", "Clear search"))
            }
        }.padding(.horizontal, 15).frame(width: 240, height: 36).modifier(CandyField(focused: focus))
            .foregroundStyle(c.ink)
    }
    private var sortSegments: some View {
        let labels =
            [m.t("Nome A–Z", "Name A–Z"), m.t("Recentes", "Recent")]
            + (m.platformList != nil ? [m.t("Favoritos", "Favorites")] : [])
        return CandySegments(
            labels: labels,
            selected: Binding(
                get: { m.order.rawValue },
                set: { m.order = GameOrder(rawValue: $0) ?? .name }
            )
        ).frame(width: CGFloat(100 * labels.count))
    }
    var body: some View {
        let list = m.visible
        VStack(alignment: .leading, spacing: 20) {
            if let platform = m.platformList {
                HStack(spacing: 12) {
                    Icon("chevron.left", m.t("Voltar", "Back")) { m.handle(.back) }
                    searchField
                    sortSegments
                    Spacer(minLength: 0)
                    if m.showingArchive || m.hasArchive(platform) {
                        Button {
                            m.toggleArchiveView()
                        } label: {
                            GlyphLabel(m.showingArchive ? m.t("Arquivados", "Archived") : "", "archivebox")
                        }.buttonStyle(CandyKey(compact: true, padded: true, latched: m.showingArchive))
                            .candyTip(
                                m.showingArchive ? m.t("Ver jogos", "View games") : m.t("Arquivados", "Archived")
                            )
                            .accessibilityLabel(
                                m.showingArchive ? m.t("Ver jogos", "View games") : m.t("Arquivados", "Archived"))
                    }
                }
            } else {
                HStack(spacing: 12) {
                    Icon("chevron.left", m.t("Voltar às plataformas", "Back to platforms")) { m.go(.home) }
                    Text(m.pageTitle(m.page)).font(.space(29, .bold))
                    Spacer()
                    searchField
                    Icon("folder", m.t("Pastas de jogos", "Game folders")) {
                        m.settings(.files)
                    }
                }
                HStack {
                    TabShortcut(m: m, input: .filterPrevious)
                    CandySelect(m.filter.map(m.prefs.name) ?? m.t("Todas as plataformas", "All platforms")) {
                        [
                            CandyChoice(
                                m.t("Todas as plataformas", "All platforms"), checked: m.filter == nil,
                                divider: true
                            ) { m.selectFilter(nil) }
                        ]
                            + m.platforms.map { s in
                                CandyChoice(m.prefs.name(s), checked: m.filter == s) { m.selectFilter(s) }
                            }
                    }.frame(width: 220)
                    TabShortcut(m: m, input: .filterNext)
                    Text(m.countText(list.count)).foregroundStyle(c.dim)
                    Spacer()
                    sortSegments
                }
            }
            if m.platforms.isEmpty {
                NoPlatforms(m: m)
            } else if list.isEmpty {
                VStack(spacing: 16) {
                    Symbol(
                        !m.search.isEmpty ? "magnifyingglass" : favoritesOnly ? "heart" : "folder.badge.plus",
                        size: 25
                    ).emptyIcon(c)
                    Text(
                        !m.search.isEmpty
                            ? m.t("Nenhum resultado", "No results")
                            : favoritesOnly
                                ? m.t("Nenhum favorito aqui", "No favorites here")
                                : m.t("Nenhum jogo encontrado", "No games found")
                    ).font(.space(18, .semibold))
                    if !m.search.isEmpty {
                        Action(m.t("Limpar busca", "Clear search"), "xmark", primary: true) { m.search = "" }
                    } else if m.order == .favorites {
                        Action(m.t("Ver todos", "Show all"), "rectangle.stack", primary: true) { m.order = .name }
                    } else if m.page == .stars {
                        Text(
                            m.t(
                                "Clique no coração de um jogo para salvá-lo aqui.",
                                "Click the heart on a game to save it here.")
                        ).foregroundStyle(c.dim)
                        Action(m.t("Ver biblioteca", "View library"), "rectangle.stack.fill", primary: true) {
                            m.go(.games)
                        }
                    } else {
                        Action(m.t("Adicionar pasta", "Add folder"), "folder.badge.plus", primary: true) {
                            m.settings(.files)
                        }
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                GeometryReader { geo in
                    let columns = max(1, Int((geo.size.width + 18) / (geo.size.height < 385 ? 209 : 244)))
                    let selected =
                        (m.platformList != nil || m.pad != nil || m.cursor != nil) ? m.selectedGame?.id : nil
                    ScrollViewReader { proxy in
                        CandyScroll {
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 18), count: columns),
                                alignment: .leading, spacing: 18
                            ) {
                                ForEach(list) { g in
                                    GameTile(
                                        m: m, game: g, selected: g.id == selected,
                                        coverHeight: max(125, geo.size.height - 142)
                                    ).overlay(
                                        RoundedRectangle(cornerRadius: 16).strokeBorder(
                                            c.primary, lineWidth: g.id == selected ? 3 : 0)
                                    ).id(g.id)
                                }
                            }.padding(.bottom, 10)
                        }.onChange(of: selected, initial: true) { _, id in
                            guard let id else { return }
                            DispatchQueue.main.async {
                                if m.selectedGame?.id == id { proxy.scrollTo(id) }
                            }
                        }
                        .onChange(of: m.menuTarget) { _, id in
                            if let id { proxy.scrollTo(id) }
                        }
                        .onChange(of: columns, initial: true) { _, n in m.columns = n }
                    }
                }
            }
        }.onChange(of: m.filter) { m.cursor = nil }.onChange(of: m.search) { m.cursor = nil }
            .onAppear {
                if m.searchTrigger > 0 {
                    focus = true
                    m.searchTrigger = 0
                }
            }
            .onChange(of: m.searchTrigger) { _, v in
                if v > 0 {
                    focus = true
                    m.searchTrigger = 0
                }
            }
    }
}

struct GameTile: View {
    @Environment(\.candy) private var c
    @ObservedObject var m: Model
    let game: Game
    let selected: Bool
    let coverHeight: CGFloat
    var favorite: Bool { m.prefs.favorites.contains(game.path) }
    var player: String {
        game.system == .mac ? "macOS" : m.emulator(game.system).map(appName) ?? m.t("Configurar", "Configure")
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Button {
                    m.start(game)
                } label: {
                    Color.clear.aspectRatio(1, contentMode: .fit).frame(
                        maxWidth: .infinity, maxHeight: coverHeight
                    ).overlay {
                        if let image = Art.read(m.prefs.covers[game.path]) ?? Art.read(game.cover) {
                            Image(nsImage: image).resizable().scaledToFit().id(ObjectIdentifier(image))
                                .allowsHitTesting(false)
                        } else {
                            Artwork(system: game.system, override: m.prefs.wallpapers[game.system.id])
                        }
                    }.background(game.system.tint.opacity(0.3)).clipped().contentShape(Rectangle())
                }.buttonStyle(Tactile()).candyTip(m.t("Jogar ", "Play ") + game.name)
                    .accessibilityLabel(m.t("Jogar ", "Play ") + game.name)
                Button {
                    m.favorite(game)
                } label: {
                    Symbol(favorite ? "heart.fill" : "heart", size: 20)
                        .foregroundStyle(
                            favorite ? (c.keyInk == .white ? Color(0xff7392) : Color(0xab1632)) : c.keyInk
                        )
                        .frame(width: 34, height: 34)
                }.buttonStyle(CandyKey(compact: true, latched: favorite)).padding(10)
                    .accessibilityLabel(
                        favorite
                            ? m.t("Remover dos favoritos", "Remove from favorites")
                            : m.t("Favoritar", "Add to favorites")
                    )
                    .accessibilityAddTraits(favorite ? .isSelected : []).candyTip(
                        favorite
                            ? m.t("Remover dos favoritos", "Remove from favorites")
                            : m.t("Adicionar aos favoritos", "Add to favorites"))
            }
            VStack(alignment: .leading, spacing: 9) {
                Text(m.prefs.short(game.system).uppercased() + "  ·  " + game.ext).font(
                    .mono(12, active: selected)
                ).lineLimit(1).foregroundStyle(c.dim)
                Text(game.name).font(.space(16, selected ? .bold : .regular)).lineLimit(2, reservesSpace: true)
                    .contentShape(Rectangle()).onTapGesture {
                        m.cursor = game.id
                        UISounds.play(.move)
                    }.candyTip(game.path)
                HStack {
                    Button {
                        m.start(game)
                    } label: {
                        GlyphLabel(m.t("Jogar", "Play"), "play.fill").fixedSize().font(
                            .space(13, selected ? .bold : .regular))
                    }.buttonStyle(CandyKey(main: selected, compact: true, padded: true)).lift()
                    Spacer()
                    Button {
                        m.settings(.platforms, system: game.system)
                    } label: {
                        HStack(spacing: 5) {
                            Text(player).lineLimit(1)
                            Symbol("chevron.down", size: 13)
                        }
                        .font(.space(12)).foregroundStyle(c.dim).frame(height: 32)
                    }.buttonStyle(Tactile()).lift()
                }
            }.padding(14)
        }.background(c.sheet).clipShape(RoundedRectangle(cornerRadius: 16)).ring()
            .candyMenu(card: m.platformList == nil ? nil : GameMenuTarget(m: m, game: game)) {
                if m.platformList != nil { return m.gameChoices(game) }
                var choices = [
                    CandyChoice(m.t("Jogar", "Play"), "play.fill") { m.start(game) },
                    CandyChoice(
                        favorite
                            ? m.t("Remover dos favoritos", "Remove from favorites")
                            : m.t("Adicionar aos favoritos", "Add to favorites"),
                        favorite ? "heart.slash" : "heart", divider: true
                    ) { m.favorite(game) },
                    CandyChoice(m.t("Trocar capa…", "Change cover…"), "photo") { m.chooseArt(game: game) },
                ]
                if m.prefs.covers[game.path] != nil {
                    choices.append(
                        CandyChoice(m.t("Restaurar capa", "Reset cover"), "arrow.counterclockwise") {
                            m.prefs.covers[game.path] = nil
                            m.save()
                        })
                }
                return choices + [
                    CandyChoice(m.t("Mostrar no Finder", "Show in Finder"), "folder", divider: true) {
                        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: game.path)])
                    },
                    CandyChoice(m.t("Configurar plataforma", "Configure platform"), "slider.horizontal.3") {
                        m.setup(game.system)
                    },
                ]
            }
    }
}

extension Model {
    func gameChoices(_ game: Game) -> [CandyChoice] {
        let liked = prefs.favorites.contains(game.path)
        var items = [
            CandyChoice(
                liked ? t("Remover dos favoritos", "Remove from favorites") : t("Favoritar", "Add to favorites"),
                liked ? "heart.slash" : "heart"
            ) { self.favorite(game) },
            CandyChoice(t("Trocar capa…", "Change cover…"), "photo") { self.chooseArt(game: game) },
        ]
        if prefs.covers[game.path] != nil {
            items.append(
                CandyChoice(t("Restaurar capa", "Reset cover"), "arrow.counterclockwise") {
                    self.prefs.covers[game.path] = nil
                    self.save()
                })
        }
        items.append(
            CandyChoice(
                isArchived(game) ? t("Desarquivar", "Unarchive") : t("Arquivar", "Archive"),
                "archivebox", divider: true
            ) { self.toggleArchive(game) })
        items.append(CandyChoice(t("Excluir…", "Delete…"), "trash") { self.requestDelete(game) })
        if !showingArchive && hasArchive(game.system) {
            items.append(
                CandyChoice(t("Ver arquivados", "View archive"), "tray.full") { self.toggleArchiveView() })
        }
        return items
    }
}

struct TrashConfirmation: View {
    @ObservedObject var m: Model
    let game: Game
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            GlyphLabel(m.t("Mover para o Lixo?", "Move to Trash?"), "trash", size: 23).font(.space(19, .bold))
            Text(game.name).font(.space(16, .semibold)).lineLimit(2)
            Text(
                m.t(
                    "O arquivo abaixo será movido para o Lixo do macOS.",
                    "This file will be moved to the macOS Trash.")
            )
            .font(.space(14)).fixedSize(horizontal: false, vertical: true)
            Text(game.path).font(.space(13)).foregroundStyle(m.palette.dim).fixedSize(
                horizontal: false, vertical: true)
            CandySeparator()
            HStack {
                Button(m.t("Cancelar", "Cancel")) { m.deletion = nil }
                    .buttonStyle(CandyKey(padded: true)).keyboardShortcut(.cancelAction)
                    .overlay {
                        if !m.trashSelected {
                            RoundedRectangle(cornerRadius: 13).inset(by: -3).stroke(m.palette.ink, lineWidth: 2)
                                .allowsHitTesting(false)
                        }
                    }
                Spacer()
                Button(m.t("Mover para o Lixo", "Move to Trash")) { m.confirmDelete() }
                    .buttonStyle(CandyKey(main: true, danger: true, padded: true))
                    .overlay {
                        if m.trashSelected {
                            RoundedRectangle(cornerRadius: 13).inset(by: -3).stroke(m.palette.ink, lineWidth: 2)
                                .allowsHitTesting(false)
                        }
                    }
            }
        }.padding(20).plate(m.palette).padding(m.palette.dialogWall).frame(width: 480)
            .candyPanel(m.palette, header: 0, rim: 5).environment(\.candy, m.palette)
    }
}
