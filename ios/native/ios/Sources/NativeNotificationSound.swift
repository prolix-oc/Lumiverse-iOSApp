import AVFoundation

/// A one-shot sound effect. Owns a player only while a completion ping is playing.
final class NativeNotificationSound: NSObject, AVAudioPlayerDelegate {
    private static let maxBytes = 2 * 1024 * 1024
    private var player: AVAudioPlayer?

    func play(_ encoded: String, recording: Bool) -> Bool {
        stop()
        // Dictation owns the app's audio session while its microphone is open.
        if recording { return true }
        guard encoded.utf8.count <= (Self.maxBytes + 2) / 3 * 4,
              let data = Data(base64Encoded: encoded), !data.isEmpty, data.count <= Self.maxBytes,
              let next = try? AVAudioPlayer(data: data) else { return false }

        let session = AVAudioSession.sharedInstance()
        if session.category == .soloAmbient || session.category == .record {
            // Respect the silent switch and mix with other apps' audio. Speech
            // can leave the inactive session configured for recording.
            try? session.setCategory(.ambient)
        }
        next.delegate = self
        next.volume = 0.5
        guard next.play() else { return false }
        player = next
        return true
    }

    func stop() {
        player?.delegate = nil
        player?.stop()
        player = nil
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if self.player === player { stop() }
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        if self.player === player { stop() }
    }
}
