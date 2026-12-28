import SwiftUI

private struct PaletteKey: EnvironmentKey { static let defaultValue = Candy.themes[0] }
extension EnvironmentValues {
    var candy: Candy {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

struct CandyDesk: View {
    let c: Candy
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(c.desk))
            for end in [false, true] {
                let r = min(size.width * 0.5, end ? 380 : 490)
                var dots = Path()
                for i in 0...Int(r / 4) {
                    for j in 0...Int(r / 4) {
                        let x = CGFloat(i * 4 + (j % 2) * 2)
                        let y = CGFloat(j * 4)
                        let w = min(2.85, (1 - hypot(x, y) / r) * 4)
                        guard w > 0.18 else { break }
                        let p = CGPoint(x: end ? size.width - x : x, y: end ? y : size.height - y)
                        dots.addEllipse(in: CGRect(x: p.x - w / 2, y: p.y - w / 2, width: w, height: w))
                    }
                }
                ctx.fill(dots, with: .color((end ? c.shell : c.primary).opacity(0.85)))
            }
            for i in stride(from: 8, through: Int(size.width), by: 64) {
                for j in stride(from: 8, through: Int(size.height), by: 64) {
                    var cross = Path()
                    cross.move(to: CGPoint(x: i - 9, y: j))
                    cross.addLine(to: CGPoint(x: i + 9, y: j))
                    cross.move(to: CGPoint(x: i, y: j - 9))
                    cross.addLine(to: CGPoint(x: i, y: j + 9))
                    ctx.stroke(cross, with: .color(.white.opacity(0.09)), lineWidth: 4)
                }
            }
        }.allowsHitTesting(false)
    }
}

struct CandyCase: View {
    let c: Candy
    let header: CGFloat
    @Environment(\.accessibilityReduceTransparency) var opaque
    var body: some View {
        ZStack {
            c.board.opacity(opaque ? 1 : 0.95)
            Canvas { ctx, size in
                for x in stride(from: 0, through: Int(size.width), by: 320) {
                    for y in stride(from: -48, through: Int(size.height), by: 240) {
                        var cc = ctx
                        cc.translateBy(x: CGFloat(x), y: CGFloat(y))
                        let sections = [
                            CGRect(x: 0, y: 0, width: 112, height: 78),
                            CGRect(x: 204, y: 78, width: 116, height: 92),
                            CGRect(x: 0, y: 170, width: 150, height: 70),
                            CGRect(x: 112, y: 0, width: 92, height: 78),
                            CGRect(x: 150, y: 170, width: 54, height: 70),
                        ]
                        for (n, rect) in sections.enumerated() {
                            let part = Path(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: 6)
                            cc.fill(part, with: .color(n < 3 ? .white.opacity(0.065) : .black.opacity(0.10)))
                            cc.stroke(part, with: .color(.white.opacity(0.17)), lineWidth: 0.8)
                            let socket = CGRect(x: rect.minX + 8, y: rect.minY + 9, width: 5, height: 5)
                            cc.fill(Path(ellipseIn: socket), with: .color(.black.opacity(0.2)))
                            cc.stroke(Path(ellipseIn: socket), with: .color(.white.opacity(0.15)), lineWidth: 0.7)
                        }
                        for i in 0..<12 {
                            let pin = CGRect(x: 124 + i * 6, y: 14, width: 2, height: 46)
                            cc.fill(Path(roundedRect: pin, cornerRadius: 1), with: .color(.white.opacity(0.11)))
                        }
                        for r in [3, 9, 19, 22] {
                            let d = CGFloat(r)
                            cc.stroke(
                                Path(ellipseIn: CGRect(x: 49 - d, y: 122 - d, width: 2 * d, height: 2 * d)),
                                with: .color(.white.opacity(0.17)), lineWidth: 1)
                        }
                        for i in 0..<10 {
                            var trace = Path()
                            trace.move(to: CGPoint(x: 116 + i * 6, y: 80))
                            trace.addLine(to: CGPoint(x: 116 + i * 6, y: 92))
                            trace.addLine(to: CGPoint(x: 148 + i * 6, y: 124))
                            trace.addLine(to: CGPoint(x: 148 + i * 6, y: 161))
                            cc.stroke(trace, with: .color(.white.opacity(0.09)), lineWidth: 1.5)
                        }
                    }
                }
            }.blur(radius: 0.4).opacity(opaque ? 0 : 0.88)
            VStack(spacing: 0) {
                c.top.opacity(c.density).frame(height: header)
                c.bay.opacity(c.opacity)
            }
            LinearGradient(
                colors: [.white.opacity(0.085), .clear, .black.opacity(0.07)], startPoint: .topLeading,
                endPoint: .bottomTrailing)
        }.allowsHitTesting(false)
    }
}

