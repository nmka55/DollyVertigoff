import Foundation
import Testing
@testable import DollyVertigoff

/// The unit follows the region (D-023, RI-12). Expected values were observed from
/// Foundation's `.general` length usage.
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
