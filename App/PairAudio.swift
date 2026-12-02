import AVFoundation
import SwiftUI

@MainActor
final class PairAudio: NSObject, ObservableObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    @Published private(set) var recording = false
    @Published private(set) var playing = false
    @Published private(set) var requesting = false
    @Published private(set) var draft: Data?
    @Published var error: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var generation = UUID()
    private let session = AVAudioSession.sharedInstance()

    func record() async {
        guard !recording, !requesting else { return }
        requesting = true
        let current = UUID()
        generation = current
        defer { requesting = false }
        guard await AVAudioApplication.requestRecordPermission() else {
            error = "Разреши доступ к микрофону в настройках iPhone."
            return
        }
        guard generation == current && !Task.isCancelled else { return }
        stopPlayback()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".m4a")
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let recorder = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 24_000,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 48_000
            ])
            recorder.delegate = self
            guard recorder.record(forDuration: 120) else { throw CocoaError(.fileWriteUnknown) }
            self.recorder = recorder
            recording = true
        } catch {
            try? FileManager.default.removeItem(at: url)
            releaseSession()
            self.error = "Не удалось начать запись."
        }
    }

    func stopRecording() {
        guard let recorder else { return }
        recorder.stop()
        finish(recorder.url, success: true)
    }

    func play(_ data: Data) {
        guard !recording else { return }
        stopPlayback()
        do {
            try session.setCategory(.playback)
            try session.setActive(true)
            let player = try AVAudioPlayer(data: data, fileTypeHint: AVFileType.m4a.rawValue)
            player.delegate = self
            guard player.play() else { throw CocoaError(.fileReadCorruptFile) }
            self.player = player
            playing = true
        } catch {
            releaseSession()
            self.error = "Не удалось воспроизвести запись."
        }
    }

    func cancel() {
        generation = UUID()
        // Отмена: запись выбрасываем, а не превращаем в черновик (stopRecording сохранил бы её).
        if let recorder {
            recorder.delegate = nil
            recorder.stop()
            self.recorder = nil
            recording = false
            try? FileManager.default.removeItem(at: recorder.url)
            releaseSession()
        }
        stopPlayback()
    }

    func clear() { draft = nil }

    private func finish(_ url: URL, success: Bool) {
        guard recorder?.url == url else { return }
        recorder = nil
        recording = false
        defer {
            try? FileManager.default.removeItem(at: url)
            releaseSession()
        }
        guard success, let data = try? Data(contentsOf: url), data.count <= PairSpace.maxBytes,
              let preview = try? AVAudioPlayer(data: data), preview.duration >= 0.2 else {
            error = "Запись не сохранилась. Попробуй ещё раз."
            return
        }
        draft = data
    }

    private func stopPlayback() {
        guard let player else { return }
        player.stop()
        self.player = nil
        playing = false
        releaseSession()
    }

    private func releaseSession() {
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
    }

    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        let url = recorder.url
        Task { @MainActor [weak self] in self?.finish(url, success: flag) }
    }

    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        let url = recorder.url
        Task { @MainActor [weak self] in self?.finish(url, success: false) }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let identity = ObjectIdentifier(player)
        Task { @MainActor [weak self] in
            guard let self, let active = self.player, ObjectIdentifier(active) == identity else { return }
            self.stopPlayback()
        }
    }
}
