import SwiftUI

// Port of the Candyglass case and keys. Color tokens from kit/themes.css in dark mode.
// Copyright (c) 2026 charlie5188, MIT. See Art/Candyglass-LICENSE.txt.
enum Vent { case slots, holes, grip, none }

struct Candy: Identifiable {
    let edge: CGFloat
    let frost, ribs, detail, bend, fringe: Double
    let vents: Vent
    let danger, dangerInk: Color
    var dialogWall: CGFloat { min(22, max(14, edge)) }
    let id: String
    let primary, key, shell, plate, board, top, bay, desk: Color
    let keyA, keyB: Color
    let density, opacity: Double
    let barInk, bayInk, ink, keyInk, primaryInk: Color
    var highContrast = false
    func contrast(_ enabled: Bool) -> Candy {
        var copy = self
        copy.highContrast = highContrast || enabled
        return copy
    }
    var dim: Color { highContrast ? ink : ink.opacity(0.74) }
    var dangerText: Color {
        if highContrast { return ink }
        if danger == Color(0xf2c230) { return dark ? Color(0xffdb80) : Color(0x735000) }
        return dark ? Color(0xffafaf) : Color(0xa31328)
    }
    var sheet: Color { ink.opacity(dark ? 0.08 : 0.052) }
    var dark: Bool { ink == Color.white }
    static let themes: [Candy] = [
        Candy(
            "Bondi", 0xf2600c, 0x1b1b1d, 0x2fb3b5, 0x212124, 0x2b2b2e, 0.68, 0x56d9e7, 0xf2f2f2, 0, 0x202023,
            edge: 28, frost: 0.34, ribs: 0.23, detail: 0.31, bend: 0.53, fringe: 0.25, vents: .slots,
            danger: 0xdc2f3d),
        Candy(
            "Atomic Purple", 0x35d0c0, 0x1b1b1d, 0x7a55c9, 0x33244f, 0x2c2c2e, 0.36, 0xc7a4ff, nil, nil,
            0x202023,
            edge: 26, frost: 0, ribs: 0.5, detail: 0.95, bend: 1.5, fringe: 0.35, vents: .slots,
            danger: 0xdc2f3d),
        Candy(
            "Clear", 0xf2c230, 0x1b1b1d, 0xb9c6cc, 0x164530, 0x15402d, 0.04, 0xf2f2f2, nil, nil, 0x202023,
            edge: 32, frost: 0, ribs: 0.5, detail: 0.9, bend: 1.5, fringe: 0.7, vents: .slots, danger: 0xdc2f3d),
        Candy(
            "Strawberry", 0xe0357c, 0xf6f6f4, 0xf0569a, 0x2b2529, 0x392e34, 0.26, 0xf0569a, 0xf2f2f2, 0,
            0x202023,
            edge: 42, frost: 0.52, ribs: 0.45, detail: 0.6, bend: 1.979, fringe: 0.4, vents: .slots,
            danger: 0xf2c230),
        Candy(
            "Jewel", 0x9be22d, 0x1b1b1d, 0x5c7a2e, 0x232326, 0x2c2c2e, 0.18, 0xa1a5ab, nil, nil, 0x202023,
            edge: 26, frost: 0, ribs: 0.45, detail: 0.9, bend: 2.341, fringe: 1, vents: .none, danger: 0xdc2f3d),
        Candy(
            "Dot Matrix", 0xc22a72, 0xcfccc1, 0xb7b39f, 0x474753, 0x474753, 1, 0xdbd8ce, nil, nil, 0x202023,
            edge: 38, frost: 0.7, ribs: 0.23, detail: 0.31, bend: 0.53, fringe: 0, vents: .slots,
            danger: 0xf2c230),
        Candy(
            "Ice", 0x2f6fed, 0xf6f6f4, 0x8fc1ec, 0x23272c, 0x2e343b, 0.06, 0xf2f2f2, nil, nil, 0x1c2126,
            edge: 44,
            frost: 0.78, ribs: 0.23, detail: 0.31, bend: 2.364, fringe: 0.6, vents: .slots, danger: 0xdc2f3d),
        Candy(
            "Tangerine", 0x2f6fed, 0xece4d0, 0xf59a3c, 0x2c2823, 0x3a352d, 0.32, 0xffae55, 0xf2f2f2, 0,
            0x202023,
            edge: 14, frost: 0.38, ribs: 0.23, detail: 0.75, bend: 1.4, fringe: 0.15, vents: .holes,
            danger: 0xdc2f3d),
        Candy(
            "Glyph", 0xe5383b, 0xf6f6f4, 0xc4ccd0, 0x242426, 0x313134, 0, 0xf2f2f2, nil, nil, 0x202023,
            edge: 12,
            frost: 0, ribs: 0.6, detail: 1, bend: 1.5, fringe: 0, vents: .holes, danger: 0xf2c230),
        Candy(
            "Model Kit", 0xe5383b, 0xf0a800, 0xa9c0dc, 0xf8f8f6, 0x2450b8, 0.06, 0xf2f2f2, nil, nil, 0x202023,
            edge: 30, frost: 0, ribs: 0.55, detail: 0.8, bend: 1.5, fringe: 0.55, vents: .slots,
            danger: 0xf2c230),
        Candy(
            "Hotline", 0xf2600c, 0xe4e6ea, 0x2a52d8, 0x1a2e52, 0x1b2f52, 0.38, 0x2a52d8, nil, nil, 0x12161f,
            edge: 28, frost: 0.42, ribs: 0.45, detail: 0.9, bend: 1.5, fringe: 0, vents: .slots,
            danger: 0xdc2f3d),
        Candy(
            "Lime", 0xb5dc2e, 0xf6f6f4, 0xa3cf2c, 0x25271f, 0x33372a, 0.3, 0xb3ee55, nil, nil, 0x202023,
            edge: 34,
            frost: 0.62, ribs: 0.45, detail: 0.7, bend: 1.708, fringe: 0, vents: .slots, danger: 0xdc2f3d),
        Candy(
            "Cartridge", 0xe5383b, 0x1b1b1d, 0xa81e2d, 0xece0c4, 0xd9ccad, 0.92, 0xa81e2d, 0xefe4cb, 0.94,
            0x202023, edge: 20, frost: 0.6, ribs: 0.23, detail: 0.31, bend: 0.53, fringe: 0, vents: .grip,
            danger: 0xf2c230),
        Candy(
            "Watermelon", 0x37c978, 0x1b1b1d, 0xe02234, 0x2c1d20, 0x2c2c2e, 0.34, 0xe02234, nil, nil, 0x202023,
            edge: 24, frost: 0, ribs: 0.45, detail: 0.9, bend: 2.067, fringe: 0.2, vents: .slots,
            danger: 0xdc2f3d),
        Candy(
            "Sixteen Bit", 0x8f7ae6, 0xc3b8ee, 0x9a8fd0, 0x26252e, 0xbbb9c8, 1, 0xd6d4dc, nil, nil, 0x1d1c23,
            edge: 26, frost: 0.6, ribs: 0.23, detail: 0.31, bend: 0.53, fringe: 0, vents: .grip,
            danger: 0xdc2f3d),
    ]
    static func named(_ name: String) -> Candy { themes.first { $0.id == name } ?? themes[0] }
    init(
        _ name: String, _ primary: UInt32, _ key: UInt32, _ shell: UInt32, _ plate: UInt32, _ board: UInt32,
        _ solid: Double, _ first: UInt32?, _ second: UInt32?, _ solid2: Double?, _ desk: UInt32, edge: CGFloat,
        frost: Double, ribs: Double, detail: Double,
        bend: Double, fringe: Double, vents: Vent, danger: UInt32
    ) {
        id = name
        self.edge = edge
        self.frost = frost
        self.ribs = ribs
        self.detail = detail
        self.bend = bend
        self.fringe = fringe
        self.vents = vents
        self.danger = Color(danger)
        dangerInk = Self.printOn(danger)
        self.primary = Color(primary)
        self.key = Color(key)
        // Candyglass --key-a and --key-b, precomputed in OKLab for the shipped key colors.
        switch key {
        case 0x1b1b1d:
            keyA = Color(0x58585b)
            keyB = Color(0x363638)
        case 0xc3b8ee:
            keyA = Color(0xdedbee)
            keyB = Color(0xc6bbf1)
        case 0xcfccc1:
            keyA = Color(0xeae9e5)
            keyB = Color(0xd2cfc4)
        case 0xe4e6ea:
            keyA = Color(0xfdfeff)
            keyB = Color(0xe6e8ec)
        case 0xece4d0:
            keyA = Color(0xfffef6)
            keyB = Color(0xefe7d3)
        case 0xf0a800:
            keyA = Color(0xead1ab)
            keyB = Color(0xf3ab0e)
        case 0xf6f6f4:
            keyA = Color(0xfefefd)
            keyB = Color(0xe9e9e7)
        default:
            keyA = Color(key)
            keyB = Color(key)
        }
        self.shell = Color(shell)
        self.plate = Color(plate)
        self.board = Color(board)
        let a = first ?? shell
        let b = second ?? a
        top = Color(a)
        bay = Color(b)
        density = solid
        opacity = solid2 ?? solid
        self.desk = Color(desk)
        barInk = ["Dot Matrix", "Sixteen Bit"].contains(name) ? Color(0x151517) : .white
        bayInk = name == "Cartridge" ? Color(0x151517) : barInk
        ink = Self.printOn(plate)
        keyInk = Self.printOn(key)
        primaryInk = Self.printOn(primary)
    }
    // Compare the two available ink colours against the actual sRGB fill.
    static func printOn(_ rgb: UInt32) -> Color {
        func linear(_ n: UInt32) -> Double {
            let x = Double(n & 255) / 255
            return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
        }
        let luminance = linear(rgb >> 16) * 0.2126 + linear(rgb >> 8) * 0.7152 + linear(rgb) * 0.0722
        return luminance > 0.179 ? .black : .white
    }
}

extension Color {
    init(_ hex: UInt32) {
        self.init(
            .sRGB, red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255,
            blue: Double(hex & 255) / 255, opacity: 1)
    }
}
extension Candy {
    var lamp: Color { dark ? .white : primary }
}
