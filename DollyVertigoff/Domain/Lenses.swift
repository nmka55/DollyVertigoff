import Foundation

/// Which back lens the camera uses (D-129). `auto` is the multi-lens camera that picks the
/// lens as the zoom changes, like Apple's Camera app; any other choice uses that lens alone,
/// so automatic lens switching is off.
nonisolated enum LensChoice: String, CaseIterable, Sendable {
    case auto, ultraWide, wide, telephoto
}

/// How the multi-lens camera behaves during a take when the lens is `auto` (D-129).
nonisolated enum LensSwitching: String, CaseIterable, Sendable {
    /// The camera switches lenses as the zoom crosses each lens, like Apple's Camera app.
    case auto
    /// The whole take stays on the lens that covers both zooms; zoom past it is digital.
    case oneLens
}

/// One lens of the multi-lens back camera, with the zoom it is labelled with (0.5×, 1×, 5×).
nonisolated struct LensOption: Equatable, Hashable, Sendable, Identifiable {
    let choice: LensChoice
    let displayFactor: Double
    var id: LensChoice { choice }
}

/// The Camera Control's zoom slider while one lens is used alone (D-133): the lens's shown zoom
/// range, with marks at the lens buttons. Apple's slider cannot be given a range.
nonisolated struct LensZoomSlider: Equatable, Sendable {
    let shownRange: ClosedRange<Double>
    let multiplier: Double
    let marks: [Double]
    let shownValue: Double

    init(zoomRange: ClosedRange<Double>, multiplier: Double, presets: [ZoomPreset], zoom: Double) {
        let lower = zoomRange.lowerBound * multiplier
        // A slider needs some travel; the app clamps any zoom past the real range anyway.
        let range = lower...max(zoomRange.upperBound * multiplier, lower + 0.1)
        shownRange = range
        self.multiplier = multiplier
        marks = presets.map(\.displayFactor).filter { range.contains($0) }
        shownValue = min(max(zoom * multiplier, range.lowerBound), range.upperBound)
    }

    /// A slider value (shown zoom) as the camera's zoom factor.
    func deviceZoom(shown: Double) -> Double {
        shown / max(multiplier, 0.001)
    }
}

nonisolated enum LensMath {
    /// The lenses of a multi-lens camera, widest first (D-015). `switchOverFactors` gives the
    /// zoom where each next lens takes over; each lens is labelled with the zoom it starts at.
    /// Empty when there is one lens or the data does not fit.
    static func options(kinds: [LensChoice?], displayMultiplier: Double, switchOverFactors: [Double]) -> [LensOption] {
        guard kinds.count > 1, switchOverFactors.count == kinds.count - 1 else { return [] }
        var options: [LensOption] = []
        for (index, kind) in kinds.enumerated() {
            guard let kind, kind != .auto, !options.contains(where: { $0.choice == kind }) else { return [] }
            let factor = index == 0 ? 1 : switchOverFactors[index - 1]
            options.append(LensOption(choice: kind, displayFactor: displayMultiplier * factor))
        }
        return options
    }

    /// The narrowest lens that still shows the whole picture at `zoom` (device units):
    /// a lens covers every zoom from its switch-over factor up. Index into the lens list.
    static func lensIndex(covering zoom: Double, switchOverFactors: [Double]) -> Int {
        switchOverFactors.filter { $0 <= zoom + 0.0001 }.count
    }
}
