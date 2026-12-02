import Foundation
import Observation

/// The app's own takes, remembered by their Photos local identifiers, newest first.
/// The gallery (Stage 5, D-044) reads them back from Photos (D-051). UserDefaults,
/// own app only (CA92.1).
@Observable
final class TakeLibrary {
    private static let key = "takeIdentifiers"
    @ObservationIgnored private let defaults: UserDefaults

    private(set) var identifiers: [String] {
        didSet { defaults.set(identifiers, forKey: Self.key) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        identifiers = defaults.stringArray(forKey: Self.key) ?? []
    }

    func add(_ identifier: String) {
        identifiers.insert(identifier, at: 0)
    }
}

/// Recorded files wait in the temporary folder until they are saved and previewed.
nonisolated enum TemporaryTakes {
    static func newURL() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "take-\(UUID().uuidString).mov")
    }

    static func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }

    /// Clears takes left behind by an earlier session (for example after a crash).
    static func removeLeftovers() {
        let folder = FileManager.default.temporaryDirectory
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
        for name in names where name.hasPrefix("take-") && name.hasSuffix(".mov") {
            try? FileManager.default.removeItem(at: folder.appending(path: name))
        }
    }
}
