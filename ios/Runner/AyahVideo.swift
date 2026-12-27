import AVFoundation
import CoreImage
import Flutter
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

  struct Voice {
    let path: String
    let startMs: Double
    let endMs: Double
  }

  let size: CGSize
  let totalMs: Double
  let background: String
  let isImage: Bool
  let still: String
  let lines: [Line]
  let voices: [Voice]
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
      let totalMs = number("totalMs", map), let background = map["background"] as? String,
      let isImage = map["isImage"] as? Bool, let still = map["still"] as? String,
      let lines = map["lines"] as? [[String: Any]], let voices = map["voices"] as? [[String: Any]],
      let settleMs = number("settleMs", map), let outMs = number("outMs", map),
      let drop = number("drop", map), let fadeMs = number("fadeMs", map),
      let output = map["output"] as? String
    else { return nil }
    self.size = CGSize(width: width, height: height)
    self.totalMs = totalMs
    self.background = background
    self.isImage = isImage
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
    self.lines = lines.compactMap { line in
      guard let picture = line["picture"] as? String, let left = number("left", line),
        let top = number("top", line), let endMs = number("endMs", line),
        let data = (line["cells"] as? FlutterStandardTypedData)?.data
      else { return nil }
      // Five numbers a letter: its left, top, right and bottom in the picture, and its time.
      var numbers = [Double](repeating: 0, count: data.count / MemoryLayout<Double>.size)
      _ = numbers.withUnsafeMutableBytes { data.copyBytes(to: $0) }
      let cells = stride(from: 0, to: numbers.count - 4, by: 5).map { i in
        Cell(
          rect: CGRect(
            x: numbers[i], y: numbers[i + 1], width: numbers[i + 2] - numbers[i],
            height: numbers[i + 3] - numbers[i + 1]),
          atMs: numbers[i + 4])
      }
      return Line(picture: picture, left: left, top: top, endMs: endMs, cells: cells, lastMs: cells.map(\.atMs).max() ?? 0)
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
  // Frames may be asked for on more than one queue.
  private let lock = NSLock()

  init(_ video: AyahVideo) {
    self.video = video
    still = UIImage(contentsOfFile: video.still)?.cgImage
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
      case "isSupported":
        result(true)
      case "export":
        guard let map = call.arguments as? [String: Any], let video = AyahVideo(map) else {
          return result(FlutterError(code: "failed", message: "arguments", details: nil))
        }
        self.closeLoop()
        self.export(video, result)
      case "cancel":
        self.session?.cancelExport()
        result(nil)
      case "openLoop":
        self.openLoop(call.arguments as? String ?? "", result)
      case "closeLoop":
        self.closeLoop()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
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

    // The background goes round until the recitation ends.
    let film = video.isImage ? clockFilm : URL(fileURLWithPath: video.background)
    guard let film, let source = AVURLAsset(url: film).tracks(withMediaType: .video).first,
      let shown = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw failure }
    let round = source.timeRange
    guard round.duration > .zero else { throw failure }
    shown.preferredTransform = source.preferredTransform
    var at = CMTime.zero
    while at < total {
      let length = CMTimeMinimum(round.duration, total - at)
      try shown.insertTimeRange(CMTimeRange(start: round.start, duration: length), of: source, at: at)
      at = at + length
    }

    // Two tracks in turn would let voices overlap; one keeps them in order.
    guard
      let heard = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw failure }
    at = .zero
    for voice in video.voices {
      let asset = AVURLAsset(
        url: URL(fileURLWithPath: voice.path), options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
      guard let track = asset.tracks(withMediaType: .audio).first else { throw failure }
      let wanted = CMTimeRange(start: time(voice.startMs), end: time(voice.endMs))
      let range = wanted.intersection(track.timeRange)
      if range.duration > .zero { try heard.insertTimeRange(range, of: track, at: at) }
      // By what was asked, so the words after it stay on time.
      at = at + wanted.duration
    }

    // The sounds of nature go round under them; one that cannot be read is left out.
    var levels = [AVMutableAudioMixInputParameters]()
    for sound in video.sounds {
      guard let track = AVURLAsset(
        url: URL(fileURLWithPath: sound.path), options: [AVURLAssetPreferPreciseDurationAndTimingKey: true]
      ).tracks(withMediaType: .audio).first, track.timeRange.duration > .zero,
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
    let mix = levels.isEmpty ? nil : AVMutableAudioMix()
    mix?.inputParameters = levels

    let overlay = AyahOverlay(video)
    let frame = CGRect(origin: .zero, size: video.size)
    let picture = video.isImage
      ? CIImage(contentsOf: URL(fileURLWithPath: video.background), options: [.applyOrientationProperty: true])
        .map { filling(frame, with: $0) } : nil
    if video.isImage && picture == nil { throw failure }
    let layout = AVMutableVideoComposition(asset: composition) { request in
      let behind = picture ?? filling(frame, with: request.sourceImage)
      let now = request.compositionTime.seconds * 1000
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
    session.timeRange = CMTimeRange(start: .zero, duration: total)
    return session
  }

  /// `image` as large as fills `frame`, from its middle.
  private static func filling(_ frame: CGRect, with image: CIImage) -> CIImage {
    let extent = image.extent
    let scale = max(frame.width / extent.width, frame.height / extent.height)
    let moved = image.transformed(by: CGAffineTransform(translationX: -extent.midX, y: -extent.midY))
      .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
      .transformed(by: CGAffineTransform(translationX: frame.midX, y: frame.midY))
    return moved.cropped(to: frame)
  }

  private func openLoop(_ path: String, _ result: @escaping FlutterResult) {
    closeLoop()
    guard let textures, let loop = LoopTexture(path: path, textures: textures) else {
      return result(FlutterError(code: "failed", message: "loop", details: nil))
    }
    self.loop = loop
    result(["texture": loop.id, "width": loop.size.width, "height": loop.size.height])
  }

  private func closeLoop() {
    loop?.close()
    loop = nil
  }
}

/// A film that plays into a Flutter texture without an end or a sound.
private final class LoopTexture: NSObject, FlutterTexture {
  private(set) var id: Int64 = 0
  let size: CGSize

  private let player: AVQueuePlayer
  private let looper: AVPlayerLooper
  private let textures: FlutterTextureRegistry
  private let format: [String: Any] = [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferMetalCompatibilityKey as String: true,
  ]
  private var outputs: [ObjectIdentifier: AVPlayerItemVideoOutput] = [:]
  private var link: CADisplayLink?
  private var frame: CVPixelBuffer?
  private let lock = NSLock()

  init?(path: String, textures: FlutterTextureRegistry) {
    let asset = AVURLAsset(url: URL(fileURLWithPath: path))
    guard let track = asset.tracks(withMediaType: .video).first else { return nil }
    let drawn = track.naturalSize.applying(track.preferredTransform)
    size = CGSize(width: abs(drawn.width), height: abs(drawn.height))
    self.textures = textures
    let item = AVPlayerItem(asset: asset)
    // Upright, as the phone that filmed it held it.
    item.videoComposition = AVVideoComposition(propertiesOf: asset)
    player = AVQueuePlayer()
    player.isMuted = true
    looper = AVPlayerLooper(player: player, templateItem: item)
    super.init()
    id = textures.register(self)
    let link = CADisplayLink(target: Weak(self), selector: #selector(Weak.tick))
    link.add(to: .main, forMode: .common)
    self.link = link
    player.play()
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
    looper.disableLooping()
    player.pause()
    textures.unregisterTexture(id)
  }
}
