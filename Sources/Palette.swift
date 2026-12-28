import SwiftUI

// Port of the Candyglass case and keys. Color tokens from kit/themes.css in dark mode.
// Copyright (c) 2026 charlie5188, MIT. See Art/Candyglass-LICENSE.txt.
struct Candy: Identifiable {
    let id: String
    let primary, key, shell, plate, board, top, bay, desk: Color
    let keyA, keyB: Color
    let density, opacity: Double
    let barInk, bayInk, ink, keyInk, primaryInk: Color
    var dim: Color { ink.opacity(0.74) }
    var sheet: Color { ink.opacity(dark ? 0.08 : 0.052) }
    var dark: Bool { ink == Color.white }
    static let themes: [Candy] = [
        Candy("Bondi", 0xf2600c, 0x1b1b1d, 0x2fb3b5, 0x212124, 0x2b2b2e, 0.92, 0x167f8e, 0xe8f0f2, 0.16, 0x1a1a1f),
        Candy("Atomic Purple", 0x35d0c0, 0x1b1b1d, 0x7a55c9, 0x33244f, 0x3b2a5c, 0.42, nil, nil, nil, 0x1a1a1f),
        Candy("Clear", 0xf2c230, 0x1b1b1d, 0xb9c6cc, 0x164530, 0x1b5039, 0.12, nil, nil, nil, 0x1a1a1f),
        Candy("Strawberry", 0xe0357c, 0xf6f6f4, 0xf0569a, 0x2b2529, 0x392e34, 0.62, nil, 0xa85a7c, 0.4, 0x1a1a1f),
        Candy("Jewel", 0x9be22d, 0x1b1b1d, 0x5c7a2e, 0x232326, 0x2d2e2c, 0.3, nil, nil, nil, 0x1a1a1f),
        Candy("Dot Matrix", 0xc22a72, 0xcfccc1, 0xb7b39f, 0x474753, 0x474753, 1, 0xdbd8ce, nil, nil, 0x26262b),
        Candy("Ice", 0x2f6fed, 0xf6f6f4, 0x8fc1ec, 0x23272c, 0x2e343b, 0.22, 0xc3dcf0, nil, nil, 0x1c2126),
        Candy("Tangerine", 0x2f6fed, 0xece4d0, 0xf59a3c, 0x2c2823, 0x3a352d, 0.78, nil, 0xfff3e2, 0.2, 0x1a1a1f),
        Candy("Glyph", 0xe5383b, 0xf6f6f4, 0xc4ccd0, 0x242426, 0x313134, 0.14, 0xe6eaec, nil, nil, 0x1a1a1f),
        Candy("Model Kit", 0xe5383b, 0xf0a800, 0xa9c0dc, 0xf8f8f6, 0x2450b8, 0.14, 0xd5e2f3, nil, nil, 0x1a2238),
        Candy("Hotline", 0xf2600c, 0xe4e6ea, 0x2a52d8, 0x1a2e52, 0x1d3560, 0.45, nil, nil, nil, 0x12161f),
        Candy("Lime", 0xb5dc2e, 0xf6f6f4, 0xa3cf2c, 0x25271f, 0x33372a, 0.5, 0x7d9f24, nil, nil, 0x1a1a1f),
        Candy("Cartridge", 0xe5383b, 0x1b1b1d, 0xa81e2d, 0xece0c4, 0xd9ccad, 0.94, nil, 0xefe4cb, 0.94, 0x231a1a),
        Candy("Watermelon", 0x37c978, 0x1b1b1d, 0xe02234, 0x2c1d20, 0x3a2327, 0.5, nil, nil, nil, 0x1a1a1f),
        Candy("Sixteen Bit", 0x8f7ae6, 0xc3b8ee, 0x9a8fd0, 0x26252e, 0xbbb9c8, 0.95, 0xd2d0da, nil, nil, 0x1d1c23),
    ]
    static func named(_ name: String) -> Candy { themes.first { $0.id == name } ?? themes[0] }
    init(
        _ name: String, _ primary: UInt32, _ key: UInt32, _ shell: UInt32, _ plate: UInt32, _ board: UInt32,
        _ solid: Double, _ first: UInt32?, _ second: UInt32?, _ solid2: Double?, _ desk: UInt32
    ) {
        id = name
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
        func light(_ value: UInt32) -> Double {
            Double(value >> 16) * 0.22 + Double(value >> 8 & 255) * 0.71 + Double(value & 255) * 0.07
        }
        func printColor(_ l: Double) -> Color { l > 142 ? Color(0x16161a) : .white }
        barInk = printColor(light(a) * solid + light(board) * (1 - solid))
        bayInk = printColor(light(b) * (solid2 ?? solid) + light(board) * (1 - (solid2 ?? solid)))
        ink = printColor(light(plate))
        keyInk = printColor(light(key))
        primaryInk = light(primary) > 115 ? Color(0x141415) : .white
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
