import BackgroundTasks
import CoreMotion
import Flutter
import GoogleMaps
import UIKit
import UserNotifications
import WidgetKit
import os

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    StartupTrace.begin(from: launchOptions)
    if let key = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
       !key.isEmpty,
       !key.hasPrefix("$(") {
      GMSServices.provideAPIKey(key)
    }
    // Download progress and adhkar reminder notifications. The permission is
    // asked for when a download starts or a reminder is turned on, not here.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    // Registered before launching ends, as iOS requires.
    BackgroundReplan.register()
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    StartupTrace.mark("engine")
    let channel = FlutterMethodChannel(
      name: "net.mrecode.mre_quran/prayer_widget",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, callback in
      guard call.method == "update" else {
        callback(FlutterMethodNotImplemented)
        return
      }
      let values = call.arguments as? [String: Any]
      let defaults = UserDefaults(suiteName: "group.net.mrecode.mreQuran")
      if let values {
        defaults?.set(values, forKey: "prayerWidgetPayload")
      } else {
        defaults?.removeObject(forKey: "prayerWidgetPayload")
      }
      WidgetCenter.shared.reloadTimelines(ofKind: "NextPrayerWidget")
      WidgetCenter.shared.reloadTimelines(ofKind: "PrayerScheduleWidget")
      WidgetCenter.shared.reloadTimelines(ofKind: "PrayerCardWidget")
      callback(nil)
    }
    // iOS lets no app add a widget (the widgets page says how); it can only
    // tell whether one of the app's widgets is on the home screen.
    let hapticsChannel = FlutterMethodChannel(
      name: "net.mrecode.mre_quran/widget_haptics",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    hapticsChannel.setMethodCallHandler { call, callback in
      guard call.method == "setEnabled", let enabled = call.arguments as? Bool else {
        callback(FlutterMethodNotImplemented)
        return
      }
      let defaults = UserDefaults(suiteName: "group.net.mrecode.mreQuran")
      if (defaults?.object(forKey: "tasbihHaptics") as? Bool ?? true) != enabled {
        defaults?.set(enabled, forKey: "tasbihHaptics")
        WidgetCenter.shared.reloadTimelines(ofKind: "TasbihWidget")
      }
      callback(nil)
    }
    let homeWidgetsChannel = FlutterMethodChannel(
      name: "net.mrecode.mre_quran/home_widgets",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    homeWidgetsChannel.setMethodCallHandler { call, callback in
      switch call.method {
      case "canPin", "pin":
        callback(false)
      case "appearance":
        callback(UserDefaults(suiteName: "group.net.mrecode.mreQuran")?.string(forKey: "widgetAppearance") ?? "automatic")
      case "setAppearance":
        guard let style = call.arguments as? String, ["automatic", "navy", "green"].contains(style),
          let defaults = UserDefaults(suiteName: "group.net.mrecode.mreQuran") else {
          callback(false)
          return
        }
        defaults.set(style, forKey: "widgetAppearance")
        WidgetCenter.shared.reloadAllTimelines()
        callback(true)
      case "prayerScheduleOptions":
        let defaults = UserDefaults(suiteName: "group.net.mrecode.mreQuran")
        callback(defaults?.dictionary(forKey: "prayerScheduleOptions") ?? [
          "upcomingOnly": false, "showSunrise": true, "showDate": true,
          "showCountdown": true, "largeText": false,
        ])
      case "setPrayerScheduleOptions":
        let keys = ["upcomingOnly", "showSunrise", "showDate", "showCountdown", "largeText"]
        guard let options = call.arguments as? [String: Any],
          keys.allSatisfy({ options[$0] is Bool }),
          let defaults = UserDefaults(suiteName: "group.net.mrecode.mreQuran") else {
          callback(false)
          return
        }
        defaults.set(options, forKey: "prayerScheduleOptions")
        WidgetCenter.shared.reloadTimelines(ofKind: "PrayerScheduleWidget")
        callback(true)
      case "placed":
        WidgetCenter.shared.getCurrentConfigurations { result in
          let placed = (try? result.get())?.isEmpty == false
          DispatchQueue.main.async { callback(placed) }
        }
      default:
        callback(FlutterMethodNotImplemented)
      }
    }
    let adhkarWidgetChannel = FlutterMethodChannel(
      name: "net.mrecode.mre_quran/adhkar_widget",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    adhkarWidgetChannel.setMethodCallHandler { call, callback in
      guard call.method == "update" else {
        callback(FlutterMethodNotImplemented)
        return
      }
      let values = call.arguments as? [String: Any]
      let defaults = UserDefaults(suiteName: "group.net.mrecode.mreQuran")
      let previous = defaults?.dictionary(forKey: "adhkarWidgetPayload")
      if let values {
        defaults?.set(values, forKey: "adhkarWidgetPayload")
      } else {
        defaults?.removeObject(forKey: "adhkarWidgetPayload")
      }
      WidgetCenter.shared.reloadTimelines(ofKind: "SuggestedDhikrWidget")
      if (previous?["rtl"] as? Bool) != (values?["rtl"] as? Bool) ||
         (previous?["useArabicDigits"] as? Bool) != (values?["useArabicDigits"] as? Bool) {
        WidgetCenter.shared.reloadTimelines(ofKind: "TasbihWidget")
      }
      callback(nil)
    }
    // The Qibla compass (lib/features/prayer/data/compass_platform.dart).
    FlutterEventChannel(
      name: "net.mrecode.mre_quran/compass_field",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setStreamHandler(CompassFieldStream())
    FlutterEventChannel(
      name: "net.mrecode.mre_quran/screen_turns",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setStreamHandler(ScreenTurnsStream())
  }
}

/// Plans the prayer alerts again while the app is not opened: iOS keeps few
/// notifications (a week of prayer times at most), and someone who relies on
/// the adhan may never open the app again. iOS runs this background refresh
/// when it sees fit, often once a day or more for an app in use, rarely or
/// never for one the person swiped away or that Low Power Mode holds back;
/// the notice to open the app (`PrayerAlertPlan.renewId`) stays the last
/// safeguard.
///
/// It starts the app's Dart code without a screen, at `backgroundReplan` in
/// `lib/background_replan.dart` (the same code Android's re-plan runs), which
/// plans with the saved place and says when it is done.
enum BackgroundReplan {
  static let identifier = "net.mrecode.mreQuran.replan"
  private static let channel = "net.mrecode.mre_quran/background_replan"

  /// What iOS allows a refresh, about 30 seconds; the plan takes a few.
  private static let limit: TimeInterval = 25

  /// How long after a refresh, at the soonest, the next one is asked for.
  private static let every: TimeInterval = 6 * 60 * 60

  private static var engine: FlutterEngine?
  private static var task: BGTask?
  private static var background: NSObjectProtocol?

  /// Tells iOS what to run, and asks for the next run each time the app
  /// goes to the background.
  static func register() {
    BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
      run(task)
    }
    background = NotificationCenter.default.addObserver(
      forName: UIScene.didEnterBackgroundNotification, object: nil, queue: .main
    ) { _ in schedule() }
    schedule()
  }

  /// Asks iOS for the next run; a newer request replaces an older one.
  static func schedule() {
    let request = BGAppRefreshTaskRequest(identifier: identifier)
    request.earliestBeginDate = Date(timeIntervalSinceNow: every)
    do {
      try BGTaskScheduler.shared.submit(request)
    } catch {
      // Background refresh is off for the app, or in the simulator: the
      // alerts last until the app is opened.
    }
  }

  private static func run(_ task: BGTask) {
    finish(success: false)
    schedule()
    self.task = task
    task.expirationHandler = { DispatchQueue.main.async { finish(success: false) } }
    let engine = FlutterEngine(name: "background_replan", project: nil, allowHeadlessExecution: true)
    FlutterMethodChannel(name: channel, binaryMessenger: engine.binaryMessenger)
      .setMethodCallHandler { call, result in
        result(nil)
        if call.method == "done" { DispatchQueue.main.async { finish(success: true) } }
      }
    guard engine.run(
      withEntrypoint: "backgroundReplan",
      libraryURI: "package:mre_quran/background_replan.dart"
    ) else {
      finish(success: false)
      return
    }
    GeneratedPluginRegistrant.register(with: engine)
    self.engine = engine
    DispatchQueue.main.asyncAfter(deadline: .now() + limit) { [weak task] in
      if let task, self.task === task { finish(success: false) }
    }
  }

  private static func finish(success: Bool) {
    engine?.destroyContext()
    engine = nil
    task?.setTaskCompleted(success: success)
    task = nil
  }
}

/// The Earth's magnetic field for the Qibla compass, in µT on the device's
/// axes (x to its right edge, y to its top edge, z out of the screen), as
/// `[x, y, z]`.
///
/// `sensors_plus` reads the raw magnetometer (`CMMagnetometerData`), which
/// still holds the device's own magnetism: tens of degrees on the heading.
/// Core Motion's device motion takes that out (`CMCalibratedMagneticField`).
/// The frame counts from magnetic north on purpose: Dart adds the declination
/// at the saved place, and a true-north frame would add it twice. Nothing is
/// sent until the field is calibrated; meanwhile iOS shows its own prompt to
/// move the device. Reading it asks for no permission.
final class CompassFieldStream: NSObject, FlutterStreamHandler {
  private let motion = CMMotionManager()

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    let frame = CMAttitudeReferenceFrame.xMagneticNorthZVertical
    guard motion.isDeviceMotionAvailable,
      CMMotionManager.availableAttitudeReferenceFrames().contains(frame)
    else {
      // Sent down the stream, where the compass shows its "no compass" state:
      // an error returned from here would only reach Flutter's error log.
      events(FlutterError(code: "UNAVAILABLE", message: "No calibrated magnetometer", details: nil))
      return nil
    }
    // As often as sensors_plus's accelerometer, which gives the gravity.
    motion.deviceMotionUpdateInterval = 1.0 / 15.0
    motion.showsDeviceMovementDisplay = true
    motion.startDeviceMotionUpdates(using: frame, to: .main) { data, _ in
      guard let field = data?.magneticField, field.accuracy != .uncalibrated else { return }
      events([field.field.x, field.field.y, field.field.z])
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    motion.stopDeviceMotionUpdates()
    return nil
  }
}

/// How the app's screen is turned on the device, in quarter turns clockwise
/// from the device's top edge to the top of the screen as drawn: the current
/// turn when listened to, then each change.
///
/// The compass counts from the device's top edge and the dial is drawn up the
/// screen; on an iPad the screen turns with the device whatever the app asks.
/// Portrait is 0. Landscape right (the home button, or the bottom edge, on
/// the right) puts the device's top on the left as it is looked at, so the
/// top of the screen is the device's right edge, a quarter turn clockwise of
/// its top: 1. Upside down is 2, and landscape left 3.
final class ScreenTurnsStream: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var sent: Int?
  private var geometry: NSKeyValueObservation?
  private var rotation: NSObjectProtocol?

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
    else {
      events(FlutterError(code: "UNAVAILABLE", message: "No window scene", details: nil))
      return nil
    }
    sink = events
    sent = nil
    if #available(iOS 16.0, *) {
      // Observable, and changed for a half turn too, which leaves the size
      // as it was.
      geometry = scene.observe(\.effectiveGeometry, options: [.initial, .new]) { [weak self] scene, _ in
        self?.send(scene.effectiveGeometry.interfaceOrientation)
      }
    } else {
      send(scene.interfaceOrientation)
      UIDevice.current.beginGeneratingDeviceOrientationNotifications()
      rotation = NotificationCenter.default.addObserver(
        forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main
      ) { [weak self, weak scene] _ in
        // The screen turns after the device does: read it once now and
        // again once the turn is done.
        for delay in [0.0, 0.6] {
          DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if let scene { self?.send(scene.interfaceOrientation) }
          }
        }
      }
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    geometry?.invalidate()
    geometry = nil
    if let rotation {
      NotificationCenter.default.removeObserver(rotation)
      UIDevice.current.endGeneratingDeviceOrientationNotifications()
      self.rotation = nil
    }
    sink = nil
    return nil
  }

  private func send(_ orientation: UIInterfaceOrientation) {
    let turns: Int
    switch orientation {
    case .portrait: turns = 0
    case .landscapeRight: turns = 1
    case .portraitUpsideDown: turns = 2
    case .landscapeLeft: turns = 3
    default: return
    }
    guard turns != sent else { return }
    sent = turns
    sink?(turns)
  }
}

