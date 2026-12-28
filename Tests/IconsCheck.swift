import AppKit

@main
struct IconsCheck {
    static func main() throws {
        let folder = URL(fileURLWithPath: "Art/OrbitIcons", isDirectory: true)
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        let expected = Set(OrbitIcon.allCases.map { $0.rawValue + ".svg" })
        precondition(Set(files.filter { $0.hasSuffix(".svg") }) == expected, "Check Orbit Mono filenames")

        let images = OrbitIcon.load(from: folder)
        for icon in OrbitIcon.allCases {
            let file = folder.appendingPathComponent(icon.rawValue + ".svg")
            let svg = try String(contentsOf: file, encoding: .utf8)
            precondition(svg.contains("currentColor"), "Missing template color in \(icon)")
            guard let image = images[icon], image.size == NSSize(width: 24, height: 24),
                let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
            else { fatalError("Invalid SVG for \(icon)") }

            let bitmap = NSBitmapImageRep(cgImage: cgImage)
            var visible = 0
            for y in 0..<bitmap.pixelsHigh {
                for x in 0..<bitmap.pixelsWide {
                    if let pixel = bitmap.colorAt(x: x, y: y), pixel.alphaComponent > 0.5 { visible += 1 }
                }
            }
            precondition(visible > 0 && visible < bitmap.pixelsWide * bitmap.pixelsHigh, "Invalid mask for \(icon)")
        }
        print("Orbit Mono: \(images.count) SVG masks verified")
    }
}
