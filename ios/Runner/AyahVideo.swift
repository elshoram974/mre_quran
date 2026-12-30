import AVFoundation
import CoreImage
import Flutter
import Photos
import UIKit

/// All an ayah video is made of, as Dart sends it (`VideoExporter.export`).
private struct AyahVideo {
  /// One letter of a line: its place in the line's picture, and when it starts to come down.
  struct Cell {
    let rect: CGRect
    let atMs: Double
  }

  /// One line of the ayah as Flutter drew it, shown until `endMs`.
  struct Line {
    let picture: String
    let left: Double
    let top: Double
    let endMs: Double
    let cells: [Cell]
    /// When the last letter starts to come down.
    let lastMs: Double
  }

  /// What is around the picture or film behind the ayahs, as Dart shows it (`VideoFramed`): with `whole`, all of it
  /// over itself out of focus; else as much as fills a smaller frame, over itself out of focus or over `colour`.
  struct Border {
    let whole: Bool
    let colour: CIColor?
    let inner: CGFloat
    let corner: CGFloat
    let blur: CGFloat
    let dim: CGFloat
  }

  /// What is behind for a while: a picture, or a film from `startMs` to `endMs`, where 0 is its end.
  struct Scene {
    let path: String
    let isImage: Bool
    let startMs: Double
    let endMs: Double
    let view: View
    /// How fast a film goes; 1 for a picture.
    let speed: Double
  }

  /// The colours changed (`VideoFilter.matrix`): three rows of red, green, blue and what is added.
  let filter: [Double]?

  /// What the films' own sound is multiplied by; 0 for none.
  let filmGain: Double

  /// Which part of a picture or film is seen (`VideoView`): `zoom` times as large, leaning from the left or the top
  /// (-1) to the right or the bottom (1) of what does not fit.
  struct View {
    var zoom: CGFloat = 1
    var x: CGFloat = 0
    var y: CGFloat = 0
  }

  /// The numbers Dart sent as a list of doubles.
  private static func doubles(_ data: Data) -> [Double] {
    var numbers = [Double](repeating: 0, count: data.count / MemoryLayout<Double>.size)
    numbers.withUnsafeMutableBytes { (to: UnsafeMutableRawBufferPointer) -> Void in
      _ = data.copyBytes(to: to)
    }
    return numbers
  }

  /// A picture or a colour laid over the video for a while: under the words, or `above` them. It comes and goes by
  /// the same numbers as Dart's `LayerTime.lookAt`.
  struct Layer {
    let picture: String?
    let colour: UInt32?
    let startMs: Double
    let endMs: Double
    let inMs: Double
    let outMs: Double
    let move: String
    let above: Bool
  }

  struct Voice {
    let path: String
    let startMs: Double
    let endMs: Double
  }

  let size: CGSize
  let totalMs: Double
  let scenes: [Scene]
  let border: Border?
  let still: String
  let lines: [Line]
  let voices: [Voice]
  let layers: [Layer]
  /// The sounds of nature under the voices.
  let sounds: [(path: String, gain: Double)]
  let soundFadeMs: Double
  let settleMs: Double
  let outMs: Double
  let drop: Double
  let fadeMs: Double
  let output: String