struct Mould: View {
    let radius: CGFloat
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        ZStack {
            shape.strokeBorder(.black.opacity(0.5), lineWidth: 1)
            shape.inset(by: 1).strokeBorder(.white.opacity(0.20), lineWidth: 1.5)
            shape.inset(by: 3).strokeBorder(.white.opacity(0.30), lineWidth: 6).blur(radius: 4)
            shape.inset(by: 5).strokeBorder(
                LinearGradient(
                    colors: [
                        .white.opacity(0.66), .white.opacity(0.12), .white.opacity(0.32), .white.opacity(0.08),
                        .white.opacity(0.40),
                    ], startPoint: .top, endPoint: .bottom), lineWidth: 4
            ).blur(radius: 3)
            Canvas { ctx, size in
                for right in [true, false] {
                    for bottom in [true, false] {
                        var corner = ctx
                        corner.translateBy(x: right ? size.width : 0, y: bottom ? size.height : 0)
                        corner.scaleBy(x: right ? -1 : 1, y: bottom ? -1 : 1)
                        let k = radius * 0.55
                        corner.stroke(
                            Path(ellipseIn: CGRect(x: k - 4.8, y: k - 4.8, width: 9.6, height: 9.6)),
                            with: .color(.white.opacity(0.36)), lineWidth: 3)
                        corner.fill(
                            Path(ellipseIn: CGRect(x: k - 3.3, y: k - 3.3, width: 6.6, height: 6.6)),
                            with: .color(.black.opacity(0.24)))
                        for val in [radius + 8, radius + 21] {
                            corner.fill(
                                Path(CGRect(x: val, y: 0, width: 3, height: 12)),
                                with: .color(.white.opacity(0.32)))
                            corner.fill(
                                Path(CGRect(x: 0, y: val, width: 12, height: 3)),
                                with: .color(.white.opacity(0.32)))
                        }
                    }
                }
            }
        }.clipShape(shape).allowsHitTesting(false)
    }
}
extension View {
    // The outer rim and the glass have concentric corners. Clip the complete stack
    // before the window server derives its shadow from the alpha channel.
    func candyPanel(_ c: Candy, header: CGFloat, radius: CGFloat = 29, rim: CGFloat = 6) -> some View {
        let inner = RoundedRectangle(cornerRadius: radius, style: .circular)
        let outer = RoundedRectangle(cornerRadius: radius + rim, style: .circular)
        return background(CandyCase(c: c, header: header)).clipShape(inner)
            .overlay(Mould(radius: radius)).padding(rim)
            .background(c.desk).compositingGroup().clipShape(outer)
    }
    func candyCase(_ c: Candy, header: CGFloat, radius: CGFloat = 34) -> some View {
        background(CandyCase(c: c, header: header)).clipShape(
            RoundedRectangle(cornerRadius: radius, style: .circular)
        )
        .overlay(Mould(radius: radius))
        .background(
            RoundedRectangle(cornerRadius: radius, style: .circular).fill(.black.opacity(0.52)).blur(radius: 9)
                .offset(y: 5))
    }
    func plate(_ c: Candy, radius: CGFloat = 16) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        return background {
            shape.fill(c.plate)
            shape.fill(
                LinearGradient(
                    colors: [.black.opacity(c.dark ? 0.13 : 0.02), .clear, .white.opacity(c.dark ? 0.038 : 0.14)],
                    startPoint: .top, endPoint: .bottom))
            shape.fill(EllipticalGradient(colors: [.white.opacity(0.055), .clear], center: .topLeading))
        }.clipShape(shape)
            .overlay(shape.inset(by: 1).strokeBorder(.white.opacity(0.13)))
            .overlay(shape.strokeBorder(.black.opacity(0.85)))
            .background(shape.stroke(.white.opacity(0.27)).blur(radius: 0.6).offset(y: 0.8))
            .foregroundStyle(c.ink).environment(\.colorScheme, c.dark ? .dark : .light)
    }
}

