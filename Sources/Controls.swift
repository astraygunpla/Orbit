import SwiftUI

// Native equivalents of Candyglass separator, select, field, segments, switch and slider.
struct CandySeparator: View {
    @Environment(\.candy) private var c
    var vertical = false
    var title: String?
    var edge: Color { c.highContrast ? c.ink : c.dark ? .black.opacity(0.62) : Color(0x14141e).opacity(0.2) }
    var bevel: Color { .white.opacity(c.dark ? 0.10 : 0.85) }
    var line: some View {
        VStack(spacing: 0) {
            edge.frame(height: 1)
            bevel.frame(height: 1)
        }.accessibilityHidden(true)
    }
    var body: some View {
        if vertical {
            HStack(spacing: 0) {
                edge.frame(width: 1)
                bevel.frame(width: 1)
            }.accessibilityHidden(true)
        } else if let title {
            HStack(spacing: 10) {
                line
                Text(title).orbitFont(12).foregroundStyle(c.dim).fixedSize()
                line
            }
        } else {
            line
        }
    }
}
struct CandyField: ViewModifier {
    @Environment(\.candy) private var c
    @Environment(\.accessibilityReduceMotion) private var reduce
    var focused: Bool
    var invalid = false
    var light: Color { invalid ? c.danger : c.lamp }
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10)
        return content.background {
            shape.fill(.black.opacity(c.dark ? 0.34 : 0.052))
            if focused || invalid {
                shape.fill(
                    EllipticalGradient(
                        colors: [light.opacity(0.30), light.opacity(0.07), .clear], center: .bottom))
            }
        }.overlay(alignment: .bottom) {
            if focused || invalid {
                Capsule().fill(light).frame(height: 2).shadow(color: light.opacity(0.85), radius: 4)
                    .padding(.horizontal, 13).padding(.bottom, 3).allowsHitTesting(false)
            }
        }.overlay { if c.highContrast { shape.strokeBorder(c.ink, lineWidth: focused ? 2 : 1) } }.animation(
            reduce ? nil : .easeOut(duration: 0.12), value: focused)
    }
}
struct SelectionKeys: ViewModifier {
    let count: Int
    @Binding var selected: Int
    @FocusState private var focused: Bool
    @State private var id = UUID()
    @MainActor private static var current: UUID?
    @MainActor static func handles(_ e: NSEvent) -> Bool {
        current != nil && [115, 119, 123, 124, 125, 126, 36, 49].contains(e.keyCode)
    }
    func body(content: Content) -> some View {
        content.focusable().focused($focused)
            .onChange(of: focused) { _, on in
                if on { Self.current = id } else if Self.current == id { Self.current = nil }
            }
            .onDisappear { if Self.current == id { Self.current = nil } }
            .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow, .home, .end, .space, .return]) {
                event in
                guard count > 0 else { return .ignored }
                switch event.key {
                case .home: selected = 0
                case .end: selected = count - 1
                case .leftArrow, .upArrow: selected = (selected + count - 1) % count
                case .rightArrow, .downArrow: selected = (selected + 1) % count
                default: return .handled
                }
                UISounds.play(.move)
                return .handled
            }
    }
}
extension View {
    func selectionKeys(count: Int, selected: Binding<Int>) -> some View {
        modifier(SelectionKeys(count: count, selected: selected))
    }
}

