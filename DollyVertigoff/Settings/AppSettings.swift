import Foundation
import Observation

/// User preferences, persisted in UserDefaults that only this app reads and writes
/// (privacy manifest reason CA92.1, D-018).
@Observable
final class AppSettings {
    private enum Key {
        static let opensPreviewAfterCapture = "opensPreviewAfterCapture"
        static let playsSoundCuesDuringRecording = "playsSoundCuesDuringRecording"
        static let shotDuration = "shotDurationSeconds"
        static let countdown = "countdownSeconds"
        static let formatSelections = "formatSelections"
        static let frameGuidance = "frameGuidance"
        static let introCompleted = "introCompleted"
        static let permissionsStepCompleted = "permissionsStepCompleted"
        static let lensChoice = "lensChoice"
        static let lensSwitching = "lensSwitching"
        static let stabilizationChoice = "stabilizationChoice"
    }

    @ObservationIgnored private let defaults: UserDefaults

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

    /// The guide over the camera picture (D-080, D-145): Rule of Thirds by default; the
    /// first-frame guides only count while stabilization is off (`FrameGuidance.effective`).
    var frameGuidance: FrameGuidance {
        didSet { defaults.set(frameGuidance.rawValue, forKey: Key.frameGuidance) }
    }

    /// The first-launch intro pages were seen or skipped (D-120).
    var introCompleted: Bool {
        didSet { defaults.set(introCompleted, forKey: Key.introCompleted) }
    }

    /// The permissions page was shown and answered (D-120).
    var permissionsStepCompleted: Bool {
        didSet { defaults.set(permissionsStepCompleted, forKey: Key.permissionsStepCompleted) }
    }

    /// The back lens: Auto (the camera picks) or one lens alone (D-129). Only offered on
    /// phones with more than one back lens.
    var lensChoice: LensChoice {
        didSet { defaults.set(lensChoice.rawValue, forKey: Key.lensChoice) }
    }

    /// With the lens on Auto: switch lenses during a take, or stay on one (D-129).
    var lensSwitching: LensSwitching {
        didSet { defaults.set(lensSwitching.rawValue, forKey: Key.lensSwitching) }
    }

    /// The stabilization picked in the controls panel; nil means the strongest the format
    /// supports (D-146). Kept across camera flips and relaunches (S-05).
    var stabilizationChoice: StabilizationOption? {
        didSet { defaults.set(stabilizationChoice?.rawValue, forKey: Key.stabilizationChoice) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        opensPreviewAfterCapture = defaults.object(forKey: Key.opensPreviewAfterCapture) as? Bool ?? true
        playsSoundCuesDuringRecording = defaults.object(forKey: Key.playsSoundCuesDuringRecording) as? Bool ?? false
        shotDuration = (defaults.object(forKey: Key.shotDuration) as? Double).map(ShotDuration.init(snapping:)) ?? .standard
        countdown = (defaults.object(forKey: Key.countdown) as? Int).flatMap(CountdownOption.init(rawValue:)) ?? .standard
        frameGuidance = defaults.string(forKey: Key.frameGuidance).flatMap(FrameGuidance.init(rawValue:)) ?? .standard
        introCompleted = defaults.bool(forKey: Key.introCompleted)
        permissionsStepCompleted = defaults.bool(forKey: Key.permissionsStepCompleted)
        stabilizationChoice = (defaults.object(forKey: Key.stabilizationChoice) as? Int).flatMap(StabilizationOption.init(rawValue:))
        lensChoice = defaults.string(forKey: Key.lensChoice).flatMap(LensChoice.init(rawValue:)) ?? .auto
        lensSwitching = defaults.string(forKey: Key.lensSwitching).flatMap(LensSwitching.init(rawValue:)) ?? .auto
        formatSelections = defaults.data(forKey: Key.formatSelections)
            .flatMap { try? JSONDecoder().decode([String: FormatSelection].self, from: $0) } ?? [:]
    }
}
