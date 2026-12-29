import AppKit
import SwiftUI

enum OrbitFont: Int, CaseIterable {
    case regular = 400
    case bold = 700

    // Bind the wght axis to the bundled font without installing it on the Mac.
    private static let faces: [OrbitFont: CTFont] = {
        guard let url = Bundle.main.url(forResource: "HostGrotesk", withExtension: "ttf"),
            let source = CGDataProvider(url: url as CFURL), let face = CGFont(source)
        else { return [:] }
        let base = CTFontCreateWithGraphicsFont(face, 14, nil, nil)
        let descriptor = CTFontCopyFontDescriptor(base)
        return Dictionary(
            uniqueKeysWithValues: allCases.map { weight in
                let variant = CTFontDescriptorCreateCopyWithVariation(
                    descriptor, 0x7767_6874 as NSNumber, CGFloat(weight.rawValue))
                return (weight, CTFontCreateCopyWithAttributes(base, 14, nil, variant))
            })
    }()

    func native(_ size: CGFloat) -> NSFont {
        guard let face = Self.faces[self] else {
            return .systemFont(ofSize: size, weight: self == .bold ? .bold : .regular)
        }
        return CTFontCreateCopyWithAttributes(face, size, nil, nil) as NSFont
    }

    static func tracking(_ size: CGFloat) -> CGFloat {
        size * (size >= 18 ? -0.025 : -0.015)
    }
}

extension View {
    func orbitFont(_ size: CGFloat, _ weight: OrbitFont = .regular) -> some View {
        font(Font(weight.native(size) as CTFont)).tracking(OrbitFont.tracking(size))
    }
}
