import ActivityKit
import AlarmKit
import CryptoKit
import AudioToolbox
import AVFoundation
import BackgroundTasks
import CoreMotion
import Flutter
import GoogleMaps
import SwiftUI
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
    if let key = Self.mapsKey {
      GMSServices.provideAPIKey(key)
    }
    // Download progress and adhkar reminder notifications. The permission is
    // asked for when a download starts or a reminder is turned on, not here.
    UNUserNotificationCenter.current().delegate = InAppAdhan.proxy(
      forwardingTo: self as UNUserNotificationCenterDelegate)
    // Registered before launching ends, as iOS requires.
    BackgroundReplan.register()
    PrayerCountdownActivities.observe()
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    return result
  }

  /// The Maps key of the build (`assets/config/google_maps.local.json`, bundled
  /// with the app); nil when the file or the key is missing.
  private static let mapsKey: String? = {
    let asset = FlutterDartProject.lookupKey(forAsset: "assets/config/google_maps.local.json")
    guard let path = Bundle.main.path(forResource: asset, ofType: nil),
          let data = FileManager.default.contents(atPath: path),
          let config = try? JSONSerialization.jsonObject(with: data) as? [String: String],
          let key = config["iosApiKey"], !key.isEmpty else { return nil }
    return key
  }()

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    StartupTrace.mark("engine")
    CountSounds.shared.register(engineBridge.applicationRegistrar.messenger())
    AyahVideoChannel.shared.register(
      engineBridge.applicationRegistrar.messenger(), textures: engineBridge.applicationRegistrar.textures())
    ReminderVoiceChannel.shared.register(engineBridge.applicationRegistrar.messenger())
    // What a request to Google's Places API carries (D-142).
    let mapsChannel = FlutterMethodChannel(
      name: "net.mrecode.mre_quran/maps",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    mapsChannel.setMethodCallHandler { call, callback in
      guard call.method == "placesAccess" else {
        callback(FlutterMethodNotImplemented)
        return
      }
      callback([
        "key": AppDelegate.mapsKey ?? "",
        "bundle": Bundle.main.bundleIdentifier ?? "",
      ])
    }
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
    PrayerAlarmClock.register(messenger: engineBridge.applicationRegistrar.messenger(), withScreen: true)
    PrayerCountdownActivities.register(messenger: engineBridge.applicationRegistrar.messenger())
    PushTaps.register(messenger: engineBridge.applicationRegistrar.messenger())
    InAppAdhan.register(messenger: engineBridge.applicationRegistrar.messenger())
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

/// The whole adhan on iPhone (D-182). A notification plays at most 30 seconds
/// of its sound, so the app plays the adhan itself: when the adhan's
/// notification arrives while the app is open (here), and when it is tapped
/// (Dart, through the notifications plugin).
///
/// The notification's payload says it is the adhan's (`ReminderPayload.adhanNotice`
/// in Dart, same prefix). Before iOS shows it with the app open, Dart is asked
/// whether it will play the adhan; if it will, the notification shows its
/// banner without its sound so the two never play over each other. If Dart
/// does not answer in a moment, or says no, it shows as it was planned.
enum InAppAdhan {
  private static let prefix = "adhan-notice:"
  private static let answerLimit: TimeInterval = 2
  private static var channel: FlutterMethodChannel?
  private static var held: NotificationProxy?

  /// The channel the Dart code answers on (`adhan_notice_channel.dart`).
  static func register(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "net.mrecode.mre_quran/adhan_ios", binaryMessenger: messenger)
  }

  /// The delegate of the notification center: it hears of an arrival first,
  /// and passes every notification and every tap on to [next] (the app
  /// delegate, which hands them to the notifications plugin).
  static func proxy(forwardingTo next: UNUserNotificationCenterDelegate) -> UNUserNotificationCenterDelegate {
    let proxy = NotificationProxy(next: next)
    held = proxy
    return proxy
  }

  /// Asks Dart whether the app plays the adhan for [notification]. Calls
  /// [done] once, with the answer, on the main thread. False for any other
  /// notification, with no answer, or with no.
  fileprivate static func playedInApp(_ notification: UNNotification, done: @escaping (Bool) -> Void) {
    guard let payload = notification.request.content.userInfo["payload"] as? String,
      payload.hasPrefix(prefix), let channel
    else {
      done(false)
      return
    }
    var answered = false
    let finish = { (played: Bool) in
      guard !answered else { return }
      answered = true
      done(played)
    }
    channel.invokeMethod("arrived", arguments: payload) { result in
      DispatchQueue.main.async { finish((result as? Bool) == true) }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + answerLimit) { finish(false) }
  }
}

