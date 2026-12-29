import Foundation

// Candyglass demo .fdr. Keep NSScrollView for momentum, VoiceOver, wheel and ScrollViewReader.
struct FaderMetrics: Equatable {
    var extent: CGFloat = 0
    var page: CGFloat = 0
    var offset: CGFloat = 0
    var maximum: CGFloat { max(0, extent - page) }
    var track: CGFloat { max(0, page - 28) }
    var visible: Bool { maximum > 1 && track >= 44 }
    var length: CGFloat { min(track, max(28, track * page / max(1, extent))) }
    var travel: CGFloat { track - length }
    var position: CGFloat { travel * min(max(0, offset), maximum) / max(1, maximum) }
    func pageTarget(forward: Bool) -> CGFloat {
        min(maximum, max(0, offset + (forward ? 0.9 : -0.9) * page))
    }
    func target(_ start: CGFloat, _ displacement: CGFloat) -> CGFloat {
        min(maximum, max(0, start + displacement * maximum / max(1, travel)))
    }
}
