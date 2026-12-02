#if DEBUG
import AVFoundation

/// DEBUG only. Appends one line per take to `Documents/take-log.txt`, so the agent can check
/// on a device that the file is as long as planned (Stage 3 exit criterion) without seeing
/// the screen. Pull with `xcrun devicectl device copy from` (DEVELOPMENT_LOG, Session 9).
nonisolated enum TakeLog {
    static func append(plan: ShotPlan, take: RecordedTake, cameraType: String, savedIdentifier: String?, frameGuide: String) async {
        let asset = AVURLAsset(url: take.url)
        let fileSeconds = (try? await asset.load(.duration))?.seconds ?? -1
        let audioTracks = (try? await asset.loadTracks(withMediaType: .audio))?.count ?? -1
        write("""
        take planned=\(plan.duration.seconds)s recorder=\(String(format: "%.3f", take.recordedSeconds))s \
        file=\(String(format: "%.3f", fileSeconds))s zoom=\(plan.startZoom)->\(plan.endZoom) \
        camera=\(cameraType) audioTracks=\(audioTracks) savedToPhotos=\(savedIdentifier != nil) frameGuide=\(frameGuide)
        """)
    }

    static func append(failure: Error, plan: ShotPlan) async {
        write("take FAILED planned=\(plan.duration.seconds)s error=\(failure)")
    }

    private static func write(_ line: String) {
        guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = folder.appending(path: "take-log.txt")
        let entry = "\(ISO8601DateFormatter().string(from: Date())) \(line)\n"
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(Data(entry.utf8))
            try? handle.close()
        } else {
            try? Data(entry.utf8).write(to: url)
        }
    }
}
#endif