  init?(_ map: [String: Any]) {
    func number(_ key: String, _ from: [String: Any]) -> Double? { (from[key] as? NSNumber)?.doubleValue }
    guard let width = number("width", map), let height = number("height", map),
      let totalMs = number("totalMs", map), let scenes = map["scenes"] as? [[String: Any]],
      let still = map["still"] as? String,
      let lines = map["lines"] as? [[String: Any]], let voices = map["voices"] as? [[String: Any]],
      let settleMs = number("settleMs", map), let outMs = number("outMs", map),
      let drop = number("drop", map), let fadeMs = number("fadeMs", map),
      let output = map["output"] as? String
    else { return nil }
    self.size = CGSize(width: width, height: height)
    self.totalMs = totalMs
    let border = map["border"] as? String ?? "none"
    let colour = (map["borderColour"] as? NSNumber)?.uint32Value
    func part(_ shift: UInt32) -> CGFloat { CGFloat((colour ?? 0) >> shift & 0xFF) / 255 }
    self.border = border == "none"
      ? nil
      : Border(
        whole: border == "whole", colour: colour == nil ? nil : CIColor(red: part(16), green: part(8), blue: part(0)),
        inner: CGFloat(number("inner", map) ?? 1), corner: CGFloat(number("corner", map) ?? 0),
        blur: CGFloat(number("blur", map) ?? 0), dim: CGFloat(number("dim", map) ?? 0))
    self.scenes = scenes.compactMap { scene in
      guard let path = scene["path"] as? String, let isImage = scene["isImage"] as? Bool,
        let startMs = number("startMs", scene), let endMs = number("endMs", scene)
      else { return nil }
      let view = View(
        zoom: CGFloat(number("zoom", scene) ?? 1), x: CGFloat(number("x", scene) ?? 0),
        y: CGFloat(number("y", scene) ?? 0))
      return Scene(
        path: path, isImage: isImage, startMs: startMs, endMs: endMs, view: view,
        speed: number("speed", scene) ?? 1)
    }
    self.filter = (map["filter"] as? FlutterStandardTypedData).map { AyahVideo.doubles($0.data) }
    self.filmGain = number("filmGain", map) ?? 0
    self.still = still
    self.settleMs = settleMs
    self.outMs = outMs
    self.drop = drop
    self.fadeMs = fadeMs
    self.output = output
    self.sounds = (map["sounds"] as? [[String: Any]] ?? []).compactMap { sound in
      guard let path = sound["path"] as? String, let gain = number("gain", sound) else { return nil }
      return (path: path, gain: gain)
    }
    self.soundFadeMs = number("soundFadeMs", map) ?? 0
    self.lines = lines.compactMap { line -> Line? in
      guard let picture = line["picture"] as? String, let left = number("left", line),
        let top = number("top", line), let endMs = number("endMs", line),
        let data = (line["cells"] as? FlutterStandardTypedData)?.data
      else { return nil }
      // Five numbers a letter: its left, top, right and bottom in the picture, and its time.
      let numbers = AyahVideo.doubles(data)
      let cells: [Cell] = stride(from: 0, to: numbers.count - 4, by: 5).map { (i: Int) -> Cell in
        return Cell(
          rect: CGRect(
            x: numbers[i], y: numbers[i + 1], width: numbers[i + 2] - numbers[i],
            height: numbers[i + 3] - numbers[i + 1]),
          atMs: numbers[i + 4])
      }
      return Line(picture: picture, left: left, top: top, endMs: endMs, cells: cells, lastMs: cells.map(\.atMs).max() ?? 0)
    }
    self.layers = (map["layers"] as? [[String: Any]] ?? []).compactMap { layer in
      guard let startMs = number("startMs", layer), let endMs = number("endMs", layer),
        let move = layer["move"] as? String, let above = layer["above"] as? Bool
      else { return nil }
      return Layer(
        picture: layer["picture"] as? String, colour: (layer["colour"] as? NSNumber)?.uint32Value,
        startMs: startMs, endMs: endMs, inMs: number("inMs", layer) ?? 0, outMs: number("outMs", layer) ?? 0,
        move: move, above: above)
    }
    self.voices = voices.compactMap { voice in
      guard let path = voice["path"] as? String, let startMs = number("startMs", voice),
        let endMs = number("endMs", voice)
      else { return nil }
      return Voice(path: path, startMs: startMs, endMs: endMs)
    }
  }
}

/// Draws what lies over the background at each frame.
private final class AyahOverlay {
  private let video: AyahVideo
  private let still: CGImage?
  private var letters: [Int: (whole: CGImage?, each: [CGImage?])] = [:]
  private var laid: [String: CGImage] = [:]
  // Frames may be asked for on more than one queue.
  private let lock = NSLock()

  init(_ video: AyahVideo) {
    self.video = video
    still = UIImage(contentsOfFile: video.still)?.cgImage
  }

  private func lay(_ context: CGContext, at now: Double, above: Bool, used: inout Set<String>) {
    let size = video.size
    for layer in video.layers where layer.above == above && now >= layer.startMs && now < layer.endMs {
      let came = layer.inMs <= 0 ? 1 : min(1, (now - layer.startMs) / layer.inMs)
      let left = layer.outMs <= 0 ? 0 : max(0, 1 - (layer.endMs - now) / layer.outMs)
      let gone = left * left * (3 - 2 * left)
      let alpha = CGFloat(layer.move == "slide" ? came : came * (1 - gone))
      let whole = CGRect(origin: .zero, size: size)
      if let colour = layer.colour {
        func part(_ shift: UInt32) -> CGFloat { CGFloat(colour >> shift & 0xFF) / 255 }
        context.setAlpha(1)
        context.setFillColor(red: part(16), green: part(8), blue: part(0), alpha: alpha)
        context.fill(whole)
        continue
      }
      guard let path = layer.picture else { continue }
      used.insert(path)
      if laid[path] == nil { laid[path] = UIImage(contentsOfFile: path)?.cgImage }
      guard let picture = laid[path] else { continue }
      var to = whole
      if layer.move == "slide" {
        to = to.offsetBy(dx: CGFloat(-gone) * size.width, dy: 0)
      } else if layer.move == "zoom" {
        let grown = CGFloat(0.125 * gone)
        to = to.insetBy(dx: -grown * size.width, dy: -grown * size.height)
      }
      context.setAlpha(alpha)
      context.draw(picture, in: to)
    }
  }

