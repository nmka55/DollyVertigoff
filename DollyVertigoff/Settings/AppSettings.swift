import Foundation
import Observation

/// User preferences, persisted in UserDefaults that only this app reads and writes
/// (privacy manifest reason CA92.1, D-018).
@Observable
final class AppSettings {
    private enum Key {
        static let language = "appLanguage"
        static let opensPreviewAfterCapture = "opensPreviewAfterCapture"
        static let playsSoundCuesDuringRecording = "playsSoundCuesDuringRecording"
        static let shotDuration = "shotDurationSeconds"
        static let countdown = "countdownSeconds"
        static let formatSelections = "formatSelections"
        static let frameGuidance = "frameGuidance"
        static let outlineColor = "outlineColor"
        static let outlineWidth = "outlineWidthPixels"
        static let outlineOpacity = "outlineOpacity"
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// `nil` until the person picks a language on the first-launch screen (D-004).
    var language: AppLanguage? {
        didSet { defaults.set(language?.rawValue, forKey: Key.language) }
    }

    /// Show the preview sheet right after a take. On by default (D-030, D-040).
    var opensPreviewAfterCapture: Bool {
        didSet { defaults.set(opensPreviewAfterCapture, forKey: Key.opensPreviewAfterCapture) }
    }

    /// Play pacing sounds during the take as well as the countdown. Off by default,
    /// because the sounds end up in the recorded audio (D-038).
    var playsSoundCuesDuringRecording: Bool {
        didSet { defaults.set(playsSoundCuesDuringRecording, forKey: Key.playsSoundCuesDuringRecording) }
    }

    /// Length of a take, shown in the shot bar (D-022, D-035, D-067).
    var shotDuration: ShotDuration {
        didSet { defaults.set(shotDuration.seconds, forKey: Key.shotDuration) }
    }

    /// Countdown before recording (D-039, D-067).
    var countdown: CountdownOption {
        didSet { defaults.set(countdown.rawValue, forKey: Key.countdown) }
    }

    /// The format chosen for each camera, by camera unique ID (D-034, D-076).
    var formatSelections: [String: FormatSelection] {
        didSet { defaults.set(try? JSONEncoder().encode(formatSelections), forKey: Key.formatSelections) }
    }

    /// What stays on screen during a take: nothing, the first frame semi-transparent, or its
    /// outline (D-080). Default: object outline (D-085, owner).
    var frameGuidance: FrameGuidance {
        didSet { defaults.set(frameGuidance.rawValue, forKey: Key.frameGuidance) }
    }

    /// Outline look, shown in Settings when Object Outline is selected (D-100).
    var outlineColor: OutlineColor {
        didSet { defaults.set(outlineColor.rawValue, forKey: Key.outlineColor) }
    }

    /// 3–11 screen pixels in steps of 2 (D-100, AUDIT_LOG A-09).
    var outlineWidthPixels: Int {
        didSet { defaults.set(outlineWidthPixels, forKey: Key.outlineWidth) }
    }

    /// 0.2–1 (D-100).
    var outlineOpacity: Double {
        didSet { defaults.set(outlineOpacity, forKey: Key.outlineOpacity) }
    }

    static let outlineOpacityRange: ClosedRange<Double> = 0.2...1

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = defaults.string(forKey: Key.language).flatMap(AppLanguage.init(rawValue:))
        opensPreviewAfterCapture = defaults.object(forKey: Key.opensPreviewAfterCapture) as? Bool ?? true
        playsSoundCuesDuringRecording = defaults.object(forKey: Key.playsSoundCuesDuringRecording) as? Bool ?? false
        shotDuration = (defaults.object(forKey: Key.shotDuration) as? Double).map(ShotDuration.init(snapping:)) ?? .standard
        countdown = (defaults.object(forKey: Key.countdown) as? Int).flatMap(CountdownOption.init(rawValue:)) ?? .standard
        frameGuidance = defaults.string(forKey: Key.frameGuidance).flatMap(FrameGuidance.init(rawValue:)) ?? .outline
        outlineColor = defaults.string(forKey: Key.outlineColor).flatMap(OutlineColor.init(rawValue:)) ?? .green
        outlineWidthPixels = (defaults.object(forKey: Key.outlineWidth) as? Int).map(OutlineStyle.drawableWidth)
            ?? OutlineStyle.defaultWidth
        outlineOpacity = (defaults.object(forKey: Key.outlineOpacity) as? Double).map {
            min(max($0, AppSettings.outlineOpacityRange.lowerBound), AppSettings.outlineOpacityRange.upperBound)
        } ?? 0.9
        formatSelections = defaults.data(forKey: Key.formatSelections)
            .flatMap { try? JSONDecoder().decode([String: FormatSelection].self, from: $0) } ?? [:]
    }

    /// The locale the interface uses: the chosen language with the phone's region settings.
    var interfaceLocale: Locale {
        (language ?? .preselected).locale()
    }
}
