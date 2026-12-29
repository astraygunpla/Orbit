import SwiftUI

struct CoverGallery: View {
    @ObservedObject var m: Model
    @Environment(\.candy) private var c
    let choices: [GalleryCover]
    let choose: (GalleryImage) -> Void
    @State private var query = ""
    @State private var cursor = 0
    @State private var images: [URL: GalleryImage] = [:]
    @State private var failed: Set<URL> = []
    @State private var retry = 0
    @FocusState private var searching: Bool
    private let count = 6

    init(m: Model, system: SystemID, choose: @escaping (GalleryImage) -> Void) {
        self.m = m
        let key = GalleryPack.key(system, name: m.prefs.name(system))
        choices = GalleryPack.covers(for: key)
        self.choose = choose
    }
    private var filtered: [GalleryCover] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty
            ? choices
            : choices.filter {
                $0.credit.pack.localizedStandardContains(text)
                    || $0.credit.byline.localizedStandardContains(text)
            }
    }
    private var page: Int { cursor / count }
    private var visible: [GalleryCover] { Array(filtered.dropFirst(page * count).prefix(count)) }
    private var pageCount: Int { (filtered.count + count - 1) / count }

    private func activate(_ item: GalleryCover) {
        if let image = images[item.id] {
            UISounds.play(.confirm)
            choose(image)
        } else if failed.contains(item.id) {
            failed.remove(item.id)
            retry += 1
        }
    }
    private func move(_ key: Input) {
        if key == .back {
            m.galleryOpen = false
            return
        }
        searching = false
        guard !filtered.isEmpty else { return }
        switch key {
        case .left: cursor = max(0, cursor - 1)
        case .right: cursor = min(filtered.count - 1, cursor + 1)
        case .up: cursor = max(0, cursor - 3)
        case .down: cursor = min(filtered.count - 1, cursor + 3)
        case .filterNext: cursor = min(pageCount - 1, page + 1) * count
        case .filterPrevious: cursor = max(0, page - 1) * count
        case .accept: if filtered.indices.contains(cursor) { activate(filtered[cursor]) }
        default: break
        }
    }
    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Symbol(.search, size: 17)
                    TextField(m.t("Buscar por pacote ou autor", "Search packs or authors"), text: $query)
                        .textFieldStyle(.plain).focused($searching).onSubmit { searching = false }
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Symbol(.close, size: 14)
                        }
                        .buttonStyle(.plain).accessibilityLabel(m.t("Limpar busca", "Clear search"))
                    }
                }.padding(.horizontal, 13).frame(width: 302, height: 36).modifier(
                    CandyField(focused: searching))
                Spacer()
                Link("Daijishō Gallery ↗", destination: GalleryPack.source)
                    .foregroundStyle(c.dim).orbitFont(14)
            }
            if filtered.isEmpty {
                VStack(spacing: 12) {
                    Symbol(.search, size: 24)
                    Text(m.t("Nenhuma capa encontrada", "No matching covers")).orbitFont(16, .bold)
                    Button(m.t("Limpar busca", "Clear search")) { query = "" }
                }.frame(maxWidth: .infinity).frame(height: 320)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12)
                {
                    ForEach(Array(visible.enumerated()), id: \.element.id) { i, item in
                        card(item, selected: !searching && cursor % count == i)
                    }
                }.frame(height: 320, alignment: .top)
            }
            CandySeparator()
            HStack(spacing: 12) {
                Button(m.t("Voltar", "Back")) { m.galleryOpen = false }.keyboardShortcut(.cancelAction)
                if !failed.isEmpty {
                    Text(m.t("Clique para tentar novamente.", "Click to retry.")).foregroundStyle(c.dim)
                } else if visible.first?.generic == true {
                    Text(m.t("Capas genéricas", "Generic covers")).foregroundStyle(c.dim)
                }
                Spacer()
                if pageCount > 0 {
                    Icon(.back, m.t("Página anterior", "Previous page")) { move(.filterPrevious) }
                        .disabled(page == 0)
                    Text("\(page + 1) / \(pageCount)").monospacedDigit().frame(minWidth: 52)
                    Icon(.next, m.t("Próxima página", "Next page")) { move(.filterNext) }
                        .disabled(page + 1 == pageCount)
                }
            }
        }.onChange(of: query) { _, _ in cursor = 0 }
            .onChange(of: visible.map(\.id)) { _, ids in
                images = images.filter { ids.contains($0.key) }
                failed.formIntersection(ids)
            }
            .onReceive(m.galleryInput) { move($0) }
    }

    private func card(_ item: GalleryCover, selected: Bool) -> some View {
        let credit = item.credit
        return Button {
            activate(item)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack {
                    Color.black.opacity(0.24)
                    if let image = images[item.id] {
                        GeometryReader { g in
                            Image(decorative: image.thumbnail, scale: 2)
                                .resizable().scaledToFill().frame(width: g.size.width, height: g.size.height)
                        }.clipped()
                    } else if failed.contains(item.id) {
                        GlyphLabel(m.t("Tentar novamente", "Retry"), .sync)
                    } else {
                        CandySpinner()
                    }
                }.frame(height: 101)
                VStack(alignment: .leading, spacing: 2) {
                    Text(credit.pack).orbitFont(14, selected ? .bold : .regular)
                    Text(credit.byline).orbitFont(13).foregroundStyle(c.dim)
                }.lineLimit(1).padding(.horizontal, 11).frame(height: 53, alignment: .leading)
            }.frame(maxWidth: .infinity, alignment: .leading)
                .clipShape(RoundedRectangle(cornerRadius: 17, style: .circular))
                .candyCard(c)
                .overlay(
                    RoundedRectangle(cornerRadius: 17, style: .circular)
                        .strokeBorder(selected ? c.primary : .clear, lineWidth: 2.5)
                )
                .contentShape(Rectangle())
        }.buttonStyle(.plain).lift()
            .accessibilityLabel(credit.pack + ", " + credit.byline)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .candyTip(credit.pack + " · " + credit.byline)
            .task(id: retry) {
                guard images[item.id] == nil, !failed.contains(item.id) else { return }
                do {
                    let value = try await GalleryImage.load(item)
                    try Task.checkCancellation()
                    images[item.id] = value
                } catch {
                    if !Task.isCancelled { failed.insert(item.id) }
                }
            }
    }
}