/// The route of a tapped push (docs/PUSH.md), for Dart (`apple_push_platform.dart`).
/// A tap that starts the app is kept until Dart asks for it.
enum PushTaps {
  private static var channel: FlutterMethodChannel?
  private static var held: String?
  private static var listening = false

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "net.mrecode.mre_quran/push", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "takeTap" else {
        result(FlutterMethodNotImplemented)
        return
      }
      listening = true
      result(held)
      held = nil
    }
    self.channel = channel
    listening = false
  }

  fileprivate static func tapped(_ response: UNNotificationResponse) {
    guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
      let route = response.notification.request.content.userInfo["route"] as? String
    else { return }
    if listening, let channel {
      channel.invokeMethod("tapped", arguments: route)
    } else {
      held = route
    }
  }
}

/// See [InAppAdhan.proxy].
///
/// It says it is the app's life-cycle provider so that firebase_messaging leaves
/// it the notification center: a plugin that took it would forward to this proxy,
/// which forwards to the plugins again, without end.
private final class NotificationProxy: NSObject, FlutterAppLifeCycleProvider {
  private let next: UNUserNotificationCenterDelegate

  init(next: UNUserNotificationCenterDelegate) { self.next = next }

  func add(_ delegate: FlutterApplicationLifeCycleDelegate) {
    (next as? FlutterAppLifeCycleProvider)?.add(delegate)
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    // A push is shown as it is; the plugins have nothing to do with it.
    if notification.request.trigger is UNPushNotificationTrigger {
      completionHandler([.banner, .list, .sound])
      return
    }
    InAppAdhan.playedInApp(notification) { [next] played in
      if played {
        // The banner and the list, not the 30 seconds of sound.
        completionHandler([.banner, .list])
        return
      }
      // Every plugin is asked: each answers for its own notices, and
      // firebase_messaging answers "nothing" for all. What any of them asks
      // for is shown, and iOS is answered once.
      var shown: UNNotificationPresentationOptions = []
      _ = next.userNotificationCenter?(center, willPresent: notification) { shown.formUnion($0) }
      completionHandler(shown)
    }
  }

  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    if response.notification.request.trigger is UNPushNotificationTrigger {
      PushTaps.tapped(response)
      completionHandler()
      return
    }
    // More than one plugin may answer; iOS is answered once.
    var answered = false
    let once = {
      guard !answered else { return }
      answered = true
      completionHandler()
    }
    if next.userNotificationCenter?(center, didReceive: response, withCompletionHandler: once) == nil {
      once()
    }
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {
    next.userNotificationCenter?(center, openSettingsFor: notification)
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

  /// How long after a refresh the next one is asked for, at the soonest.
  private static let soonest: TimeInterval = 6 * 60 * 60

  /// And at the latest: the alarms sent as notices are planned two days
  /// ahead (`PrayerAlarmsNotifier.noticeDays`).
  private static let latest: TimeInterval = 24 * 60 * 60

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

  /// Asks iOS for the next run, later the more is left of the planned
  /// notifications; a newer request replaces an older one. [done] is called
  /// once it has been asked for.
  static func schedule(then done: @escaping () -> Void = {}) {
    // Asked for at once too: the app may be suspended before the list comes.
    submit(after: soonest)
    UNUserNotificationCenter.current().getPendingNotificationRequests { pending in
      // The repeating ones never run out, so they ask for no refresh.
      let last = pending.compactMap { request -> Date? in
        guard let trigger = request.trigger as? UNCalendarNotificationTrigger, !trigger.repeats
        else { return nil }
        return trigger.nextTriggerDate()
      }.max()
      DispatchQueue.main.async {
        submit(after: wait(left: last?.timeIntervalSinceNow))
        done()
      }
    }
  }

  /// A third of what is [left] of the plan, between [soonest] and [latest];
  /// [latest] when nothing is planned, as there is nothing to run out.
  private static func wait(left: TimeInterval?) -> TimeInterval {
    guard let left else { return latest }
    return min(max(left / 3, soonest), latest)
  }

  private static func submit(after delay: TimeInterval) {
    let request = BGAppRefreshTaskRequest(identifier: identifier)
    request.earliestBeginDate = Date(timeIntervalSinceNow: delay)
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
        // Asked for again from the new plan, before iOS suspends the app.
        if call.method == "done" { DispatchQueue.main.async { schedule { finish(success: true) } } }
      }
    guard engine.run(
      withEntrypoint: "backgroundReplan",
      libraryURI: "package:mre_quran/background_replan.dart"
    ) else {
      finish(success: false)
      return
    }
    GeneratedPluginRegistrant.register(with: engine)
    // The prayer alarms are planned again with the rest.
    PrayerAlarmClock.register(messenger: engine.binaryMessenger, withScreen: false)
    // The count downs' list too; they are asked for when the app is opened.
    PrayerCountdownActivities.register(messenger: engine.binaryMessenger)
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


/// What iOS keeps with each prayer alarm. Nothing: the widget extension's
/// Live Activity (the snooze's countdown) declares the same empty type.
@available(iOS 26.0, *)
struct PrayerAlarmMetadata: AlarmMetadata {}

/// The prayer alarms rung by iOS's own alarm clock (AlarmKit, iOS 26 and
/// later): over the lock screen and through Silent and Focus, with Stop and
/// Snooze, as the Clock app's. The Dart code plans the rings
/// (`PrayerAlarmPlan`) and hands each one here with its time, words and
/// sound; earlier iOS gets notices instead.
enum PrayerAlarmClock {
  /// The sound bundled for the alarms: the takbir, installed in
  /// `Library/Sounds` by the Dart code with the adhan's sounds.
  static let takbir = "prayer_alarm_takbir.caf"

  /// The app's gold, the alarm's tint.
  private static let gold = Color(red: 0xE3 / 255, green: 0xC2 / 255, blue: 0x7A / 255)

  /// Whether this iOS has the alarm clock.
  static var isSupported: Bool {
    // Not on a Mac running the iPhone app: the alarms go out as notices there.
    if ProcessInfo.processInfo.isiOSAppOnMac { return false }
    if #available(iOS 26.0, *) { return true }
    return false
  }

  /// Whether the person let the app set alarms.
  static var authorized: Bool {
    if #available(iOS 26.0, *) { return AlarmManager.shared.authorizationState == .authorized }
    return false
  }

  /// Asks the person to let the app set alarms, when not asked before.
  /// Returns whether it may.
  static func requestAuthorization() async -> Bool {
    guard isSupported, #available(iOS 26.0, *) else { return false }
    switch AlarmManager.shared.authorizationState {
    case .authorized: return true
    case .denied: return false
    case .notDetermined:
      return (try? await AlarmManager.shared.requestAuthorization()) == .authorized
    @unknown default: return false
    }
  }

  /// The plan in hand: the next waits for it, so two (the app's and the
  /// background refresh's) never write over each other.
  private static var planning: Task<Void, Never>?

  /// Runs [work] after the plan before it.
  @MainActor
  private static func inTurn<T>(_ work: @escaping @MainActor () async -> T) async -> T {
    let before = planning
    let task = Task { @MainActor () -> T in
      await before?.value
      return await work()
    }
    planning = Task { _ = await task.value }
    return await task.value
  }

  /// How a plan was taken: all of it, only part, or none (not allowed, iOS
  /// too old, or iOS refused every one), so Dart sends notices instead.
  enum Handover: String { case complete, partial, refused }

  /// The ring key (`alarm:<id>:…`) of each system alarm set, by its id.
  private static let keysKey = "prayerAlarmKeys"

  /// Lays [rings] over the alarms already set, soonest first, as many as iOS
  /// takes: one that is unchanged is left as it is, the new ones are added,
  /// and only then are the ones no longer wanted removed, so a plan that
  /// fails leaves the person the alarms they had. One that is ringing or
  /// counting down a snooze is left to finish while its alarm is on.
  @MainActor
  static func schedule(_ rings: [[String: Any]], config: [String: Any]) async -> Handover {
    await inTurn { await lay(rings, config: config) }
  }

  @MainActor
  private static func lay(_ rings: [[String: Any]], config: [String: Any]) async -> Handover {
    guard isSupported, #available(iOS 26.0, *), authorized else { return .refused }
    let manager = AlarmManager.shared
    let snoozeMinutes = (config["snoozeMinutes"] as? NSNumber)?.intValue ?? 10
    let stopLabel = config["stopLabel"] as? String ?? "Stop"
    let snoozeLabel = config["snoozeLabel"] as? String ?? "Snooze"
    let now = Date()
    let planned = rings.compactMap { ring -> (Date, [String: Any])? in
      guard let at = (ring["at"] as? NSNumber)?.doubleValue else { return nil }
      let date = Date(timeIntervalSince1970: at / 1000)
      return date > now ? (date, ring) : nil
    }.sorted { $0.0 < $1.0 }
    let set = (try? manager.alarms) ?? []
    let existing = Set(set.map(\.id))
    let ids = planned.map { id(of: $0.1, labels: [stopLabel, snoozeLabel], snoozeMinutes: snoozeMinutes) }
    let wanted = Set(ids)
    // What may go: waiting to ring, and not in this plan.
    var obsolete = set
      .filter { $0.state == .scheduled && !wanted.contains($0.id) }
      .sorted { fireDate($0) < fireDate($1) }
      .map(\.id)
    var keys = UserDefaults.standard.dictionary(forKey: keysKey) as? [String: String] ?? [:]
    var taken = 0
    var failed = Set<String>()
    for (index, (date, ring)) in planned.enumerated() {
      let ringId = ids[index]
      let key = ring["key"] as? String ?? ""
      keys[ringId.uuidString] = key
      if existing.contains(ringId) {
        taken += 1
        continue
      }
      let title = LocalizedStringResource(stringLiteral: ring["title"] as? String ?? "")
      let snooze = AlarmButton(
        text: LocalizedStringResource(stringLiteral: snoozeLabel),
        textColor: .black,
        systemImageName: "zzz"
      )
      let alert: AlarmPresentation.Alert
      if #available(iOS 26.1, *) {
        alert = AlarmPresentation.Alert(title: title, secondaryButton: snooze, secondaryButtonBehavior: .countdown)
      } else {
        alert = AlarmPresentation.Alert(
          title: title,
          stopButton: AlarmButton(
            text: LocalizedStringResource(stringLiteral: stopLabel),
            textColor: .white,
            systemImageName: "stop.circle"
          ),
          secondaryButton: snooze,
          secondaryButtonBehavior: .countdown
        )
      }
      let attributes = AlarmAttributes<PrayerAlarmMetadata>(
        presentation: AlarmPresentation(alert: alert, countdown: AlarmPresentation.Countdown(title: title)),
        metadata: PrayerAlarmMetadata(),
        tintColor: gold
      )
      let tone = ring["tone"] as? [String: Any]
      let sound: AlertConfiguration.AlertSound =
        tone?["source"] as? String == "phoneDefault" ? .default : .named(takbir)
      let configuration = AlarmManager.AlarmConfiguration<PrayerAlarmMetadata>(
        // The snooze button counts this long, then it rings again.
        countdownDuration: Alarm.CountdownDuration(preAlert: nil, postAlert: TimeInterval(snoozeMinutes * 60)),
        schedule: .fixed(date),
        attributes: attributes,
        sound: sound
      )
      var full = false
      while true {
        do {
          _ = try await manager.schedule(id: ringId, configuration: configuration)
          taken += 1
        } catch AlarmManager.AlarmError.maximumLimitReached {
          // Room is made from what this plan drops, latest first.
          if let old = obsolete.popLast() {
            try? manager.cancel(id: old)
            continue
          }
          full = true
        } catch {
          failed.insert(key)
        }
        break
      }
      // The soonest are set; the rest come with the next plan.
      if full { break }
    }
    // Nothing of the new plan could be set: what was there stays for Dart to
    // decide on.
    if taken == 0 && !failed.isEmpty { return .refused }
    // The old one of a ring that did not take stays, to ring in its place; the
    // others go, or a ring would sound at its old time and its new one.
    for old in obsolete where !failed.contains(keys[old.uuidString] ?? "") {
      try? manager.cancel(id: old)
    }
    drop(keeping: config["alarmIds"] as? [String] ?? [], keys: keys)
    return failed.isEmpty ? .complete : .partial
  }

  /// The id a ring has from plan to plan: the same while nothing it shows or
  /// sounds changes, so it is not set again.
  private static func id(of ring: [String: Any], labels: [String], snoozeMinutes: Int) -> UUID {
    let tone = (ring["tone"] as? [String: Any])?["source"] as? String ?? ""
    let parts = [
      ring["key"] as? String ?? "",
      String((ring["at"] as? NSNumber)?.int64Value ?? 0),
      ring["title"] as? String ?? "",
      tone,
      String(snoozeMinutes),
    ] + labels
    let bytes = Array(SHA256.hash(data: Data(parts.joined(separator: "\u{1f}").utf8)))
    return UUID(uuid: (
      bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
      bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
    ))
  }

  @available(iOS 26.0, *)
  private static func fireDate(_ alarm: Alarm) -> Date {
    if case .fixed(let date)? = alarm.schedule { return date }
    return .distantFuture
  }

  /// The alarm a ring's key belongs to.
  private static func owner(of key: String) -> String {
    let parts = key.split(separator: ":")
    return parts.count > 2 ? String(parts[1]) : ""
  }

  /// Takes away the rings and snoozes of the alarms not among [alarmIds], and
  /// keeps [keys] of those still set.
  @available(iOS 26.0, *)
  private static func drop(keeping alarmIds: [String], keys: [String: String]) {
    let on = Set(alarmIds)
    cancel { alarm in
      let owner = owner(of: keys[alarm.id.uuidString] ?? "")
      return !owner.isEmpty && !on.contains(owner)
    }
    let left = Set(((try? AlarmManager.shared.alarms) ?? []).map(\.id.uuidString))
    UserDefaults.standard.set(keys.filter { left.contains($0.key) }, forKey: keysKey)
  }

  /// The prayer alarms' channel (`lib/features/prayer/data/prayer_alarm_platform.dart`).
  /// The background re-plan's engine, [withScreen] false, only plans: it asks
  /// nothing of the person.
  static func register(messenger: FlutterBinaryMessenger, withScreen: Bool) {
    let channel = FlutterMethodChannel(name: "net.mrecode.mre_quran/prayer_alarm", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, callback in
      let arguments = call.arguments as? [String: Any]
      switch call.method {
      case "isSupported":
        callback(isSupported)
      case "requestPermission":
        guard withScreen else { return callback(authorized) }
        Task { @MainActor in callback(await requestAuthorization()) }
      case "schedule":
        let rings = arguments?["alarms"] as? [[String: Any]] ?? []
        let config = arguments?["config"] as? [String: Any] ?? [:]
        Task { @MainActor in
          let taken = await schedule(rings, config: config)
          // Dart reads a failure as an error and sends notices instead.
          if taken == .refused {
            callback(FlutterError(code: "unavailable", message: "Alarms not allowed", details: nil))
          } else {
            callback(taken.rawValue)
          }
        }
      case "cancelAll":
        let keeping = call.arguments as? [String] ?? []
        Task { @MainActor in
          await cancelAll(keeping: keeping)
          callback(nil)
        }
      case "canFillScreen":
        // On iOS: whether the person let the app set alarms, without which
        // they come as notices.
        callback(!isSupported || authorized)
      case "openFillScreenSettings":
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url)
        }
        callback(nil)
      case "pickTone":
        // iOS lets no app use the phone's own sounds.
        callback(nil)
      case "previewTone":
        preview(arguments)
        callback(nil)
      case "stopPreview":
        player?.stop()
        player = nil
        callback(nil)
      default:
        callback(FlutterMethodNotImplemented)
      }
    }
    channels.append(channel)
  }

  /// Kept so the channels live as long as their engines.
  private static var channels: [FlutterMethodChannel] = []

  private static var player: AVAudioPlayer?

  /// Plays the takbir once, as it will ring. The phone's alarm sound cannot
  /// be played by an app: nothing plays for it.
  private static func preview(_ tone: [String: Any]?) {
    player?.stop()
    player = nil
    guard tone?["source"] as? String != "phoneDefault",
      let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
    let url = library.appendingPathComponent("Sounds").appendingPathComponent(takbir)
    player = try? AVAudioPlayer(contentsOf: url)
    player?.play()
  }

  /// Removes every alarm waiting to ring. A snooze counting down, or one
  /// ringing, is left while its alarm is among [alarmIds].
  @MainActor
  static func cancelAll(keeping alarmIds: [String]) async {
    await inTurn {
      guard #available(iOS 26.0, *) else { return }
      let keys = UserDefaults.standard.dictionary(forKey: keysKey) as? [String: String] ?? [:]
      if alarmIds.isEmpty {
        cancel { _ in true }
      } else {
        cancel { $0.state == .scheduled }
      }
      drop(keeping: alarmIds, keys: keys)
    }
  }

  @available(iOS 26.0, *)
  private static func cancel(where matches: (Alarm) -> Bool) {
    let manager = AlarmManager.shared
    for alarm in (try? manager.alarms) ?? [] where matches(alarm) {
      try? manager.cancel(id: alarm.id)
    }
  }
}

