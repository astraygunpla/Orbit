import SwiftUI

// The edge is measured from the outside of the plastic to the opaque plate.
// Keep drawings inside that edge so they don't obscure text or intercept clicks.
struct Mould: View {
    let c: Candy
    let wall: CGFloat
    var radius: CGFloat { wall + 9 }
    @Environment(\.accessibilityReduceTransparency) private var opaque
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        let light = LinearGradient(
            colors: [.white.opacity(0.84), .white.opacity(0.13), .clear, .white.opacity(0.36)],
            startPoint: .topLeading, endPoint: .bottomTrailing)
        let width = max(1.5, wall * 0.14)
        ZStack {
            shape.strokeBorder(c.highContrast ? c.ink : .black.opacity(0.55))
            shape.inset(by: 1).strokeBorder(light, lineWidth: 1.4)
            if !opaque && !c.highContrast {
                shape.inset(by: 2).strokeBorder(c.shell.opacity(0.42), lineWidth: wall * 0.52)
                    .blur(radius: wall * 0.19)
                shape.inset(by: width).strokeBorder(
                    .white.opacity(0.25 + 0.13 * c.frost),
                    lineWidth: width * 1.5
                ).blur(radius: width)
                if c.fringe > 0 {
                    shape.inset(by: 2).strokeBorder(.cyan.opacity(c.fringe * 0.42))
                        .offset(x: -0.8, y: -0.8)
                    shape.inset(by: 2).strokeBorder(.pink.opacity(c.fringe * 0.39))
                        .offset(x: 0.8, y: 0.8)
                }
                shape.inset(by: width * 0.85).strokeBorder(light, lineWidth: width)
                    .blur(radius: width * (0.38 + c.frost * 0.4))
                shape.inset(by: wall * 0.59).strokeBorder(.black.opacity(0.16), lineWidth: width)
                    .blur(radius: width)
                ribs
            }
        }.clipShape(shape).allowsHitTesting(false).accessibilityHidden(true)
    }
    private var ribs: some View {
        Canvas { ctx, size in
            let reach = min(wall - 1, wall * (0.60 + c.bend * 0.1))
            for right in [true, false] {
                for bottom in [true, false] {
                    var corner = ctx
                    corner.translateBy(x: right ? size.width : 0, y: bottom ? size.height : 0)
                    corner.scaleBy(x: right ? -1 : 1, y: bottom ? -1 : 1)
                    if wall >= 14 {
                        let r = min(wall * 0.185, 5.5)
                        let k = wall * 0.69
                        let socket = Path(ellipseIn: CGRect(x: k - r, y: k - r, width: r * 2, height: r * 2))
                        corner.fill(socket, with: .color(.black.opacity(0.34)))
                        corner.stroke(socket, with: .color(.white.opacity(c.ribs)), lineWidth: r * 0.5)
                    }
                    let thickness = max(1.6, wall * 0.11)
                    for val in [radius + 5, radius + 5 + thickness * 3] {
                        for vertical in [true, false] {
                            var rib = corner
                            rib.translateBy(x: vertical ? val : 0, y: vertical ? 0 : val)
                            if !vertical {
                                rib.rotate(by: .degrees(90))
                                rib.scaleBy(x: 1, y: -1)
                            }
                            let rect = CGRect(x: 0, y: 0, width: thickness, height: reach)
                            rib.fill(
                                Path(rect),
                                with: .linearGradient(
                                    Gradient(colors: [
                                        .white.opacity(c.ribs), .white.opacity(c.ribs * 0.5),
                                        .black.opacity(0.13),
                                    ]),
                                    startPoint: .zero, endPoint: CGPoint(x: thickness, y: 0)))
                        }
                    }
                }
            }
        }
    }
}

struct CandyVents: View {
    @Environment(\.candy) private var c
    var body: some View {
        if c.vents != .none {
            Canvas { context, size in
                var cutouts = Path()
                let count = max(0, Int(size.width / 8))
                for i in 0..<count {
                    let x = CGFloat(i) * 8 + 1
                    switch c.vents {
                    case .holes:
                        for y in [2, 9, 16] {
                            cutouts.addEllipse(in: CGRect(x: x, y: CGFloat(y), width: 4, height: 4))
                        }
                    case .slots, .grip:
                        cutouts.addRoundedRect(
                            in: CGRect(x: x, y: 2, width: c.vents == .slots ? 4 : 2, height: 18),
                            cornerSize: CGSize(width: 2, height: 2))
                    case .none: break
                    }
                }
                var highlight = context
                highlight.translateBy(x: 0.5, y: 1)
                highlight.fill(cutouts, with: .color(.white.opacity(0.25)))
                context.fill(cutouts, with: .color(.black.opacity(c.vents == .grip ? 0.28 : 0.63)))
            }.frame(height: 22).allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

extension View {
    // The WebKit viewport ends at the outer glass. Keep the shadow in the transparent
    // native margin so the desk cannot form a second rectangular frame.
    func floatingShell(wall: CGFloat, margin: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: wall + 9, style: .circular)
        return clipShape(shape)
            .background {
                shape.fill(.black.opacity(0.34)).blur(radius: margin * 0.28)
                    .offset(y: margin * 0.16).allowsHitTesting(false)
            }
            .padding(margin)
    }
    func candyPanel(_ c: Candy, header: CGFloat, rim: CGFloat = 6) -> some View {
        return background(
            GlassWeb(kind: .panel, c: c, header: header)
                .allowsHitTesting(false).accessibilityHidden(true)
        )
        .floatingShell(wall: c.dialogWall, margin: rim)
    }
    func candyCard(_ c: Candy) -> some View {
        let shape = RoundedRectangle(cornerRadius: 17, style: .circular)
        return background {
            shape.fill(c.plate)
                .overlay(shape.fill(c.dark ? .white.opacity(0.025) : .clear))
                .shadow(color: Color(0x080a12).opacity(0.1), radius: 1, y: 1)
                .shadow(color: Color(0x080a12).opacity(0.12), radius: 3, x: 1, y: 3)
                .overlay(shape.strokeBorder(.white.opacity(c.dark ? 0.12 : 0.82), lineWidth: 1))
                .overlay(
                    shape.inset(by: -0.25).stroke(
                        c.highContrast ? c.ink : .black.opacity(c.dark ? 0.85 : 0.26),
                        lineWidth: c.highContrast ? 1 : 0.5))
        }
    }
    func plate(_ c: Candy) -> some View {
        let shape = RoundedRectangle(cornerRadius: 9, style: .circular)
        return background {
            shape.fill(c.plate)
            shape.fill(
                LinearGradient(
                    colors: [.white.opacity(0.035), .clear, .clear],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
        }.clipShape(shape)
            .overlay(
                shape.inset(by: 0.8).strokeBorder(.white.opacity(c.dark ? 0.10 : 0.62)).allowsHitTesting(false)
            )
            .overlay(shape.strokeBorder(.black.opacity(c.dark ? 0.72 : 0.32)).allowsHitTesting(false))
            .background(shape.fill(Color(0x080a12).opacity(0.5)).blur(radius: 0.75).offset(y: 1))
            .background(
                shape.inset(by: 0.5).fill(Color(0x080a12).opacity(0.5)).blur(radius: 2).offset(x: 3.3, y: 3.4)
            )
            .foregroundStyle(c.ink).environment(\.colorScheme, c.dark ? .dark : .light)
    }
}
