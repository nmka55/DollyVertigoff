import Foundation

/// Formats a distance in the region's units, for the planned LiDAR distance (D-023, not built
/// yet). Foundation's `.general` length usage picks the unit (RESEARCH §6.10).
nonisolated enum DistanceFormatting {
    static func string(meters: Double, locale: Locale) -> String {
        Measurement(value: meters, unit: UnitLength.meters).formatted(
            .measurement(
                width: .abbreviated,
                usage: .general,
                numberFormatStyle: .number.precision(.fractionLength(1))
            )
            .locale(locale)
        )
    }
}
