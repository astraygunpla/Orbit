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
extension View {
    func emptyIcon(_ c: Candy) -> some View {
        let shape = RoundedRectangle(cornerRadius: 13)
        return foregroundStyle(c.dim).frame(width: 48, height: 48)
            .background(.black.opacity(c.dark ? 0.3 : 0.05), in: shape)
            .overlay(
                shape.stroke(.black.opacity(c.dark ? 0.5 : 0.12), lineWidth: 3)
                    .blur(radius: 2).offset(y: 1).clipShape(shape)
            )
            .background(shape.stroke(.white.opacity(0.13)).offset(y: 1))
    }
}

struct CandyNotice: View {
    @ObservedObject var m: Model
    let message: String
    let c: Candy
    var body: some View {
        HStack(spacing: 12) {
            Text(message).font(.space(14, .medium)).lineLimit(2)
            if m.undoArchive != nil {
                Button(m.t("Desfazer", "Undo")) { m.undoArchiveChange() }
                    .buttonStyle(CandyKey(compact: true, padded: true))
                    .candyTip(m.t("Desfazer  ⌘Z", "Undo  ⌘Z"))
            }
            Button {
                m.notice = nil
            } label: {
                Symbol("xmark", size: 16).frame(width: 28, height: 28)
            }.buttonStyle(Tactile()).accessibilityLabel(m.t("Fechar", "Close")).candyTip(m.t("Fechar", "Close"))
        }.foregroundStyle(c.ink).padding(.leading, 20).padding(.trailing, 10).frame(minHeight: 46)
            .background(c.plate.opacity(0.9), in: Capsule())
            .background(.regularMaterial, in: Capsule())
            .overlay(Mould(c: c, wall: 10).clipShape(Capsule()))
            .shadow(color: c.shell.opacity(0.38), radius: 7, y: 4).padding(.bottom, m.dashboard ? 138 : 88)
            .onChange(of: message, initial: true) { _, value in
                AccessibilityNotification.Announcement(value).post()
            }
    }
}
struct CandyAlert: View {
    @ObservedObject var m: Model
    var body: some View {
        let c = m.palette
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Symbol("exclamationmark.triangle.fill", size: 27).foregroundStyle(c.danger)
                Text(m.error ?? "").font(.space(15, .medium)).fixedSize(horizontal: false, vertical: true)
            }
            CandySeparator()
            HStack {
                Spacer()
                Button(m.t("Fechar", "Close")) { m.error = nil }.buttonStyle(CandyKey(main: true, padded: true))
                    .keyboardShortcut(
                        .defaultAction)
            }
        }.padding(20).plate(c).padding(c.dialogWall).frame(width: 420).candyPanel(c, header: 0, rim: 5)
            .environment(\.candy, c)
    }
}
struct CandyKbd: View {
    let label: String
    let dark: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 5, style: .circular)
        Text(label).font(.mono(12, active: true)).padding(.horizontal, 6).frame(minWidth: 22, minHeight: 22)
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
                    Text(label.uppercased()).tracking(0.75).font(.mono(12.5, active: active)).fixedSize()
                }.foregroundStyle(ink.opacity(active ? 1 : 0.94))
                LED(on: active, light: lamp, width: 22)
            }.padding(.horizontal, 11).frame(height: 36).offset(y: 1)
        }.buttonStyle(Tactile()).lift().accessibilityLabel(label).accessibilityAddTraits(active ? .isSelected : [])
    }
}