  /// The overlay at `now` milliseconds, clear where the background shows.
  func image(at now: Double) -> CIImage? {
    lock.lock()
    defer { lock.unlock() }
    let size = video.size
    guard
      let context = CGContext(
        data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
    else { return nil }
    // Core Graphics counts up from the bottom; what Dart sends counts down from the top.
    func place(_ rect: CGRect) -> CGRect {
      CGRect(x: rect.minX, y: size.height - rect.maxY, width: rect.width, height: rect.height)
    }
    var used = Set<String>()
    lay(context, at: now, above: false, used: &used)
    context.setAlpha(1)
    if let still { context.draw(still, in: CGRect(origin: .zero, size: size)) }
    for (index, line) in video.lines.enumerated() {
      if now >= line.endMs {
        letters[index] = nil
        continue
      }
      guard let first = line.cells.first, now >= first.atMs else { continue }
      let pictures: (whole: CGImage?, each: [CGImage?])
      if let made = letters[index] {
        pictures = made
      } else {
        let picture = UIImage(contentsOfFile: line.picture)?.cgImage
        pictures = (picture, line.cells.map { picture?.cropping(to: $0.rect) })
        letters[index] = pictures
      }
      let fade = min((line.endMs - now) / video.outMs, 1)
      // All in place: drawn as one, with what reaches past the letters.
      if now >= line.lastMs + video.settleMs {
        guard let whole = pictures.whole else { continue }
        context.setAlpha(CGFloat(fade))
        context.draw(
          whole,
          in: place(CGRect(x: line.left, y: line.top, width: Double(whole.width), height: Double(whole.height))))
        continue
      }
      for (cell, picture) in zip(line.cells, pictures.each) {
        let k = min(max((now - cell.atMs) / video.settleMs, 0), 1)
        guard k > 0, let picture else { continue }
        let eased = 1 - pow(1 - k, 3)
        context.setAlpha(CGFloat(eased * fade))
        context.draw(
          picture,
          in: place(
            CGRect(
              x: cell.rect.minX + line.left, y: cell.rect.minY + line.top - video.drop * (1 - eased),
              width: CGFloat(picture.width), height: CGFloat(picture.height))))
      }
    }
    lay(context, at: now, above: true, used: &used)
    // Only what is on the screen is held in memory.
    laid = laid.filter { used.contains($0.key) }
    let edge = max(min(now, video.totalMs - now), 0)
    if edge < video.fadeMs {
      context.setAlpha(1)
      context.setFillColor(red: 0, green: 0, blue: 0, alpha: CGFloat(1 - edge / video.fadeMs))
      context.fill(CGRect(origin: .zero, size: size))
    }
    return context.makeImage().map { CIImage(cgImage: $0) }
  }
}

/// Makes the ayah videos (D-271) and plays the background behind their preview, silent and round and round.
final class AyahVideoChannel: NSObject {
  static let shared = AyahVideoChannel()

  private var channel: FlutterMethodChannel?
  private weak var textures: FlutterTextureRegistry?
  private var session: AVAssetExportSession?
  private var ticker: Timer?
  private var loop: LoopTexture?