struct CandyKey: ButtonStyle {
    @Environment(\.candy) private var c
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.isEnabled) private var enabled
    var main = false
    var compact = false
    var padded = false
    var latched = false
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed || latched
        let shape = RoundedRectangle(cornerRadius: compact ? 8 : 11, style: .circular)
        let ink = main ? c.primaryInk : c.keyInk
        let fill = main ? c.primary : c.key
        let darkKey = ink == Color.white
        let upper = main ? c.primary : c.keyA
        let lower = main ? c.primary : c.keyB
        let seam = Color.black.opacity(main || darkKey ? 0.62 : 0.2)
        let drop: Double = main || darkKey ? 0.60 : 0.20
        let highlight = Color.white.opacity(main || darkKey ? 0.18 : 0.75)
        let low = Color.black.opacity(main || darkKey ? 0.45 : 0.12)
        // Candyglass key lighting stays on the cap, independent of the text and SVG.
        return configuration.label
            .font(.space(13, enabled && (main || latched) ? .semibold : .regular))
            .padding(.horizontal, padded ? 13 : 0).frame(minHeight: padded ? 32 : 0)
            .foregroundStyle(main ? ink : (darkKey ? Color(0xe4e4e1) : Color(0x2b2b2f)))
            .background {
                ZStack {
                    if !pressed {
                        shape.inset(by: 1).fill(fill).shadow(color: .black.opacity(drop), radius: 3, y: 4)
                    }
                    shape.fill(
                        EllipticalGradient(
                            colors: [upper, lower], center: .top, startRadiusFraction: 0, endRadiusFraction: 1.3))
                    if main {
                        shape.fill(
                            EllipticalGradient(
                                colors: [.white.opacity(0.14), .clear], center: .top, startRadiusFraction: 0,
                                endRadiusFraction: 1.3))
                    }
                    if pressed {
                        shape.stroke(.black.opacity(0.28), lineWidth: 3).blur(radius: 1.5).offset(y: 2).clipShape(
                            shape)
                        shape.strokeBorder(highlight, lineWidth: 1)
                    } else {
                        shape.stroke(highlight, lineWidth: 3.6).offset(y: 1.2).blur(radius: 2.6).mask(
                            LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: .bottom)
                        ).clipShape(shape)
                        shape.stroke(low, lineWidth: 3.5).offset(y: -1.3).blur(radius: 2.7).mask(
                            LinearGradient(colors: [.clear, .white], startPoint: .top, endPoint: .bottom)
                        ).clipShape(shape)
                    }
                    shape.inset(by: -0.5).strokeBorder(seam, lineWidth: 1)
                }.allowsHitTesting(false)
            }
            .contentShape(shape)
            .offset(y: pressed && !reduce ? 1 : 0)
            .opacity(enabled ? 1 : 0.48)
            .animation(reduce ? nil : .easeOut(duration: 0.08), value: pressed)
            .onChange(of: configuration.isPressed) { _, down in if down { UISounds.play(.confirm) } }
    }
}

struct LED: View {
    let on: Bool
    var light = Color.white
    var width: CGFloat = 22
    var body: some View {
        Capsule().fill(on ? light : Color.black.opacity(0.82)).frame(width: width, height: 4)
            .shadow(color: on ? light.opacity(0.96) : .white.opacity(0.28), radius: on ? 4 : 0.6, y: on ? 0 : 1)
            .background {
                if on {
                    Ellipse().fill(
                        EllipticalGradient(colors: [light.opacity(0.16), light.opacity(0.055), .clear])
                    ).frame(width: 112, height: 46).allowsHitTesting(false)
                }
            }
    }
}

struct ThemeSelector: View {
    @ObservedObject var m: Model
    @Environment(\.candy) private var c
    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Candyglass").font(.space(18, .bold))
                Spacer()
                Text(c.id).foregroundStyle(c.dim)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 14) {
                ForEach(Candy.themes) { theme in
                    let selected = theme.id == c.id
                    Button {
                        m.pendingTheme = theme.id
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                HStack(spacing: 0) {
                                    theme.key
                                    theme.shell
                                }
                                Circle().fill(theme.primary).frame(width: 26, height: 26)
                                    .overlay(Circle().stroke(Color(0x19191c), lineWidth: 2))
                                if selected { Symbol("checkmark", size: 15).foregroundStyle(theme.primaryInk) }
                            }.frame(height: 66).clipShape(RoundedRectangle(cornerRadius: 11)).ring(11)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14).inset(by: -3).stroke(
                                        c.ink, lineWidth: selected ? 2 : 0))
                            Text(theme.id).font(.space(13, selected ? .bold : .regular)).foregroundStyle(
                                selected ? c.ink : c.dim)
                        }
                    }.buttonStyle(Tactile()).lift().accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }.padding(14).background(c.sheet, in: RoundedRectangle(cornerRadius: 14))
    }
}
