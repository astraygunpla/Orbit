import AppKit

enum OrbitIcon: String, CaseIterable {
    case orbit, search, sync, settings, gamepad, library, play, shuffle, platforms, folder
    case folderAdd = "folder-add"
    case cover, heart, favorite, unfavorite, more, theme, language, sound, tune, dpad
    case archive, inbox, restore, edit, trash, warning, clear, back, next, up, down
    case add, remove, confirm, close, display, disc, keyboard, power

    // Keep small template images separate from the evictable game cover cache.
    private static let images: [OrbitIcon: NSImage] = {
        guard let resources = Bundle.main.resourceURL else { return [:] }
        return load(from: resources.appendingPathComponent("OrbitIcons"))
    }()

    static func load(from directory: URL) -> [OrbitIcon: NSImage] {
        var result: [OrbitIcon: NSImage] = [:]
        for icon in allCases {
            let file = directory.appendingPathComponent(icon.rawValue).appendingPathExtension("svg")
            result[icon] = NSImage(contentsOf: file)
        }
        return result
    }

    var image: NSImage {
        Self.images[self] ?? NSImage(size: NSSize(width: 24, height: 24))
    }
}