  func register(_ messenger: FlutterBinaryMessenger, textures: FlutterTextureRegistry) {
    self.textures = textures
    let channel = FlutterMethodChannel(name: "net.mrecode.mre_quran/ayah_video", binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else { return result(nil) }
      switch call.method {
      case "hasSpeeds":
        result(true)
      case "isSupported":
        result(true)
      case "export":
        guard let map = call.arguments as? [String: Any], let video = AyahVideo(map) else {
          return result(FlutterError(code: "failed", message: "arguments", details: nil))
        }
        self.closeLoop()
        self.export(video, result)
      case "exportAudio":
        let map = call.arguments as? [String: Any] ?? [:]
        self.exportAudio(
          map["voices"] as? [[String: Any]] ?? [], to: map["output"] as? String ?? "", result)
      case "cancel":
        self.session?.cancelExport()
        result(nil)
      case "openLoop":
        self.openLoop(call.arguments as? [String: Any] ?? [:], result)
      case "filmLength":
        Self.read(result) { FilmReader.length(call.arguments as? String ?? "") }
      case "filmFrame":
        let film = call.arguments as? [String: Any] ?? [:]
        Self.read(result) {
          FilmReader.frame(
            film["path"] as? String ?? "", at: (film["ms"] as? NSNumber)?.doubleValue ?? 0,
            side: (film["side"] as? NSNumber)?.intValue)
            .map { FlutterStandardTypedData(bytes: $0) }
        }
      case "closeLoop":
        self.closeLoop((call.arguments as? NSNumber)?.int64Value)
        result(nil)
      case "videoState":
        result(self.loop?.state)
      case "playVideo":
        self.loop?.play(call.arguments as? Bool ?? false)
        result(nil)
      case "seekVideo":
        self.loop?.seek(Self.time((call.arguments as? NSNumber)?.doubleValue ?? 0))
        result(nil)
      case "saveToPhone":
        let film = call.arguments as? [String: Any] ?? [:]
        Self.save(film["path"] as? String ?? "", result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Gives what `from` reads, off the main thread.
  private static func read(_ result: @escaping FlutterResult, _ from: @escaping () -> Any?) {
    DispatchQueue.global(qos: .userInitiated).async {
      let read = from()
      DispatchQueue.main.async { result(read) }
    }
  }

  /// The first track of [type] in the file at [url]. A track does not keep its asset alive, and a composition
  /// cannot read the track of one that is gone, so the asset is held in [held] until the composing is done.
  private static func track(
    _ url: URL, _ type: AVMediaType, holding held: inout [AVURLAsset]
  ) -> AVAssetTrack? {
    let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    held.append(asset)
    return asset.tracks(withMediaType: type).first
  }

  private static func time(_ ms: Double) -> CMTime { CMTime(value: CMTimeValue(ms.rounded()), timescale: 1000) }

  private func export(_ video: AyahVideo, _ result: @escaping FlutterResult) {
    session?.cancelExport()
    // The assets are read here, which waits on the disk.
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        let session = try Self.session(for: video)
        DispatchQueue.main.async { self.run(session, result) }
      } catch {
        let code = (error as NSError).code
        DispatchQueue.main.async {
          result(FlutterError(code: "failed", message: "compose \(code)", details: nil))
        }
      }
    }
  }

  /// Writes what `voices` say, one after another, as sound alone.
  private func exportAudio(_ voices: [[String: Any]], to output: String, _ result: @escaping FlutterResult) {
    session?.cancelExport()
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        let composition = AVMutableComposition()
        guard
          let heard = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
          let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetAppleM4A)
        else { throw NSError(domain: "AyahVideo", code: 2) }
        var held: [AVURLAsset] = []
        defer { withExtendedLifetime(held) {} }
        var at = CMTime.zero
        for voice in voices {
          guard let path = voice["path"] as? String, let start = (voice["startMs"] as? NSNumber)?.doubleValue,
            let end = (voice["endMs"] as? NSNumber)?.doubleValue,
            let track = Self.track(URL(fileURLWithPath: path), .audio, holding: &held)
          else { throw NSError(domain: "AyahVideo", code: 3) }
          let range = CMTimeRange(start: Self.time(start), end: Self.time(end)).intersection(track.timeRange)
          if range.duration > .zero {
            try heard.insertTimeRange(range, of: track, at: at)
            at = at + range.duration
          }
        }
        try? FileManager.default.removeItem(atPath: output)
        session.outputURL = URL(fileURLWithPath: output)
        session.outputFileType = .m4a
        DispatchQueue.main.async { self.run(session, result) }
      } catch {
        let code = (error as NSError).code
        DispatchQueue.main.async {
          result(FlutterError(code: "failed", message: "compose \(code)", details: nil))
        }
      }
    }
  }

