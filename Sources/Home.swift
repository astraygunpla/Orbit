import SwiftUI

struct Dashboard: View {
    @Environment(\.candy) private var c
    @Environment(\.accessibilityReduceMotion) private var reduce
    @ObservedObject var m: Model
    @FocusState private var focusedPlatform: SystemID?
    var body: some View {
        if let current = m.currentPlatform { content(current) } else { NoPlatforms(m: m) }
    }
    private func content(_ current: SystemID) -> some View {
        VStack(spacing: 0) {
            Banner(m: m, s: current).padding(.horizontal, 8).padding(.top, 8)
            HStack(spacing: 0) {
                TabShortcut(m: m, input: .filterPrevious)
                ViewThatFits(in: .horizontal) {
                    platformTabs(current).fixedSize(horizontal: true, vertical: false)
                    ScrollViewReader { proxy in
                        ScrollView(.horizontal, showsIndicators: false) {
                            platformTabs(current)
                        }
                        .onChange(of: current, initial: true) { old, s in
                            withAnimation(reduce || old == s ? nil : .easeOut(duration: 0.15)) {
                                proxy.scrollTo(s)
                            }
                        }
                    }
                }
                TabShortcut(m: m, input: .filterNext)
            }.foregroundStyle(c.ink).padding(.horizontal, 18).frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 42)
        }
    }
    private func platformTabs(_ current: SystemID) -> some View {
        let systems = m.platforms
        return HStack(spacing: 0) {
            ForEach(systems) { s in
                if s != systems.first {
                    CandySeparator(vertical: true).frame(height: 19)
                        .accessibilityHidden(true)
                }
                Button {
                    if current == s { m.viewGames(s) } else { m.select(s) }
                } label: {
                    Text(m.prefs.short(s))
                        .orbitFont(19, current == s ? .bold : .regular)
                        .foregroundStyle(current == s ? c.ink : c.dim)
                        .fixedSize().padding(.horizontal, 13).frame(height: 42)
                }.buttonStyle(Tactile()).lift().id(s).candyTip(m.prefs.name(s))
                    .focused($focusedPlatform, equals: s).focusEffectDisabled()
                    .overlay(alignment: .bottom) {
                        if focusedPlatform == s {
                            LED(on: true, light: c.lamp, width: 18)
                                .padding(.bottom, 2).allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
                    .accessibilityAddTraits(current == s ? .isSelected : [])
                    .candyMenu {
                        [
                            CandyChoice(m.t("Ver jogos", "View games"), .library) {
                                m.viewGames(s)
                            },
                            CandyChoice(
                                m.t("Configurar plataforma…", "Configure platform…"),
                                .tune, divider: true
                            ) { m.setup(s) },
                            CandyChoice(m.t("Adicionar plataforma…", "Add platform…"), .add) {
                                m.newPlatform()
                            },
                        ]
                    }
            }
        }
    }
}

struct Banner: View {
    @ObservedObject var m: Model
    let s: SystemID
    var body: some View {
        let games = m.titles(s)
        GeometryReader { g in
            ZStack(alignment: .bottomLeading) {
                Artwork(system: s, override: m.prefs.wallpapers[s.id])
                LinearGradient(
                    stops: [
                        .init(color: Color(0x051932).opacity(0.63), location: 0),
                        .init(color: Color(0x06182d).opacity(0.24), location: 0.31),
                        .init(color: .clear, location: 0.65),
                    ], startPoint: .leading, endPoint: .trailing)
                LinearGradient(
                    colors: [.clear, Color(0x051123).opacity(0.78)], startPoint: .init(x: 0.5, y: 0.53),
                    endPoint: .bottom)
                VStack(alignment: .leading, spacing: 21) {
                    HStack(spacing: 8) {
                        Symbol(.gamepad, size: 21)
                        Text(m.countText(games.count)).orbitFont(17, .bold)
                    }
                    HStack(spacing: 11) {
                        if games.isEmpty && !m.hasArchive(s) {
                            Action(m.t("Adicionar pasta", "Add folder"), .folderAdd, primary: true) {
                                m.settings(.files)
                            }
                        } else {
                            Action(m.t("Ver jogos", "View games"), .library, primary: true) {
                                m.viewGames(s)
                            }
                            if games.count == 1, let first = games.first {
                                Action(m.t("Jogar", "Play"), .play) { m.start(first) }.candyTip(first.name)
                            } else if !games.isEmpty {
                                Action(m.t("Aleatório", "Random"), .shuffle) {
                                    if let game = games.randomElement() { m.start(game) }
                                }
                            }
                        }
                        Action("", .more) { m.setup(s) }.candyTip(
                            m.t("Argumentos e capa", "Arguments and cover")
                        )
                        .accessibilityLabel(m.t("Argumentos e capa", "Arguments and cover"))
                    }
                }.padding(.leading, min(45, g.size.width * 0.038)).padding(.bottom, min(36, g.size.height * 0.075))
            }.frame(width: g.size.width, height: g.size.height).foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(
                    RoundedRectangle(cornerRadius: 7).strokeBorder(.black.opacity(0.70), lineWidth: 1.5)
                        .allowsHitTesting(false)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7).inset(by: 1.5).strokeBorder(.white.opacity(0.20))
                        .allowsHitTesting(false))
        }
    }
}

struct NoPlatforms: View {
    @ObservedObject var m: Model
    var body: some View {
        VStack(spacing: 18) {
            Symbol(.platforms, size: 25).emptyIcon(m.palette)
            Text(m.t("Nenhuma plataforma ativa", "No active platforms")).orbitFont(18, .bold)
            Action(m.t("Gerenciar plataformas", "Manage platforms"), .tune, primary: true) {
                m.settings(.platforms)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
