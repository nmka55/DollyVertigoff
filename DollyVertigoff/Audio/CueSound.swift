import AVFAudio
import Foundation

/// Beeps for the countdown, and during a take when the Settings switch is on (D-038), from a
/// tone generated in code. An actor, because `play()` starts the audio hardware synchronously
/// (AVAudioPlayer.h), which must not block the main thread.
actor CueSound {
    private var tick: AVAudioPlayer?
    private var go: AVAudioPlayer?

    func playTick() {
        if tick == nil { tick = try? AVAudioPlayer(data: Self.wav(frequency: 880, duration: 0.08)) }
        play(tick)
    }

    func playGo() {
        if go == nil { go = try? AVAudioPlayer(data: Self.wav(frequency: 1320, duration: 0.18)) }
        play(go)
    }

    private func play(_ player: AVAudioPlayer?) {
        // With the microphone on, audio plays through the earpiece by default; use the speaker.
        let session = AVAudioSession.sharedInstance()
        if session.category == .playAndRecord {
            try? session.overrideOutputAudioPort(.speaker)
        }
        player?.currentTime = 0
        player?.play()
    }

    /// A mono 16-bit PCM WAV file holding a sine tone with short fades (no clicks).
    nonisolated static func wav(frequency: Double, duration: Double, sampleRate: Int = 44_100) -> Data {
        let count = Int(Double(sampleRate) * duration)
        let fade = max(1, sampleRate / 200)  // 5 ms
        var samples = Data(capacity: count * 2)
        for i in 0..<count {
            let envelope = min(1, Double(min(i, count - 1 - i)) / Double(fade))
            let value = sin(2 * .pi * frequency * Double(i) / Double(sampleRate)) * envelope * 0.6
            var sample = Int16(value * Double(Int16.max)).littleEndian
            withUnsafeBytes(of: &sample) { samples.append(contentsOf: $0) }
        }
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { data.append(contentsOf: $0) }
        }
        data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + samples.count))
        data.append(contentsOf: Array("WAVE".utf8))
        data.append(contentsOf: Array("fmt ".utf8)); append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(sampleRate)); append(UInt32(sampleRate * 2)); append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: Array("data".utf8)); append(UInt32(samples.count))
        data.append(samples)
        return data
    }
}