  private func run(_ session: AVAssetExportSession, _ result: @escaping FlutterResult) {
    self.session = session
    ticker?.invalidate()
    ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
      self?.channel?.invokeMethod("progress", arguments: Int(session.progress * 100))
    }
    session.exportAsynchronously {
      DispatchQueue.main.async {
        if self.session === session {
          self.session = nil
          self.ticker?.invalidate()
          self.ticker = nil
        }
        switch session.status {
        case .completed:
          result(nil)
        case .cancelled:
          result(FlutterError(code: "cancelled", message: nil, details: nil))
        default:
          let code = (session.error as NSError?)?.code ?? 0
          result(FlutterError(code: "failed", message: "export \(code)", details: nil))
        }
      }
    }
  }

  /// The film a picture of the person's own is laid over: its frames only keep the time.
  private static var clockFilm: URL? {
    let asset = FlutterDartProject.lookupKey(forAsset: "assets/ayah_video/loops/clouds.mp4")
    return Bundle.main.path(forResource: asset, ofType: nil).map { URL(fileURLWithPath: $0) }
  }

  private static func session(for video: AyahVideo) throws -> AVAssetExportSession {
    let failure = NSError(domain: "AyahVideo", code: 1)
    let composition = AVMutableComposition()
    let total = time(video.totalMs)
    var held: [AVURLAsset] = []
    defer { withExtendedLifetime(held) {} }

    // What is behind goes round, one after the other, until the recitation ends. All on one track: a picture
    // takes its time on it with the frames of a film that is never seen.
    guard !video.scenes.isEmpty,
      let shown = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw failure }
    let films: [(source: AVAssetTrack, range: CMTimeRange)] = try video.scenes.map { scene in
      let clip = scene.isImage ? clockFilm : URL(fileURLWithPath: scene.path)
      guard let file = clip, let source = track(file, .video, holding: &held) else { throw failure }
      let wanted = scene.isImage
        ? CMTimeRange(start: .zero, duration: time(scene.endMs - scene.startMs))
        : scene.endMs > 0 ? CMTimeRange(start: time(scene.startMs), end: time(scene.endMs)) : source.timeRange
      let range = scene.isImage ? wanted : wanted.intersection(source.timeRange)
      guard range.duration > .zero, source.timeRange.duration > .zero else { throw failure }
      return (source, range)
    }
    var turns: [(range: CMTimeRange, scene: Int, turn: CGAffineTransform)] = []
    var at = CMTime.zero
    var next = 0
    while at < total {
      let index = next % films.count
      let film = films[index]
      // A film gone faster is over sooner, and a slower one later.
      let speed = video.scenes[index].isImage ? 1 : video.scenes[index].speed
      let lasts = speed == 1 ? film.range.duration : time(film.range.duration.seconds * 1000 / speed)
      let length = CMTimeMinimum(lasts, total - at)
      var filled = CMTime.zero
      if speed != 1 {
        let taken = CMTimeMinimum(time(length.seconds * 1000 * speed), film.range.duration)
        try shown.insertTimeRange(CMTimeRange(start: film.range.start, duration: taken), of: film.source, at: at)
        shown.scaleTimeRange(CMTimeRange(start: at, duration: taken), toDuration: length)
        filled = length
      }
      while filled < length {
        // A picture's time may be longer than the film that keeps it.
        let start = video.scenes[index].isImage ? film.source.timeRange.start : film.range.start + filled
        let most = video.scenes[index].isImage ? film.source.timeRange.duration : length - filled
        let piece = CMTimeMinimum(most, length - filled)
        try shown.insertTimeRange(CMTimeRange(start: start, duration: piece), of: film.source, at: at + filled)
        filled = filled + piece
      }
      turns.append((CMTimeRange(start: at, duration: length), index, film.source.preferredTransform))
      at = at + length
      next += 1
    }

    // Two tracks in turn would let voices overlap; one keeps them in order.
    guard
      let heard = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw failure }
    at = .zero
    for voice in video.voices {
      guard let track = track(URL(fileURLWithPath: voice.path), .audio, holding: &held) else { throw failure }
      let wanted = CMTimeRange(start: time(voice.startMs), end: time(voice.endMs))
      let range = wanted.intersection(track.timeRange)
      if range.duration > .zero { try heard.insertTimeRange(range, of: track, at: at) }
      // By what was asked, so the words after it stay on time.
      at = at + wanted.duration
    }

    // The sounds of nature go round under them; one that cannot be read is left out.
    var levels = [AVMutableAudioMixInputParameters]()
    for sound in video.sounds {
      guard let track = track(URL(fileURLWithPath: sound.path), .audio, holding: &held),
        track.timeRange.duration > .zero,
        let under = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
      else { continue }
      at = .zero
      while at < total {
        let length = CMTimeMinimum(track.timeRange.duration, total - at)
        try under.insertTimeRange(CMTimeRange(start: track.timeRange.start, duration: length), of: track, at: at)
        at = at + length
      }
      let level = AVMutableAudioMixInputParameters(track: under)
      let gain = Float(sound.gain)
      let fade = CMTimeMinimum(time(video.soundFadeMs), CMTimeMultiplyByRatio(total, multiplier: 1, divisor: 2))
      level.setVolumeRamp(fromStartVolume: 0, toEndVolume: gain, timeRange: CMTimeRange(start: .zero, duration: fade))
      level.setVolumeRamp(
        fromStartVolume: gain, toEndVolume: 0, timeRange: CMTimeRange(start: total - fade, duration: fade))
      levels.append(level)
    }
    // The films' own sound, where each is shown; pictures and silent films leave it quiet.
    if video.filmGain > 0,
      let own = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
      var any = false
      for turn in turns where !video.scenes[turn.scene].isImage {
        let file = URL(fileURLWithPath: video.scenes[turn.scene].path)
        guard let track = track(file, .audio, holding: &held) else { continue }
        let speed = video.scenes[turn.scene].speed
        let taken = speed == 1 ? turn.range.duration : time(turn.range.duration.seconds * 1000 * speed)
        let wanted = CMTimeRange(start: films[turn.scene].range.start, duration: taken)
        let range = wanted.intersection(track.timeRange)
        guard range.duration > .zero else { continue }
        try own.insertTimeRange(range, of: track, at: turn.range.start)
        if speed != 1 {
          own.scaleTimeRange(
            CMTimeRange(start: turn.range.start, duration: range.duration),
            toDuration: time(range.duration.seconds * 1000 / speed))
        }
        any = true
      }
      if any {
        let level = AVMutableAudioMixInputParameters(track: own)
        let gain = Float(video.filmGain)
        let fade = CMTimeMinimum(time(video.soundFadeMs), CMTimeMultiplyByRatio(total, multiplier: 1, divisor: 2))
        level.setVolumeRamp(fromStartVolume: 0, toEndVolume: gain, timeRange: CMTimeRange(start: .zero, duration: fade))
        level.setVolumeRamp(
          fromStartVolume: gain, toEndVolume: 0, timeRange: CMTimeRange(start: total - fade, duration: fade))
        levels.append(level)
      } else {
        composition.removeTrack(own)
      }
    }
    let mix = levels.isEmpty ? nil : AVMutableAudioMix()
    mix?.inputParameters = levels

    let overlay = AyahOverlay(video)
    let frame = CGRect(origin: .zero, size: video.size)
    let pictures: [Int: CIImage] = Dictionary(
      uniqueKeysWithValues: try video.scenes.enumerated().filter { $0.element.isImage }.map { index, scene in
        guard let image = CIImage(contentsOf: URL(fileURLWithPath: scene.path), options: [.applyOrientationProperty: true])
        else { throw failure }
        return (index, framed(frame, coloured(image, video.filter), video.border, scene.view))
      })
    let layout = AVMutableVideoComposition(asset: composition) { request in
      let seconds = request.compositionTime
      let turn = turns.first { $0.range.containsTime(seconds) } ?? turns[turns.count - 1]
      let behind = pictures[turn.scene] ?? framed(
        frame, coloured(upright(request.sourceImage, turn.turn), video.filter), video.border,
        video.scenes[turn.scene].view)
      let now = seconds.seconds * 1000
      let whole = overlay.image(at: now)?.composited(over: behind) ?? behind
      request.finish(with: whole.cropped(to: frame), context: nil)
    }
    layout.renderSize = video.size
    layout.frameDuration = CMTime(value: 1, timescale: 30)
    // A film shot in HDR is brought to what every phone shows.
    layout.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
    layout.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
    layout.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2

    guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality)
    else { throw failure }
    let output = URL(fileURLWithPath: video.output)
    try? FileManager.default.removeItem(at: output)
    session.outputURL = output
    session.outputFileType = .mp4
    session.shouldOptimizeForNetworkUse = true
    session.videoComposition = layout
    session.audioMix = mix
    session.audioTimePitchAlgorithm = .spectral
    session.timeRange = CMTimeRange(start: .zero, duration: total)
    return session
  }

  /// A film's frame as the phone that filmed it held it. The track is given no turn of its own, as its films may
  /// each be held another way.
  private static func upright(_ image: CIImage, _ turn: CGAffineTransform) -> CIImage {
    // `turn` counts down from the top; Core Image counts up from the bottom.
    let flip = CGAffineTransform(scaleX: 1, y: -1)
    return image.transformed(by: flip.concatenating(turn).concatenating(flip))
  }

  /// `image` with its colours changed by `filter`, on the colours as they are stored: Core Image works on light.
  private static func coloured(_ image: CIImage, _ filter: [Double]?) -> CIImage {
    guard let rows = filter, rows.count == 12 else { return image }
    func row(_ at: Int) -> CIVector {
      CIVector(x: CGFloat(rows[at * 4]), y: CGFloat(rows[at * 4 + 1]), z: CGFloat(rows[at * 4 + 2]), w: 0)
    }
    return image.applyingFilter("CILinearToSRGBToneCurve")
      .applyingFilter(
        "CIColorMatrix",
        parameters: [
          "inputRVector": row(0), "inputGVector": row(1), "inputBVector": row(2),
          "inputBiasVector": CIVector(x: CGFloat(rows[3]), y: CGFloat(rows[7]), z: CGFloat(rows[11]), w: 0),
        ])
      .applyingFilter("CIColorClamp")
      .applyingFilter("CISRGBToneCurveToLinear")
  }

  /// `image` in a video as large as `frame`, with `border` around it.
  private static func framed(
    _ frame: CGRect, _ image: CIImage, _ border: AyahVideo.Border?, _ view: AyahVideo.View
  ) -> CIImage {
    guard let border else { return filling(frame, with: image, view) }
    let short = min(frame.width, frame.height)
    let around: CIImage
    if let colour = border.colour {
      around = CIImage(color: colour).cropped(to: frame)
    } else {
      let dim = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: border.dim)).cropped(to: frame)
      around = dim.composited(
        over: filling(frame, with: image).clampedToExtent()
          .applyingGaussianBlur(sigma: Double(border.blur * short / 2)).cropped(to: frame))
    }
    if border.whole {
      return placed(frame, image, view, whole: true).composited(over: around).cropped(to: frame)
    }
    let room = frame.insetBy(dx: frame.width * (1 - border.inner) / 2, dy: frame.height * (1 - border.inner) / 2)
    let rounded = CIFilter(
      name: "CIRoundedRectangleGenerator",
      parameters: [
        "inputExtent": CIVector(cgRect: room), "inputRadius": border.corner * short,
        "inputColor": CIColor(red: 1, green: 1, blue: 1),
      ])?.outputImage
    let inside = filling(room, with: image, view)
    guard let corners = rounded else { return inside.composited(over: around) }
    return inside.applyingFilter(
      "CIBlendWithMask", parameters: ["inputBackgroundImage": around, "inputMaskImage": corners]
    ).cropped(to: frame)
  }

  /// `image` as large as fills `frame`, `view` of it seen.
  private static func filling(
    _ frame: CGRect, with image: CIImage, _ view: AyahVideo.View = AyahVideo.View()
  ) -> CIImage {
    return placed(frame, image, view, whole: false).cropped(to: frame)
  }

  /// `image` where `view` puts it in `room`, filling it or, `whole`, all of it in it.
  private static func placed(_ room: CGRect, _ image: CIImage, _ view: AyahVideo.View, whole: Bool) -> CIImage {
    let extent = image.extent
    let across = room.width / extent.width
    let down = room.height / extent.height
    let scale = (whole ? min(across, down) : max(across, down)) * view.zoom
    // Core Image counts up from the bottom.
    let middle = CGPoint(
      x: room.midX + view.x * (room.width - extent.width * scale) / 2,
      y: room.midY - view.y * (room.height - extent.height * scale) / 2)
    return image.transformed(by: CGAffineTransform(translationX: -extent.midX, y: -extent.midY))
      .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
      .transformed(by: CGAffineTransform(translationX: middle.x, y: middle.y))
  }

  /// Puts the video at `path` in the photo library, asking only to add to it.
  private static func save(_ path: String, _ result: @escaping FlutterResult) {
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        return DispatchQueue.main.async { result(FlutterError(code: "failed", message: "denied", details: nil)) }
      }
      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: URL(fileURLWithPath: path))
      }) { saved, _ in
        DispatchQueue.main.async {
          result(saved ? true : FlutterError(code: "failed", message: "save", details: nil))
        }
      }
    }
  }

  private func openLoop(_ film: [String: Any], _ result: @escaping FlutterResult) {
    closeLoop()
    let start = (film["startMs"] as? NSNumber)?.doubleValue ?? 0
    let end = (film["endMs"] as? NSNumber)?.doubleValue ?? 0
    let part = end > 0 ? CMTimeRange(start: Self.time(start), end: Self.time(end)) : CMTimeRange.invalid
    let path = film["path"] as? String ?? ""
    let address = path.hasPrefix("https:") ? URL(string: path) : URL(fileURLWithPath: path)
    let sound = film["sound"] as? Bool ?? false
    if sound {
      // Heard with the silent switch on, as the recitation is.
      try? AVAudioSession.sharedInstance().setCategory(.playback)
      try? AVAudioSession.sharedInstance().setActive(true)
    }
    guard let textures, let url = address,
      let loop = LoopTexture(
        url: url, part: part, sound: sound, repeats: film["loop"] as? Bool ?? true,
        speed: (film["speed"] as? NSNumber)?.floatValue ?? 1, textures: textures)
    else {
      return result(FlutterError(code: "failed", message: "loop", details: nil))
    }
    self.loop = loop
    result(["texture": loop.id, "width": loop.size.width, "height": loop.size.height])
  }

  /// Closes the player of `texture`, or whichever is open when it is nil: a screen never closes another's.
  private func closeLoop(_ texture: Int64? = nil) {
    if let texture, loop?.id != texture { return }
    loop?.close()
    loop = nil
  }
}

