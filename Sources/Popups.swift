import SwiftUI

struct CandyChoice {
    let title: String
    let symbol: OrbitIcon?
    static let labelSize: CGFloat = 14
    var labelFace: OrbitFont { checked ? .bold : .regular }
    let checked: Bool
    let destructive: Bool
    let divider: Bool
    let action: () -> Void
    init(
        _ title: String, _ symbol: OrbitIcon? = nil, checked: Bool = false,
        divider: Bool = false, destructive: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.symbol = symbol
        self.checked = checked
        self.divider = divider
        self.destructive = destructive
        self.action = action
    }
}

private struct CandyMenu: View {
    @ObservedObject var popup: CandyPopup
    let items: [CandyChoice]
    let c: Candy
    let width: CGFloat
    var height: CGFloat { CGFloat(items.count * 33 + items.filter { $0.divider }.count * 8 + 26) }
    var body: some View {
        ScrollViewReader { proxy in
            CandyScroll {
                VStack(spacing: 1) {
                    ForEach(items.indices, id: \.self) { i in
                        let choice = items[i]
                        let highlighted = popup.focus == i
                        Button {
                            popup.pick(i)
                        } label: {
                            HStack(spacing: 9) {
                                if let icon = choice.symbol {
                                    Symbol(icon, size: 16).foregroundStyle(
                                        choice.destructive ? c.dangerText : c.dim)
                                }
                                Text(choice.title).orbitFont(CandyChoice.labelSize, choice.labelFace)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }.foregroundStyle(choice.destructive ? c.dangerText : c.ink).padding(
                                .horizontal, 13
                            ).frame(height: 32)
                                .background(highlighted ? c.sheet : Color.clear)
                                .background {
                                    if choice.checked {
                                        LinearGradient(
                                            colors: [c.lamp.opacity(0.16), .clear], startPoint: .leading,
                                            endPoint: .trailing)
                                    }
                                }
                                .overlay(alignment: .leading) {
                                    if choice.checked {
                                        Capsule().fill(c.lamp).frame(width: 3, height: 14).shadow(
                                            color: c.lamp, radius: 4
                                        ).padding(.leading, 4)
                                    }
                                }.clipShape(RoundedRectangle(cornerRadius: 9)).contentShape(Rectangle())
                        }.buttonStyle(.plain).id(i).accessibilityAddTraits(choice.checked ? .isSelected : [])
                            .onContinuousHover { phase in
                                if case .active = phase { popup.pointerEntered(i) }
                            }
                        if choice.divider { CandySeparator().padding(.vertical, 2.5) }
                    }
                }
            }.onChange(of: popup.focus, initial: true) { _, idx in if idx >= 0 { proxy.scrollTo(idx) } }
        }.padding(5).plate(c)
            .padding(7).padding(.bottom, 1.4).frame(width: width, height: min(316, height))
            .background(c.shell.opacity(0.62), in: RoundedRectangle(cornerRadius: 16))
            .background {
                if c.highContrast {
                    RoundedRectangle(cornerRadius: 16).fill(c.plate)
                } else {
                    RoundedRectangle(cornerRadius: 16).fill(.regularMaterial)
                }
            }
            .overlay(Mould(c: c, wall: 7))
            .foregroundStyle(c.ink).environment(\.candy, c)
    }
}

