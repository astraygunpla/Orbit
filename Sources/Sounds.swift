import AppKit

// Short macOS interface sounds, played at app-local volume only.
@MainActor
enum UISounds {
    enum Cue: String, CaseIterable {
        case move = "Pop", confirm = "Tink", back = "Funk"
    }
    static var enabled = true
    static let sounds = Dictionary(
        uniqueKeysWithValues: Cue.allCases.compactMap { cue -> (Cue, NSSound)? in
            guard let sound = NSSound(named: NSSound.Name(cue.rawValue)) else { return nil }
            sound.volume = cue == .move ? 0.15 : 0.23
            return (cue, sound)
        })
    private static var last = -1.0
    static func play(_ cue: Cue) {
        let time = ProcessInfo.processInfo.systemUptime
        guard enabled, time - last > 0.055, let sound = sounds[cue] else { return }
        last = time
        if sound.isPlaying { sound.stop() }
        sound.play()
    }
    static func input(_ key: Input) {
        play(key == .back ? .back : key.isDirection || key.isTabShortcut ? .move : .confirm)
    }
}