/// Reads a film of the person's own.
private enum FilmReader {
  /// How long the film at `path` is, in milliseconds; nil when it holds no picture the phone can read.
  static func length(_ path: String) -> Int? {
    let asset = AVURLAsset(url: URL(fileURLWithPath: path))
    guard !asset.tracks(withMediaType: .video).isEmpty, asset.duration.seconds.isFinite else { return nil }
    return Int(asset.duration.seconds * 1000)
  }

  /// The film at `path` as it is at `ms`, a JPEG no larger than a tile needs; with `side`, that large and of that
  /// very moment.
  static func frame(_ path: String, at ms: Double, side: Int?) -> Data? {
    let reader = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: path)))
    reader.appliesPreferredTrackTransform = true
    let longest = side ?? 480
    reader.maximumSize = CGSize(width: longest, height: longest)
    if side != nil {
      reader.requestedTimeToleranceBefore = .zero
      reader.requestedTimeToleranceAfter = .zero
    }
    let time = CMTime(value: CMTimeValue(ms.rounded()), timescale: 1000)
    guard let image = try? reader.copyCGImage(at: time, actualTime: nil) else { return nil }
    return UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
  }
}

/// A film that plays into a Flutter texture.
private final class LoopTexture: NSObject, FlutterTexture {
  private(set) var id: Int64 = 0
  let size: CGSize

