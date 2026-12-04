import Foundation

/// Countdown before recording: 3 s (default), 5 s or 10 s (D-039, D-131). A saved Off from an
/// older version reads as the default.
nonisolated enum CountdownOption: Int, CaseIterable, Identifiable, Sendable {
    case three = 3
    case five = 5
    case ten = 10

    static let standard: CountdownOption = .three

    var id: Int { rawValue }
    var seconds: Int { rawValue }
}