/// What Dart calls directly through the Objective-C runtime
/// (lib/features/startup/data/startup_trace.dart), with no platform channel.
@objc(MushafiStartupTrace)
final class StartupTraceBridge: NSObject {
  /// Notes [step] of the launch under way.
  @objc static func mark(_ step: String) { StartupTrace.mark(step) }

  /// The trace of an earlier launch that never showed its first frame, once.
  @objc static func takeStalled() -> String? { StartupTrace.takeStalled() }
}

/// Notes each step of a launch, from its start to Flutter's first frame on
/// screen, so a launch that stays on the launch screen can be told about
/// afterwards: what started it and the last step it reached. Each step goes
/// to the system log (category "startup") and is kept on the device until the
/// first frame is on screen; the next launch hands an unfinished one to Dart,
/// which reports it when it was a real stall (isLaunchStallWorthReporting in
/// lib/features/startup/domain/launch_stall.dart decides). Nothing personal is
/// kept: step names, milliseconds, whether it is a debug build, the launch
/// option names, and the iOS version.
enum StartupTrace {
  private static let currentKey = "startupTrace.current"
  private static let stalledKey = "startupTrace.stalled"
  private static let firstFrame = "dart:firstFrame"
  private static let log = Logger(subsystem: "net.mrecode.mreQuran", category: "startup")
  private static var begunAt = CACurrentMediaTime()
  private static var open = false
  private static var observers: [NSObjectProtocol] = []