/// The sounds of counting adhkar, duas and tasbih, as system sounds: they
/// start at once, leave a recitation playing and are quiet with the silent
/// switch on. The files are the ones Android carries, bundled as assets.
final class CountSounds {
  static let shared = CountSounds()

  private var sounds: [String: SystemSoundID] = [:]

  func register(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "net.mrecode.mre_quran/count_sounds",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { [weak self] call, callback in
      guard call.method == "play", let name = call.arguments as? String else {
        callback(FlutterMethodNotImplemented)
        return
      }
      if let sound = self?.sound(named: name) {
        AudioServicesPlaySystemSound(sound)
      }
      callback(nil)
    }
  }

  /// Made at its first count, so a start of the app pays nothing.
  private func sound(named name: String) -> SystemSoundID? {
    if let made = sounds[name] { return made }
    let asset = FlutterDartProject.lookupKey(
      forAsset: "android/app/src/main/res/raw/count_\(name).wav")
    guard let path = Bundle.main.path(forResource: asset, ofType: nil) else { return nil }
    var sound: SystemSoundID = 0
    let status = AudioServicesCreateSystemSoundID(URL(fileURLWithPath: path) as CFURL, &sound)
    guard status == kAudioServicesNoError else { return nil }
    sounds[name] = sound
    return sound
  }
}