// Transient panels leave the launcher or the settings window in charge of keyboard focus.
@MainActor final class CandyPopup: NSObject, ObservableObject {
    static let shared = CandyPopup()
    @Published var focus = -1
    private(set) var panel: NSPanel?
    private var choices: [CandyChoice] = []
    private var pointer = NSPoint.zero
    func pointerEntered(_ i: Int) {
        let location = NSEvent.mouseLocation
        guard pointer != location else { return }
        pointer = location
        if focus != i { focus = i }
    }
    private var owner: UUID?
    private var closed: (() -> Void)?
    var showingMenu: Bool { !choices.isEmpty }
    func close(_ token: UUID? = nil) {
        guard let p = panel, token == nil || owner == token else { return }
        p.parent?.removeChildWindow(p)
        p.orderOut(nil)
        p.contentView = nil
        panel = nil
        owner = nil
        choices = []
        let done = closed
        closed = nil
        done?()
    }
    func pick(_ i: Int) {
        guard choices.indices.contains(i) else { return }
        UISounds.play(.confirm)
        let item = choices[i]
        close()
        item.action()
    }
    func navigate(_ key: Input) {
        guard showingMenu else { return }
        pointer = NSEvent.mouseLocation
        switch key {
        case .back, .gameMenu, .filterNext, .filterPrevious: close()
        case .accept: if focus >= 0 { pick(focus) }
        case .up: focus = focus < 0 ? choices.count - 1 : (focus + choices.count - 1) % choices.count
        case .down: focus = (focus + 1) % choices.count
        default: break
        }
    }
    func intercept(_ event: NSEvent) -> Bool {
        guard let panel else { return false }
        if event.type == .keyDown && showingMenu {
            if event.modifierFlags.contains(.command) {
                close()
                return false
            }
            UISounds.play(event.keyCode == 53 ? .back : .move)
            switch event.keyCode {
            case 53, 48: close()
            case 36, 76, 49: navigate(.accept)
            case 115: focus = 0  // Home
            case 119: focus = choices.count - 1  // End
            case 125: navigate(.down)
            case 126: navigate(.up)
            default:
                if let str = event.charactersIgnoringModifiers?.lowercased(), !str.isEmpty,
                    let i = choices.indices.first(where: { choices[$0].title.lowercased().hasPrefix(str) })
                {
                    focus = i
                }
            }
            return true
        }
        if event.window !== panel {
            let consume = showingMenu && event.type == .leftMouseDown
            close()
            return consume
        }
        return false
    }
    func show(
        _ items: [CandyChoice], _ c: Candy, from rect: NSRect, in window: NSWindow, overCard: Bool = false,
        done: (() -> Void)? = nil
    ) {
        guard !items.isEmpty else { return }
        close()
        pointer = NSEvent.mouseLocation
        choices = items
        focus = overCard ? 0 : items.firstIndex(where: { $0.checked }) ?? -1
        closed = done
        let longest =
            items.map { item in
                let text = (item.title as NSString).size(withAttributes: [
                    .font: item.labelFace.native(CandyChoice.labelSize),
                    .tracking: OrbitFont.tracking(CandyChoice.labelSize),
                ])
                return ceil(text.width) + (item.symbol == nil ? 72 : 105)
            }.max() ?? 0
        let w = min(420, max(144, overCard ? 0 : rect.width + 14, longest))
        let menu = CandyMenu(popup: self, items: items, c: c, width: w)
        present(
            menu, size: NSSize(width: w, height: min(316, menu.height)), from: rect, in: window, tip: false,
            overCard: overCard)
    }
    func tip(_ title: String, _ c: Candy, _ token: UUID) {
        guard let window = NSApp.keyWindow, !showingMenu, NSApp.isActive else { return }
        close()
        owner = token
        let point = NSEvent.mouseLocation
        let text = Text(title.uppercased()).orbitFont(12).foregroundStyle(.white)
            .lineLimit(1).truncationMode(.middle).padding(.horizontal, 9).padding(.vertical, 5)
            .background(
                LinearGradient(
                    colors: [.white.opacity(0.2), .clear, .black.opacity(0.25)], startPoint: .top,
                    endPoint: .bottom)
            )
            .background(.black.opacity(0.52)).background(c.shell)
            .overlay(RoundedRectangle(cornerRadius: 2).strokeBorder(.white.opacity(0.19))).clipShape(
                RoundedRectangle(cornerRadius: 2))
        let size = NSHostingView(rootView: text).fittingSize
        present(
            text, size: NSSize(width: min(440, size.width), height: size.height),
            from: NSRect(x: point.x + 10, y: point.y - 14, width: 0, height: 14), in: window, tip: true)
    }
    private func present<V: View>(
        _ root: V, size: NSSize, from rect: NSRect, in window: NSWindow, tip: Bool, overCard: Bool = false
    ) {
        let screen = window.screen?.visibleFrame ?? window.frame
        let origin =
            !tip && rect.width > 0 && rect.midX > window.frame.midX
            ? rect.maxX - size.width : rect.minX - (tip ? 0 : 7)
        let x = min(screen.maxX - size.width - 6, max(screen.minX + 6, origin))
        let y = rect.minY - 6 - size.height
        var frame = NSRect(
            origin: NSPoint(x: x, y: y < screen.minY ? min(screen.maxY - size.height, rect.maxY + 6) : y),
            size: size)
        if overCard {
            let bounds = screen.intersection(window.frame).insetBy(dx: 6, dy: 6)
            frame.origin.x = max(bounds.minX, min(bounds.maxX - size.width, rect.midX - size.width / 2))
            frame.origin.y = max(bounds.minY, min(bounds.maxY - size.height, rect.midY - size.height / 2))
        }
        let p = NSPanel(
            contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isFloatingPanel = true
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = tip
        p.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: root)
        host.sizingOptions = []
        p.contentView = host
        panel = p
        window.addChildWindow(p, ordered: .above)
        p.orderFront(nil)
    }
}