  private let player: AVQueuePlayer
  private var looper: AVPlayerLooper?
  private var ended = false
  private let speed: Float
  private var over: NSObjectProtocol?
  private let textures: FlutterTextureRegistry
  private let format: [String: Any] = [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferMetalCompatibilityKey as String: true,
  ]
  private var outputs: [ObjectIdentifier: AVPlayerItemVideoOutput] = [:]
  private var link: CADisplayLink?
  private var frame: CVPixelBuffer?
  private let lock = NSLock()

  init?(url: URL, part: CMTimeRange, sound: Bool, repeats: Bool, speed: Float, textures: FlutterTextureRegistry) {
    self.speed = speed
    let asset = AVURLAsset(url: url)
    guard let track = asset.tracks(withMediaType: .video).first else { return nil }
    let drawn = track.naturalSize.applying(track.preferredTransform)
    size = CGSize(width: abs(drawn.width), height: abs(drawn.height))
    self.textures = textures
    let item = AVPlayerItem(asset: asset)
    // Upright, as the phone that filmed it held it.
    item.videoComposition = AVVideoComposition(propertiesOf: asset)
    player = AVQueuePlayer()
    player.isMuted = !sound
    if repeats {
      looper = AVPlayerLooper(player: player, templateItem: item, timeRange: part)
    } else {
      player.actionAtItemEnd = .pause
      player.insert(item, after: nil)
    }
    super.init()
    if !repeats {
      over = NotificationCenter.default.addObserver(
        forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main
      ) { [weak self] _ in self?.ended = true }
    }
    id = textures.register(self)
    let link = CADisplayLink(target: Weak(self), selector: #selector(Weak.tick))
    link.add(to: .main, forMode: .common)
    self.link = link
    player.playImmediately(atRate: speed)
  }

  var state: [String: Any] {
    let now = player.currentTime().seconds
    let total = player.currentItem?.duration.seconds ?? 0
    return [
      "ms": now.isFinite ? Int(now * 1000) : 0,
      "total": total.isFinite ? Int(total * 1000) : 0,
      "playing": !ended && player.timeControlStatus != .paused,
      "ended": ended,
    ]
  }

  func play(_ playing: Bool) {
    if playing && ended { seek(.zero) }
    if playing { player.playImmediately(atRate: speed) } else { player.pause() }
  }

  func seek(_ time: CMTime) {
    ended = false
    player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
  }

  /// A display link holds its target; this lets the texture go all the same.
  private final class Weak: NSObject {
    weak var texture: LoopTexture?
    init(_ texture: LoopTexture) { self.texture = texture }
    @objc func tick() { texture?.tick() }
  }

  private func tick() {
    guard let item = player.currentItem else { return }
    let key = ObjectIdentifier(item)
    let output: AVPlayerItemVideoOutput
    if let made = outputs[key] {
      output = made
    } else {
      output = AVPlayerItemVideoOutput(pixelBufferAttributes: format)
      item.add(output)
      outputs[key] = output
    }
    let time = output.itemTime(forHostTime: CACurrentMediaTime())
    guard output.hasNewPixelBuffer(forItemTime: time),
      let next = output.copyPixelBuffer(forItemTime: time, itemTimeForDisplay: nil)
    else { return }
    lock.lock()
    frame = next
    lock.unlock()
    textures.textureFrameAvailable(id)
  }

  func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
    lock.lock()
    defer { lock.unlock() }
    return frame.map { Unmanaged.passRetained($0) }
  }

  func close() {
    link?.invalidate()
    link = nil
    looper?.disableLooping()
    if let over { NotificationCenter.default.removeObserver(over) }
    player.pause()
    textures.unregisterTexture(id)
  }
}