/// What iOS keeps with each prayer count down. The widget extension, which
/// draws it, declares the same type (`PrayerWidget.swift`): the two must match.
@available(iOS 16.1, *)
struct PrayerCountdownAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {}

  let key: String
  let start: Date
  let turn: Date
  let end: Date
  let title: String
  let line: String
  let afterTitle: String
  let afterLine: String
  let rtl: Bool
  let arabicDigits: Bool
}

/// The count downs to the adhan and the iqama as Live Activities (iOS 26 and
/// later, which can schedule one ahead). Dart hands the whole list
/// (`ChannelPrayerActivityPlatform`); it is kept here, and each one is asked
/// for while the app is on screen, as iOS requires, the soonest first until
/// iOS takes no more. One already asked for and since swiped away stays away.
enum PrayerCountdownActivities {
  private static let channelName = "net.mrecode.mre_quran/prayer_activity"
  private static let listKey = "prayerCountdownList"
  private static let askedKey = "prayerCountdownAsked"

  /// The most asked for at once: two days of prayers, leaving room for the
  /// alarms' own activities.
  private static let limit = 10

  /// The sound of the alert iOS requires of a scheduled start: silence, as
  /// the adhan's and the iqama's notices make their own.
  private static let silence = "prayer_countdown_silence.caf"

