import SwiftUI

private struct PaletteKey: EnvironmentKey { static let defaultValue = Candy.themes[0] }
extension EnvironmentValues {
    var candy: Candy {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

struct CandyKey: ButtonStyle {
    @Environment(\.candy) private var c
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.isEnabled) private var enabled
    var main = false
    var danger = false
    var compact = false
    var padded = false
    var latched = false
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed || latched
        let shape = RoundedRectangle(cornerRadius: compact ? 8 : 11, style: .circular)
        let ink = danger ? c.dangerInk : main ? c.primaryInk : c.keyInk
        let fill = danger ? c.danger : main ? c.primary : c.key
        let darkKey = ink == Color.white
        let upper = main ? fill : c.keyA
        let lower = main ? fill : c.keyB
        let seam = c.highContrast ? c.ink : Color.black.opacity(main || darkKey ? 0.62 : 0.2)
        let drop: Double = main || darkKey ? 0.60 : 0.20
        let highlight = Color.white.opacity(main || darkKey ? 0.18 : 0.75)
        let low = Color.black.opacity(main || darkKey ? 0.45 : 0.12)
        // Candyglass key lighting stays on the cap, independent of the text and SVG.
        return configuration.label
            .orbitFont(13, enabled && (main || latched) ? .bold : .regular)
            .padding(.horizontal, padded ? 13 : 0).frame(minHeight: padded ? (compact ? 28 : 36) : 0)
            .foregroundStyle(main ? ink : (darkKey ? Color(0xf2f2ef) : Color(0x151517)))
            .background {
                ZStack {
                    if !pressed {
                        shape.inset(by: 1).fill(fill).shadow(color: .black.opacity(drop), radius: 3, y: 4)
                    }
                    shape.fill(
                        EllipticalGradient(
                            colors: [upper, lower], center: .top, startRadiusFraction: 0, endRadiusFraction: 1.3
                        ))
                    if main {
                        shape.fill(
                            EllipticalGradient(
                                colors: [.white.opacity(ink == .white ? 0 : 0.10), .clear], center: .top,
                                startRadiusFraction: 0,
                                endRadiusFraction: 1.3))
                    }
                    if pressed {
                        shape.stroke(.black.opacity(0.28), lineWidth: 3).blur(radius: 1.5).offset(y: 2)
                            .clipShape(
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
        Capsule().fill(on ? light : Color.black.opacity(0.82)).frame(width: width, height: 4.5)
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
                Text("Candyglass").orbitFont(18, .bold)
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
                                if selected { Symbol(.confirm, size: 15).foregroundStyle(theme.primaryInk) }
                            }.frame(height: 66).clipShape(RoundedRectangle(cornerRadius: 11)).ring(11)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14).inset(by: -3).stroke(
                                        c.ink, lineWidth: selected ? 2 : 0))
                            Text(theme.id).orbitFont(13, selected ? .bold : .regular).foregroundStyle(
                                selected ? c.ink : c.dim)
                        }
                    }.buttonStyle(Tactile()).lift().accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }.padding(14).candyCard(c)
    }
}
