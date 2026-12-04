/// What a take does at each moment (D-127, D-136). Everything follows `sinceStart`, the seconds
/// since recording was asked to start: a frame captured then is at that time in the file, even
/// with a stabilization delay. So the take stops when its time is up, not on the recorder's
/// clock, which runs late.
nonisolated struct TakeTimeline: Sendable {
    let duration: Double

    enum Step: Equatable, Sendable {
        /// Zoom along the profile at this many seconds.
        case zoom(elapsed: Double)
        /// The take's time is up: land on the end zoom and stop.
        case stop
    }

    func step(sinceStart: Double) -> Step {
        sinceStart >= duration ? .stop : .zoom(elapsed: max(sinceStart, 0))
    }

    /// The take's time is over and the recorder is writing its last frames; a stop tap then
    /// changes nothing (M-02).
    func isFinishing(sinceStart: Double) -> Bool {
        sinceStart >= duration
    }

    /// The seconds the draining bars show: they start at once and stop at the duration.
    func shownElapsed(sinceStart: Double) -> Double {
        min(max(sinceStart, 0), duration)
    }
}
