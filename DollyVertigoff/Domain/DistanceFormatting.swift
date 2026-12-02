import Foundation

/// Formats the LiDAR distance shown above the capture button (D-023). The unit comes from
/// the locale's region (for example feet for the US, meters for metric regions), and the
/// unit name follows the interface language. The choice is Foundation's `.general` length
/// usage, not ours (RESEARCH §6.10).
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