  /// The last asking, which the next waits for.
  private static var turn: Task<Void, Never>?

  private static var isSupported: Bool {
    // Not on a Mac running the iPhone app.
    if ProcessInfo.processInfo.isiOSAppOnMac { return false }
    if #available(iOS 26.0, *) { return true }
    return false
  }

  private static var support: String {
    guard isSupported, #available(iOS 26.0, *) else { return "unsupported" }
    return ActivityAuthorizationInfo().areActivitiesEnabled ? "enabled" : "disabled"
  }

  /// Asks for what is due each time the app comes to the screen.
  static func observe() {
    _ = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { _ in sync() }
  }

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "support":
        result(support)
      case "plan":
        guard let plan = call.arguments as? [String: Any] else {
          result(FlutterError(code: "arguments", message: nil, details: nil))
          return
        }
        UserDefaults.standard.set(plan, forKey: listKey)
        sync()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Ends what is over and, with the app on screen, ends what is no longer
  /// wanted and asks for what is missing. One at a time, in the order asked.
  private static func sync() {
    guard isSupported, #available(iOS 26.0, *) else { return }
    let before = turn
    turn = Task { @MainActor in
      await before?.value
      await bringUpToDate()
    }
  }

  @available(iOS 26.0, *)
  private static func wanted(_ now: Date) -> [PrayerCountdownAttributes] {
    guard let plan = UserDefaults.standard.dictionary(forKey: listKey),
      let list = plan["activities"] as? [[String: Any]] else { return [] }
    let rtl = plan["rtl"] as? Bool ?? true
    let arabicDigits = plan["arabicDigits"] as? Bool ?? true
    func date(_ value: Any?) -> Date? {
      (value as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
    }
    return list.compactMap { item -> PrayerCountdownAttributes? in
      guard let key = item["key"] as? String, let start = date(item["start"]),
        let turn = date(item["turn"]), let end = date(item["end"]),
        let title = item["title"] as? String, let line = item["line"] as? String,
        let afterTitle = item["afterTitle"] as? String,
        let afterLine = item["afterLine"] as? String,
        start < turn, turn <= end, end > now else { return nil }
      return PrayerCountdownAttributes(
        key: key, start: start, turn: turn, end: end, title: title, line: line,
        afterTitle: afterTitle, afterLine: afterLine, rtl: rtl, arabicDigits: arabicDigits)
    }.sorted { $0.start < $1.start }
  }

  /// Everything a count down shows, to tell a changed one from the same.
  @available(iOS 26.0, *)
  private static func signature(_ item: PrayerCountdownAttributes) -> String {
    let times = [item.start, item.turn, item.end].map { String(Int($0.timeIntervalSince1970)) }
    let words = [item.title, item.line, item.afterTitle, item.afterLine]
    return ([item.key] + times + words + [String(item.rtl), String(item.arabicDigits)])
      .joined(separator: "|")
  }

  @available(iOS 26.0, *)
  @MainActor private static func bringUpToDate() async {
    let now = Date()
    let list = wanted(now)
    let signatures = Set(list.map(signature))
    var asked = Set(UserDefaults.standard.stringArray(forKey: askedKey) ?? [])
    var shown = Set<String>()
    // Nothing can be asked for in the background, so nothing is replaced there.
    let inBackground = UIApplication.shared.applicationState == .background
    for activity in Activity<PrayerCountdownAttributes>.activities {
      if activity.activityState == .ended || activity.activityState == .dismissed { continue }
      let mark = signature(activity.attributes)
      if signatures.contains(mark) && !shown.contains(mark) {
        shown.insert(mark)
        asked.insert(mark)
      } else if !inBackground || activity.attributes.end <= now {
        await activity.end(nil, dismissalPolicy: .immediate)
        asked.remove(mark)
      }
    }
    // Only the list's are remembered, so this never grows.
    asked.formIntersection(signatures)
    // Off in the settings: all are asked for again once turned back on.
    let enabled = ActivityAuthorizationInfo().areActivitiesEnabled
    if !enabled { asked.removeAll() }
    defer { UserDefaults.standard.set(Array(asked), forKey: askedKey) }
    guard !inBackground, enabled else { return }
    installSilence()
    for item in list.prefix(limit) where !asked.contains(signature(item)) {
      do {
        try request(item, now: now)
        asked.insert(signature(item))
      } catch {
        // iOS takes no more for now: the rest are asked for another time.
        break
      }
    }
  }

  @available(iOS 26.0, *)
  private static func request(_ item: PrayerCountdownAttributes, now: Date) throws {
    let content = ActivityContent(
      state: PrayerCountdownAttributes.ContentState(), staleDate: item.turn)
    if item.start > now {
      _ = try Activity.request(
        attributes: item, content: content, pushType: nil, style: .standard,
        alertConfiguration: AlertConfiguration(
          title: LocalizedStringResource(stringLiteral: item.title),
          body: LocalizedStringResource(stringLiteral: item.line),
          sound: .named(silence)),
        start: item.start)
    } else {
      _ = try Activity.request(attributes: item, content: content, pushType: nil)
    }
  }

  /// Writes a moment of silence where iOS looks for an alert's sound.
  private static func installSilence() {
    guard let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first
    else { return }
    let folder = library.appendingPathComponent("Sounds", isDirectory: true)
    let file = folder.appendingPathComponent(silence)
    if FileManager.default.fileExists(atPath: file.path) { return }
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    guard let format = AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 1),
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 800),
      let samples = buffer.floatChannelData?[0] else { return }
    buffer.frameLength = 800
    samples.initialize(repeating: 0, count: 800)
    let out = try? AVAudioFile(forWriting: file, settings: format.settings)
    try? out?.write(from: buffer)
  }
}