struct CandySegments: View {
    @Environment(\.candy) private var c
    @Environment(\.accessibilityReduceMotion) private var reduce
    let labels: [String]
    @Binding var selected: Int
    var body: some View {
        HStack(spacing: 0) {
            ForEach(labels.indices, id: \.self) { i in
                Button {
                    UISounds.play(.move)
                    selected = i
                } label: {
                    Text(labels[i]).lineLimit(1).orbitFont(14, selected == i ? .bold : .regular)
                        .frame(maxWidth: .infinity).frame(height: 30).contentShape(Rectangle())
                }.buttonStyle(.plain).focusable(false)
                    .foregroundStyle(selected == i ? c.keyInk : c.ink)
                    .accessibilityAddTraits(selected == i ? .isSelected : []).lift()
            }
        }.background {
            GeometryReader { bounds in
                let width = bounds.size.width / CGFloat(max(1, labels.count))
                let cap = RoundedRectangle(cornerRadius: 8, style: .circular)
                cap.fill(LinearGradient(colors: [c.keyA, c.keyB], startPoint: .top, endPoint: .bottom))
                    .overlay(cap.strokeBorder(.white.opacity(0.12)))
                    .overlay(cap.stroke(c.highContrast ? c.ink : .black.opacity(0.6), lineWidth: 0.8))
                    .frame(width: width).shadow(color: .black.opacity(0.55), radius: 3, y: 3)
                    .offset(x: CGFloat(selected) * width)
                    .animation(reduce ? nil : .timingCurve(0.3, 0.9, 0.3, 1, duration: 0.2), value: selected)
            }.allowsHitTesting(false)
        }.padding(3).frame(height: 36)
            .background(.black.opacity(c.dark ? 0.46 : 0.13), in: RoundedRectangle(cornerRadius: 11))
            .overlay(
                RoundedRectangle(cornerRadius: 11).strokeBorder(
                    c.highContrast ? c.ink : .black.opacity(c.dark ? 0.65 : 0.20))
            )
            .selectionKeys(count: labels.count, selected: $selected)
    }
}
private struct Grip: View {
    let light: Bool
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<(light ? 4 : 3), id: \.self) { _ in
                Rectangle().fill(Color.black.opacity(light ? 0.24 : 0.86)).frame(width: 1, height: 12)
                    .background(Rectangle().fill(.white.opacity(light ? 0.85 : 0.42)).offset(x: 1))
            }
        }
    }
}
struct CandySwitch: ToggleStyle {
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.candy) private var c
    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn
        Button {
            configuration.isOn.toggle()
            UISounds.play(.confirm)
        } label: {
            HStack {
                configuration.label
                Spacer()
                ZStack {
                    let well = RoundedRectangle(cornerRadius: 8)
                    well.fill(c.dark ? Color(0x040405) : Color(0xcbcbc5))
                    if on { well.inset(by: 2).fill(c.primary) }
                    well.stroke(.black.opacity(0.8), lineWidth: 4).blur(radius: 2).clipShape(well)
                    well.strokeBorder(c.highContrast ? c.ink : .black.opacity(0.75))
                    Symbol(on ? .confirm : .close, size: 11).foregroundStyle(
                        on ? c.primaryInk : Color.white.opacity(0.65)
                    ).offset(x: on ? -11 : 11)
                    RoundedRectangle(cornerRadius: 6).fill(
                        LinearGradient(colors: [.white, Color(0xdededa)], startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: 22, height: 20).overlay(Grip(light: true)).shadow(
                        color: .black.opacity(0.8), radius: 2, y: 1
                    ).offset(x: on ? 9 : -9)
                }.frame(width: 44, height: 24).animation(reduce ? nil : .easeOut(duration: 0.13), value: on)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch)
        }
    }
}
struct CandySlider: View {
    @Environment(\.candy) private var c
    let title: String
    let range: ClosedRange<Double>
    let step: Double
    let unit: String
    @Binding var value: Double
    var body: some View {
        HStack(spacing: 14) {
            Text(title).frame(width: 170, alignment: .leading)
            GeometryReader { proxy in
                let travel = max(1, proxy.size.width - 16)
                let span = range.upperBound - range.lowerBound
                let x = travel * (value - range.lowerBound) / span
                ZStack(alignment: .leading) {
                    Capsule().fill(.black.opacity(c.dark ? 0.52 : 0.22)).frame(height: 6)
                        .overlay(alignment: .leading) { Capsule().fill(c.primary).frame(width: x + 8) }
                        .overlay(
                            Capsule().stroke(.black.opacity(0.42), lineWidth: 2).blur(radius: 1).offset(y: 1)
                                .clipShape(Capsule()))
                    RoundedRectangle(cornerRadius: 5).fill(
                        LinearGradient(
                            colors: [c.keyA, c.keyB], startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: 17, height: 25).overlay(Grip(light: c.keyInk != .white)).overlay(
                        Rectangle().fill(c.keyInk).frame(width: 1.5, height: 13)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.black.opacity(0.8)))
                    .shadow(color: .black.opacity(0.5), radius: 2, y: 2).offset(x: x)
                }.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0).onChanged { drag in
                            let v = min(1, max(0, (drag.location.x - 8) / travel))
                            let next = range.lowerBound + (span * v / step).rounded() * step
                            if next != value { value = next }
                        })
            }.frame(height: 28)
            Text("\(Int(value.rounded()))\(unit)").orbitFont(13).monospacedDigit().foregroundStyle(c.dim).frame(
                width: 64, alignment: .trailing)
        }.focusable()
            .onKeyPress(.leftArrow) {
                value = max(range.lowerBound, value - step)
                return .handled
            }
            .onKeyPress(.rightArrow) {
                value = min(range.upperBound, value + step)
                return .handled
            }
            .accessibilityRepresentation { Slider(value: $value, in: range, step: step) { Text(title) } }
    }
}
