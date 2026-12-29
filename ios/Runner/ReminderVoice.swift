import AVFoundation
import Flutter
import UIKit
import UniformTypeIdentifiers

/// The reminders' own sounds (`ReminderVoices` in Dart): words read out by the
/// phone's speech, or a file the person picks, written into `Library/Sounds`,
/// where a notification finds them by name. iOS plays no notification sound
/// longer than 30 seconds, so each is cut at 29.5.
final class ReminderVoiceChannel: NSObject, UIDocumentPickerDelegate {
  static let shared = ReminderVoiceChannel()

  /// What tells these sounds from the adhan's in the same folder.
  private static let prefix = "voice_"
  private static let seconds = 29.5

  private var speech: AVSpeechSynthesizer?
  private var speaking: FlutterResult?
  private var picking: FlutterResult?
  private var player: AVAudioPlayer?

  func register(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "net.mrecode.mre_quran/reminder_voice", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        self?.answer(call, result)
      }
  }

  private func answer(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      result(true)
    case "speak":
      let arguments = call.arguments as? [String: Any]
      speak(arguments?["text"] as? String ?? "", result)
    case "pick":
      pick(result)
    case "play":
      play(call.arguments as? String ?? "", result)
    case "stop":
      stop()
      result(nil)
    case "exists":
      let url = Self.file(call.arguments as? String ?? "")
      result(url.map { FileManager.default.fileExists(atPath: $0.path) } ?? false)
    case "keepOnly":
      keepOnly(Set(call.arguments as? [String] ?? []))
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func speak(_ text: String, _ result: @escaping FlutterResult) {
    guard speaking == nil else {
      result(FlutterError(code: "busy", message: "Already reading", details: nil))
      return
    }
    let arabic =
      AVSpeechSynthesisVoice(language: "ar-SA")
      ?? AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix("ar") }
    guard let voice = arabic, let url = Self.newFile() else {
      result(FlutterError(code: "no_voice", message: "No Arabic voice", details: nil))
      return
    }
    let utterance = AVSpeechUtterance(string: text)
    utterance.voice = voice
    speaking = result
    let synthesizer = AVSpeechSynthesizer()
    speech = synthesizer
    var writer: AVAudioFile?
    var written: AVAudioFramePosition = 0
    var failed = false
    synthesizer.write(utterance) { [weak self] buffer in
      guard let sound = buffer as? AVAudioPCMBuffer else { return }
      if sound.frameLength == 0 {
        // The end: the file is whole once its writer is let go.
        writer = nil
        let made = failed || written == 0 ? nil : url
        DispatchQueue.main.async { self?.spoke(made) }
        return
      }
      let room = AVAudioFramePosition(Self.seconds * sound.format.sampleRate) - written
      guard room > 0 else { return }
      if AVAudioFramePosition(sound.frameLength) > room { sound.frameLength = AVAudioFrameCount(room) }
      do {
        if writer == nil { writer = try Self.writer(url, like: sound.format) }
        try writer?.write(from: sound)
        written += AVAudioFramePosition(sound.frameLength)
      } catch {
        failed = true
      }
    }
  }

  private func spoke(_ url: URL?) {
    guard let result = speaking else { return }
    speaking = nil
    if let url {
      result(url.lastPathComponent)
    } else {
      result(FlutterError(code: "failed", message: "Not read", details: nil))
    }
  }

  private func pick(_ result: @escaping FlutterResult) {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    guard picking == nil, let screen = top else {
      result(nil)
      return
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio], asCopy: true)
    picker.delegate = self
    picking = result
    screen.present(picker, animated: true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    picking?(nil)
    picking = nil
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let result = picking else { return }
    picking = nil
    guard let source = urls.first else {
      result(nil)
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let made = Self.cut(source)
      DispatchQueue.main.async {
        if let made {
          result([
            "sound": made.lastPathComponent,
            "name": source.deletingPathExtension().lastPathComponent,
          ])
        } else {
          result(FlutterError(code: "unplayable", message: "Not a sound", details: nil))
        }
      }
    }
  }

  /// The opening of [source] as a notification sound; nil when it is no sound.
  private static func cut(_ source: URL) -> URL? {
    guard let url = newFile() else { return nil }
    do {
      let input = try AVAudioFile(forReading: source)
      let format = input.processingFormat
      let output = try writer(url, like: format)
      var left = AVAudioFramePosition(seconds * format.sampleRate)
      guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 32_768) else { return nil }
      while left > 0, input.framePosition < input.length {
        try input.read(into: buffer, frameCount: AVAudioFrameCount(min(left, 32_768)))
        if buffer.frameLength == 0 { break }
        try output.write(from: buffer)
        left -= AVAudioFramePosition(buffer.frameLength)
      }
      return url
    } catch {
      try? FileManager.default.removeItem(at: url)
      return nil
    }
  }

  /// A 16-bit sound file at [url] taking buffers of [format].
  private static func writer(_ url: URL, like format: AVAudioFormat) throws -> AVAudioFile {
    try AVAudioFile(
      forWriting: url,
      settings: [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: format.sampleRate,
        AVNumberOfChannelsKey: format.channelCount,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
      ],
      commonFormat: format.commonFormat,
      interleaved: format.isInterleaved)
  }

  private func play(_ sound: String, _ result: @escaping FlutterResult) {
    stop()
    guard let url = Self.file(sound), let made = try? AVAudioPlayer(contentsOf: url) else {
      result(FlutterError(code: "unplayable", message: "Not heard", details: nil))
      return
    }
    // Heard with the silent switch on, as the recitation is.
    try? AVAudioSession.sharedInstance().setCategory(.playback)
    try? AVAudioSession.sharedInstance().setActive(true)
    player = made
    made.play()
    result(nil)
  }

  private func stop() {
    player?.stop()
    player = nil
  }

  private func keepOnly(_ sounds: Set<String>) {
    stop()
    guard let folder = Self.folder(),
      let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path)
    else { return }
    for name in names where name.hasPrefix(Self.prefix) && !sounds.contains(name) {
      try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
    }
  }

  private static func folder() -> URL? {
    FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
      .appendingPathComponent("Sounds")
  }

  /// The file of [sound], which is its name alone.
  private static func file(_ sound: String) -> URL? {
    sound.hasPrefix(prefix) ? folder()?.appendingPathComponent(sound) : nil
  }

  private static func newFile() -> URL? {
    guard let folder = Self.folder() else { return nil }
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder.appendingPathComponent("\(prefix)\(UUID().uuidString).caf")
  }
}
