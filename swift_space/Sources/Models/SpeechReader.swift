 import Foundation import Observation import AVFoundation /// Reads text aloud with the system voice (AVSpeechSynthesizer).

/// No backend or capability needed for in-app (foreground) playback.

@Observable

final class SpeechReader: NSObject, AVSpeechSynthesizerDelegate { static let shared = SpeechReader() /// The id of the item currently being read, or nil when idle.

private(set) var speakingId: String?

private let synthesizer = AVSpeechSynthesizer()

private var didConfigureSession = false

private override init() {

super.init()

synthesizer.delegate = self

}

func isSpeaking(_ id: String) -> Bool {

speakingId == id

}

43 / 316

swift_space/Sources/Models/SpeechReader.swift

/// Toggle playback for a given item. If the same item is playing, it stops; /// otherwise it stops anything playing and reads the new text.

func toggle(id: String, text: String) {

if speakingId == id {

stop()

} else {

speak(id: id, text: text)

}

}

func speak(id: String, text: String) {

let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines) guard !trimmed.isEmpty else { return } if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) } configureSessionIfNeeded() let utterance = AVSpeechUtterance(string: trimmed) utterance.rate = AVSpeechUtteranceDefaultSpeechRate utterance.pitchMultiplier = 1.0 utterance.postUtteranceDelay = 0.1 if let voice = AVSpeechSynthesisVoice(language: "en-US") { utterance.voice = voice } speakingId = id synthesizer.speak(utterance) } func stop() { if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) } speakingId = nil } private func configureSessionIfNeeded() { guard !didConfigureSession else { return } didConfigureSession = true // .playback so the voice is heard even when the ringer switch is on silent.

try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers]) try? AVAudioSession.sharedInstance().setActive(true) } // MARK: - AVSpeechSynthesizerDelegate func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { Task { @MainActor in self.speakingId = nil } } func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { Task { @MainActor in self.speakingId = nil } } } 