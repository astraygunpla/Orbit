import SwiftUI

@MainActor
final class ScrollLink: NSObject, ObservableObject {
    #if PREVIEW
        static weak var sample: ScrollLink?
    #endif
    weak var scroll: NSScrollView?
    @Published var metrics = FaderMetrics()
    private var queued = false
    func connect(_ view: NSScrollView) {
        if scroll !== view {
            NotificationCenter.default.removeObserver(self)
            scroll = view
            view.contentView.postsBoundsChangedNotifications = true
            view.contentView.postsFrameChangedNotifications = true
            view.documentView?.postsFrameChangedNotifications = true
            for (name, v) in [
                (NSView.boundsDidChangeNotification, view.contentView),
                (NSView.frameDidChangeNotification, view.contentView),
                (NSView.frameDidChangeNotification, view.documentView),
            ] {
                if let v {
                    NotificationCenter.default.addObserver(
                        self, selector: #selector(refresh), name: name, object: v)
                }
            }
        }
        refresh()
    }
    @objc func refresh() {
        guard !queued else { return }
        queued = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.queued = false
            guard let scroll = self.scroll, let doc = scroll.documentView else { return }
            let rect = scroll.documentVisibleRect
            let value = FaderMetrics(
                extent: doc.bounds.height, page: scroll.contentView.bounds.height,
                offset: doc.isFlipped ? rect.minY : doc.bounds.maxY - rect.maxY)
            #if PREVIEW
                if value.visible && scroll.window?.isVisible == true { Self.sample = self }
            #endif
            if value != self.metrics { self.metrics = value }
        }
    }
    func move(_ value: CGFloat) {
        guard let scroll, let doc = scroll.documentView else { return }
        let y = max(0, min(metrics.maximum, value))
        let clip = scroll.contentView
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: doc.isFlipped ? y : metrics.maximum - y))
        scroll.reflectScrolledClipView(clip)
        refresh()
    }
}
private struct ScrollProbe: NSViewRepresentable {
    let link: ScrollLink
    final class Marker: NSView {
        weak var link: ScrollLink?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            bind()
        }
        override func layout() {
            super.layout()
            bind()
        }
        func bind() {
            guard let link, window != nil else { return }
            if let scroll = enclosingScrollView { link.connect(scroll) }
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
    func makeNSView(context: Context) -> Marker {
        let view = Marker()
        view.link = link
        return view
    }
    func updateNSView(_ v: Marker, context: Context) {
        v.link = link
        v.bind()
    }
}
private struct FaderTouch: NSViewRepresentable {
    let link: ScrollLink
    @Binding var held: Bool
    final class Hit: NSView {
        override var isFlipped: Bool { true }
        var link: ScrollLink!
        var pressed: ((Bool) -> Void)?
        var drag: (CGFloat, CGFloat)?
        override func resetCursorRects() {
            super.resetCursorRects()
            addCursorRect(
                NSRect(x: 0, y: link.metrics.position, width: bounds.width, height: link.metrics.length),
                cursor: .openHand)
        }
        override func mouseDown(with e: NSEvent) {
            let y = convert(e.locationInWindow, from: nil).y
            let m = link.metrics
            if y < m.position || y > m.position + m.length {
                link.move(m.offset + (y < m.position ? -m.page : m.page))
                return
            }
            drag = (y, m.offset)
            pressed?(true)
            NSCursor.closedHand.push()
        }
        override func mouseDragged(with e: NSEvent) {
            if let (y, start) = drag {
                link.move(link.metrics.target(start, convert(e.locationInWindow, from: nil).y - y))
            }
        }
        override func mouseUp(with e: NSEvent) { releaseGrip() }
        override func viewWillMove(toWindow next: NSWindow?) {
            if next == nil { releaseGrip() }
            super.viewWillMove(toWindow: next)
        }
        func releaseGrip() {
            if drag != nil {
                drag = nil
                NSCursor.pop()
                pressed?(false)
            }
        }
        override func scrollWheel(with e: NSEvent) { link.scroll?.scrollWheel(with: e) }
    }
    func makeNSView(context: Context) -> Hit {
        let v = Hit()
        v.link = link
        return v
    }
    func updateNSView(_ v: Hit, context: Context) {
        v.pressed = { held = $0 }
        v.window?.invalidateCursorRects(for: v)
    }
}
struct Fader: View {
    @ObservedObject var link: ScrollLink
    @Environment(\.candy) var c
    @State private var held = false
    @State private var hover = false
    var body: some View {
        let m = link.metrics
        let keyDark = c.keyInk == .white
        let cap = RoundedRectangle(cornerRadius: 4, style: .circular)
        ZStack(alignment: .top) {
            Capsule().fill(c.dark ? Color(0x040405).opacity(0.5) : Color(0x14141e).opacity(0.17))
                .overlay(
                    Capsule().stroke(.black.opacity(c.dark ? 0.5 : 0.22), lineWidth: 1.5).blur(radius: 1).offset(
                        y: 1
                    ).clipShape(Capsule())
                )
                .background(Capsule().fill(.white.opacity(c.dark ? 0.07 : 0.85)).offset(y: 1)).frame(width: 4)
            cap.fill(LinearGradient(colors: [c.keyA, c.keyB], startPoint: .leading, endPoint: .trailing))
                .overlay(
                    cap.strokeBorder(.white.opacity(keyDark ? 0.18 : 1)).mask(
                        LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .bottom))
                )
                .overlay {
                    Canvas { ctx, size in
                        for y in stride(from: 0, through: 20, by: 4) {
                            ctx.fill(
                                Path(CGRect(x: 0, y: y, width: 8, height: 1)),
                                with: .color(.black.opacity(keyDark ? 0.7 : 0.24)))
                            ctx.fill(
                                Path(CGRect(x: 0, y: y + 1, width: 8, height: 1)),
                                with: .color(.white.opacity(keyDark ? 0.2 : 1)))
                        }
                        ctx.fill(
                            Path(CGRect(x: 0, y: 10.25, width: 8, height: 1.5)),
                            with: .color(keyDark ? .white : Color(0x35353a)))
                    }.frame(width: 8, height: 22)
                }.frame(width: 12, height: m.length)
                .overlay(cap.inset(by: -0.5).stroke(.black.opacity(keyDark ? 0.62 : 0.2), lineWidth: 1))
                .brightness(held || hover ? 0.035 : 0)
                .shadow(color: .black.opacity(keyDark ? 0.6 : 0.2), radius: held ? 1 : 2, y: held ? 1 : 3)
                .offset(y: m.position)
            FaderTouch(link: link, held: $held)
        }.frame(width: 18, height: m.track).onHover { hover = $0 }.accessibilityHidden(true)
    }
}

struct CandyScroll<Content: View>: View {
    @StateObject private var link = ScrollLink()
    @ViewBuilder let content: () -> Content
    var body: some View {
        let m = link.metrics
        ScrollView(.vertical, showsIndicators: false) {
            content().frame(maxWidth: .infinity, alignment: .topLeading)
                .background(ScrollProbe(link: link))
        }.scrollIndicators(.hidden).mask {
            VStack(spacing: 0) {
                let top = m.visible ? min(12, max(0, m.offset)) : 0
                let bottom = m.visible ? min(12, max(0, m.maximum - m.offset)) : 0
                LinearGradient(colors: [.clear, .white], startPoint: .top, endPoint: .bottom).frame(height: top)
                Color.white
                LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .bottom).frame(height: bottom)
            }
        }.padding(.trailing, m.visible ? 27 : 0)
            .overlay(alignment: .trailing) { if m.visible { Fader(link: link).padding(.trailing, 2) } }
    }
}