  /// Starts the trace of a launch, keeping the last one if it never finished.
  static func begin(from options: [UIApplication.LaunchOptionsKey: Any]?) {
    let defaults = UserDefaults.standard
    if let previous = defaults.string(forKey: currentKey), !previous.contains(" \(firstFrame)@") {
      defaults.set(previous, forKey: stalledKey)
      log.warning("previous launch never showed its first frame: \(previous, privacy: .public)")
    }
    begunAt = CACurrentMediaTime()
    open = true
    let names = (options?.keys.map { $0.rawValue } ?? []).sorted().joined(separator: ",")
    // A debugger starts and ends a debug build, so Dart never reports its
    // launches.
    #if DEBUG
    let build = " debug"
    #else
    let build = ""
    #endif
    let line = "ios \(UIDevice.current.systemVersion)\(build) from \(names.isEmpty ? "icon" : names):"
    defaults.set(line, forKey: currentKey)
    log.info("\(line, privacy: .public)")
    let center = NotificationCenter.default
    for (name, step) in [
      (UIScene.didActivateNotification, "active"),
      (UIScene.willDeactivateNotification, "pause"),
      (UIScene.didEnterBackgroundNotification, "background"),
    ] {
      observers.append(center.addObserver(forName: name, object: nil, queue: .main) { _ in
        mark(step)
      })
    }
  }

  /// Notes [step] of the launch under way; nothing once it is on screen.
  static func mark(_ step: String) {
    guard open else { return }
    let at = Int((CACurrentMediaTime() - begunAt) * 1000)
    if step == firstFrame {
      open = false
      observers.forEach(NotificationCenter.default.removeObserver)
      observers.removeAll()
    }
    let defaults = UserDefaults.standard
    defaults.set("\(defaults.string(forKey: currentKey) ?? "") \(step)@\(at)", forKey: currentKey)
    log.info("\(step, privacy: .public) at \(at)ms")
  }

  /// The trace of an earlier launch that never showed its first frame, once;
  /// nil when none did. Dart tells whether it was a stall worth reporting.
  static func takeStalled() -> String? {
    let defaults = UserDefaults.standard
    guard let stalled = defaults.string(forKey: stalledKey) else { return nil }
    defaults.removeObject(forKey: stalledKey)
    return stalled
  }
}