private struct PopupAnchor: NSViewRepresentable {
    let view: Anchor
    var context: (() -> [CandyChoice])?
    var card: GameMenuTarget?
    @Environment(\.candy) var c
    final class Anchor: NSView {
        var trigger: ((NSWindow, NSRect) -> Void)?
        override func hitTest(_ p: NSPoint) -> NSView? {
            guard trigger != nil, let e = NSApp.currentEvent,
                e.type == .rightMouseDown || (e.type == .leftMouseDown && e.modifierFlags.contains(.control))
            else { return nil }
            return super.hitTest(p)
        }
        override func mouseDown(with event: NSEvent) { rightMouseDown(with: event) }
        override func rightMouseDown(with event: NSEvent) {
            if let window {
                trigger?(
                    window, NSRect(origin: window.convertPoint(toScreen: event.locationInWindow), size: .zero))
            }
        }
    }
    func makeNSView(context: Context) -> Anchor { view }
    func updateNSView(_ v: Anchor, context: Context) {
        if let card {
            v.trigger = { _, _ in card.m.requestGameMenu(card.game) }
        } else if let options = self.context {
            v.trigger = { [c] window, rect in CandyPopup.shared.show(options(), c, from: rect, in: window) }
        }
    }
}
struct GameMenuTarget {
    let m: Model
    let game: Game
}
struct CandySelect: View {
    @State private var open = false
    @Environment(\.candy) private var c
    @State private var anchor = PopupAnchor.Anchor()
    let title: String
    let items: () -> [CandyChoice]
    init(_ title: String, items: @escaping () -> [CandyChoice]) {
        self.title = title
        self.items = items
    }
    var body: some View {
        Button {
            guard let window = anchor.window else { return }
            let rect = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))
            open = true
            CandyPopup.shared.show(items(), c, from: rect, in: window) { open = false }
        } label: {
            HStack(spacing: 10) {
                Text(title).orbitFont(13, open ? .bold : .regular).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
                Symbol(.down, size: 12).rotationEffect(.degrees(open ? 180 : 0))
            }.padding(.horizontal, 13).frame(height: 36)
        }.background(PopupAnchor(view: anchor)).buttonStyle(CandyKey()).lift()
            .accessibilityValue(title)
    }
}
private struct ContextLocator: ViewModifier {
    @State private var anchor = PopupAnchor.Anchor()
    let card: GameMenuTarget?
    let items: () -> [CandyChoice]
    @Environment(\.candy) private var c
    func body(content: Content) -> some View {
        let requested = card.map { $0.m.menuTarget == $0.game.id } ?? false
        content.overlay(PopupAnchor(view: anchor, context: items, card: card))
            .task(id: requested) {
                guard requested, let card else { return }
                // The grid can materialize a lazy cell after the scroll request.
                await Task.yield()
                for _ in 0..<30 where anchor.window == nil || anchor.bounds.isEmpty {
                    guard !Task.isCancelled, card.m.menuTarget == card.game.id else { return }
                    try? await Task.sleep(for: .milliseconds(16))
                }
                guard !Task.isCancelled, card.m.menuTarget == card.game.id else { return }
                guard let window = anchor.window, !anchor.bounds.isEmpty else {
                    card.m.menuTarget = nil
                    return
                }
                anchor.scrollToVisible(anchor.bounds)
                window.contentView?.layoutSubtreeIfNeeded()
                let bounds = anchor.convert(anchor.bounds, to: nil)
                let rect = window.convertToScreen(bounds)
                card.m.menuTarget = nil
                CandyPopup.shared.show(items(), c, from: rect, in: window, overCard: true)
            }
            .accessibilityActions {
                ForEach(items().indices, id: \.self) { i in Button(items()[i].title, action: items()[i].action)
                }
            }
    }
}
private struct TapeHint: ViewModifier {
    @Environment(\.candy) var c
    @State private var token = UUID()
    @State private var over = false
    let title: String
    func body(content: Content) -> some View {
        content.onHover { over = $0 }.task(id: over) {
            if over {
                try? await Task.sleep(for: .milliseconds(630))
                if !Task.isCancelled { CandyPopup.shared.tip(title, c, token) }
            } else {
                CandyPopup.shared.close(token)
            }
        }.onDisappear { CandyPopup.shared.close(token) }.accessibilityHint(title)
    }
}
extension View {
    func candyMenu(card: GameMenuTarget? = nil, _ items: @escaping () -> [CandyChoice]) -> some View {
        modifier(ContextLocator(card: card, items: items))
    }
    func candyTip(_ title: String) -> some View { modifier(TapeHint(title: title)) }
}
