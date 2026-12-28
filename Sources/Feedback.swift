import SwiftUI

struct CandySpinner: View {
    @Environment(\.accessibilityReduceMotion) var reduce
    @State private var spin = false
    var body: some View {
        ZStack {
            Circle().fill(
                AngularGradient(
                    colors: [.white, .gray, Color(0xd7dbea), .white, .gray, Color(0xb6bac1), .white],
                    center: .center))
            Circle().fill(
                AngularGradient(
                    colors: [
                        .clear, .pink, .yellow, .green, .cyan, .clear, .clear, .purple, .yellow, .mint, .cyan,
                        .clear,
                    ], center: .center)
            ).opacity(0.48)
                .rotationEffect(.degrees(spin ? 360 : 0)).padding(2)
            Circle().strokeBorder(Color(0x292930), lineWidth: 0.8)
            Circle().strokeBorder(.white.opacity(0.75)).padding(1)
            Circle().fill(Color(0x39393e)).overlay(Circle().strokeBorder(.white.opacity(0.55), lineWidth: 1))
                .frame(width: 9, height: 9)
            Circle().fill(.black.opacity(0.7)).frame(width: 4, height: 4)
        }.frame(width: 22, height: 22).shadow(color: .black.opacity(0.45), radius: 2, y: 2)
            .onAppear {
                if !reduce {
                    withAnimation(.linear(duration: 0.6).repeatForever(autoreverses: false)) { spin = true }
                }
            }.accessibilityHidden(true)
    }
}
struct CandyNotice: View {
    let message: String
    let c: Candy
    var body: some View {
        HStack(spacing: 11) {
            Circle().fill(c.lamp).frame(width: 7, height: 7).shadow(color: c.lamp, radius: 5)
            Text(message).font(.space(14, .semibold)).lineLimit(2)
        }.padding(.horizontal, 18).frame(minHeight: 38).plate(c, radius: 19)
            .padding(6).background(c.shell, in: Capsule()).overlay(Mould(radius: 25).clipShape(Capsule()))
            .shadow(color: .black.opacity(0.38), radius: 8, y: 4).padding(.bottom, 76)
            .allowsHitTesting(false)
    }
}
struct CandyAlert: View {
    @ObservedObject var m: Model
    var body: some View {
        let c = m.palette
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Symbol("exclamationmark.triangle.fill", size: 27).foregroundStyle(Color(0xee5059))
                Text(m.error ?? "").font(.space(15, .medium)).fixedSize(horizontal: false, vertical: true)
            }
            CandySeparator()
            HStack {
                Spacer()
                Button("OK") { m.error = nil }.buttonStyle(CandyKey(main: true, padded: true)).keyboardShortcut(
                    .defaultAction)
            }
        }.padding(20).plate(c).padding(12).frame(width: 420).candyPanel(c, header: 0, radius: 24, rim: 5)
            .environment(\.candy, c)
    }
}
struct CandyKbd: View {
    let label: String
    let dark: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 5, style: .circular)
        Text(label).font(.space(12, .medium)).padding(.horizontal, 6).frame(minWidth: 22, minHeight: 22)
            .background(
                LinearGradient(
                    colors: [.white.opacity(dark ? 0.03 : 0.16), .white.opacity(dark ? 0.06 : 0.34)],
                    startPoint: .top, endPoint: .bottom)
            )
            .overlay(shape.strokeBorder(.white.opacity(dark ? 0.12 : 0.42), lineWidth: 1.5).offset(y: 0.5))
            .overlay(
                shape.strokeBorder(.black.opacity(dark ? 0.2 : 0.105), lineWidth: 3).offset(y: -0.4).mask(
                    LinearGradient(colors: [.clear, .clear, .white], startPoint: .top, endPoint: .bottom))
            )
            .clipShape(shape).overlay(shape.stroke(.black.opacity(dark ? 0.55 : 0.16), lineWidth: 0.5))
    }
}
struct CandyTab: View {
    let label: String
    var icon: String?
    let active: Bool
    let ink: Color
    let lamp: Color
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    if let icon { Symbol(icon, size: 15) }
                    Text(label.uppercased()).tracking(0.75).navigationLabel(size: 12.5, selected: active)
                }.foregroundStyle(ink.opacity(active ? 1 : 0.84))
                LED(on: active, light: lamp, width: 22)
            }.padding(.horizontal, 11).frame(height: 36).offset(y: 1)
        }.buttonStyle(Tactile()).lift().accessibilityAddTraits(active ? .isSelected : [])
    }
}
