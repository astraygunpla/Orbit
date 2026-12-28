import CoreText
import SwiftUI

// Only register the bundled font in Orbit. Its variable wght axis spans 300…700.
enum OrbitFont {
    static let mono: [CTFont?] = ["DMMono-Regular", "DMMono-Medium"].map { name in
        guard let url = Bundle.main.url(forResource: name, withExtension: "ttf"),
            let source = CGDataProvider(url: url as CFURL), let face = CGFont(source)
        else { return nil }
        return CTFontCreateWithGraphicsFont(face, 12, nil, nil)
    }
    static let base: CTFont? = {
        guard let url = Bundle.main.url(forResource: "SpaceGrotesk", withExtension: "ttf"),
            let source = CGDataProvider(url: url as CFURL), let face = CGFont(source)
        else { return nil }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return CTFontCreateWithGraphicsFont(face, 14, nil, nil)
    }()
}
extension Font {
    static func mono(_ size: CGFloat, active: Bool = false) -> Font {
        guard let face = OrbitFont.mono[active ? 1 : 0] else {
            return .system(size: size, weight: active ? .medium : .regular, design: .monospaced)
        }
        return Font(CTFontCreateCopyWithAttributes(face, size, nil, nil))
    }
    static func space(_ size: CGFloat, _ weight: Weight = .regular) -> Font {
        guard let base = OrbitFont.base else { return .system(size: size, weight: weight) }
        let axis: Int = weight == .regular ? 400 : weight == .medium ? 500 : weight == .semibold ? 600 : 700
        let desc = CTFontDescriptorCreateCopyWithVariation(
            CTFontCopyFontDescriptor(base), 0x7767_6874 as NSNumber, CGFloat(axis))
        return Font(CTFontCreateWithFontDescriptor(desc, size, nil))
    }
}
extension Text {
    // Reserve the selected width so neighboring tabs stay put when selection changes.
    func navigationLabel(size: CGFloat, selected: Bool) -> some View {
        self.font(.space(size, .bold)).fixedSize().hidden().overlay {
            self.font(.space(size, selected ? .bold : .regular)).fixedSize()
        }
    }
}
struct Symbol: View {
    let name: OrbitIcon
    let size: CGFloat
    init(_ name: OrbitIcon, size: CGFloat = 18) {
        self.name = name
        self.size = size
    }
    var body: some View {
        Image(nsImage: name.image)
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
struct GlyphLabel: View {
    let text: String
    let icon: OrbitIcon
    let size: CGFloat
    init(_ text: String, _ icon: OrbitIcon, size: CGFloat = 17) {
        self.text = text
        self.icon = icon
        self.size = size
    }
    var body: some View {
        HStack(spacing: 6) {
            Symbol(icon, size: size)
            Text(text)
        }
    }
}
struct TabShortcut: View {
    @ObservedObject var m: Model
    let input: Input
    var body: some View {
        Button {
            m.handle(input)
        } label: {
            Text(m.navigation.button(input)).font(.mono(11, active: true))
                .padding(.horizontal, 3).frame(minWidth: 22, minHeight: 16)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(lineWidth: 1.3).opacity(0.74))
                .frame(minWidth: 28, minHeight: 28)
        }.buttonStyle(Tactile()).lift().accessibilityLabel(m.inputTitle(input))
            .candyTip(m.inputTitle(input))
    }
}
