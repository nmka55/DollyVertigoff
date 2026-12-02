import Foundation
import Testing
@testable import DollyVertigoff

/// The unit follows the region; the unit name follows the interface language (D-023,
/// RI-12). Expected values were observed from Foundation's `.general` length usage on
/// 2026-12-02 (DEVELOPMENT_LOG, Session 6).
struct DistanceFormattingTests {
    @Test(arguments: [
        ("en_US", "6.6 ft"),
        ("en_GB", "6.6 ft"),
        ("en_AU", "2.0 m"),
        ("mn_MN", "2.0 м"),
        ("mn_US", "6.6 фут"),
    ])
    func twoMeters(localeIdentifier: String, expected: String) {
        #expect(DistanceFormatting.string(meters: 2, locale: Locale(identifier: localeIdentifier)) == expected)
    }
}
