import Foundation

/// Countdown before recording: Off, 3 s (default), 5 s, 10 s (D-032, D-039).
nonisolated enum CountdownOption: Int, CaseIterable, Identifiable, Sendable {
    case off = 0
    case three = 3
    case five = 5
    case ten = 10

    static let standard: CountdownOption = .three

    var id: Int { rawValue }
    var seconds: Int { rawValue }
}
