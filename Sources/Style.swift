import SwiftUI

struct Tactile: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) var reduce
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle()).scaleEffect(configuration.isPressed && !reduce ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(reduce ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, down in if down { UISounds.play(.move) } }
    }
}
struct Hover: ViewModifier {
    @State var over = false
    func body(content: Content) -> some View {
        content.brightness(over ? 0.09 : 0).onHover { over = $0 }
    }
}
extension View {
    func lift() -> some View { modifier(Hover()) }
    func ring(_ r: CGFloat = 16) -> some View {
        overlay(RoundedRectangle(cornerRadius: r).strokeBorder(Color.white.opacity(0.11)))
    }
}
struct Action: View {
    var title: String
    var symbol: OrbitIcon
    var primary = false
    var action: () -> Void
    init(_ title: String, _ symbol: OrbitIcon, primary: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.primary = primary
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Symbol(symbol, size: title.isEmpty ? 22 : 19)
                if !title.isEmpty { Text(title).font(.space(15, primary ? .bold : .regular)) }
            }
            .padding(.horizontal, title.isEmpty ? 0 : 21).frame(minWidth: 46, minHeight: 46)
        }.buttonStyle(CandyKey(main: primary)).lift()
    }
}
struct Icon: View {
    let name: OrbitIcon
    let hint: String
    let action: () -> Void
    init(_ name: OrbitIcon, _ hint: String, _ action: @escaping () -> Void) {
        self.name = name
        self.hint = hint
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            Symbol(name, size: 21).frame(width: 38, height: 38)

        }.buttonStyle(CandyKey()).lift().candyTip(hint).accessibilityLabel(hint)
    }
}
struct Brand: View {
    @Environment(\.candy) private var c
    var body: some View {
        let mark = Image(nsImage: Art.named("OrbitLogo", "svg")).renderingMode(.template).resizable()
        // Cast the shadow from the negative space, then clip it inside the lettering.
        c.board.overlay(c.top.opacity(c.density)).saturation(1.12)
            .overlay(Color.black.opacity(c.id == "Bondi" ? 0.64 : 0.24))
            .overlay {
                Color.black.overlay {
                    mark.blur(radius: 1.45).offset(y: 1.7).blendMode(.destinationOut)
                }.compositingGroup().opacity(0.34)
            }
            .mask(mark).drawingGroup()
            .aspectRatio(483.0 / 168, contentMode: .fit).frame(height: 33)
            .accessibilityElement(children: .ignore).accessibilityLabel("Orbit")
    }
}
struct Artwork: View {
    private let image: NSImage
    init(system: SystemID, override: String?) {
        // The same path can resolve to a replacement image after a new selection.
        image = Art.read(override) ?? Art.named(system.art)
    }
    var body: some View {
        GeometryReader { g in
            Image(nsImage: image).resizable().scaledToFill()
                .frame(width: g.size.width, height: g.size.height).clipped()
        }.id(ObjectIdentifier(image)).allowsHitTesting(false)
    }
}
extension SystemID {
    var tint: Color {
        switch art {
        case "wii": return Color(0x3886ae)
        case "switch": return Color(0xd8415a)
        case "gc": return Color(0x7952cb)
        default: return Color(0x4662ab)
        }
    }
}
