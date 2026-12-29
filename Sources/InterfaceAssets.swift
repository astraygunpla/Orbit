import SwiftUI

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
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let binding = m.tabShortcut(input)
        Button {
            m.handle(input)
        } label: {
            Group {
                if m.usesPadTabShortcuts {
                    Text(binding).orbitFont(12)
                        .padding(.horizontal, 3).frame(minWidth: 22, minHeight: 16)
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(lineWidth: 1.3).opacity(0.74))
                } else {
                    CandyKbd(label: binding, dark: scheme == .dark)
                }
            }.fixedSize().frame(minWidth: 28, minHeight: 28)
        }.buttonStyle(Tactile()).lift().accessibilityLabel(m.inputTitle(input))
            .accessibilityValue(binding)
            .candyTip(m.inputTitle(input) + "  " + binding)
    }
}
