import 'package:flutter/foundation.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Boundary for crash reporting: on unless the person turns it off.
///
/// [setCollectionEnabled] applies the person's choice; until it is called,
/// nothing is reported.
abstract interface class CrashReporter {
  Future<void> setCollectionEnabled(bool enabled);
  Future<void> log(String message);
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal,
  });
  Future<void> recordFlutterFatalError(FlutterErrorDetails details);
}

/// Safe default for previews and tests that do not initialize Firebase.
class NoopCrashReporter implements CrashReporter {
  const NoopCrashReporter();

  @override
  Future<void> setCollectionEnabled(bool enabled) async {}

  @override
  Future<void> log(String message) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {}
}

/// Firebase-backed crash reporter.
///
/// It sends nothing until [setCollectionEnabled] says reports are wanted,
/// and nothing while they are off: Crashlytics would otherwise keep what it
/// is given on the device and upload it the day collection is turned on
/// again (by the person, or by a release build installed over a debug one).
class FirebaseCrashReporter implements CrashReporter {
  /// Throws when Crashlytics cannot be used, so the caller can fall back to
  /// [NoopCrashReporter]: when its start-up values never reached Dart, every
  /// call to it throws (`type 'Null' is not a subtype of type 'bool'`), and
  /// reading one of them here finds that out before anything is reported
  /// (D-074).
  FirebaseCrashReporter({
    FirebaseCrashlytics? crashlytics,
    @visibleForTesting this._releaseBuild = kReleaseMode,
  }) : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance {
    _crashlytics.isCrashlyticsCollectionEnabled;
  }

  final FirebaseCrashlytics _crashlytics;
  final bool _releaseBuild;

  /// Whether reports go to Crashlytics: only once the person's choice is
  /// known, and it is on, in a release build.
  bool _reporting = false;

  /// Only release builds report: a debug or profile build's crashes are the
  /// developer's, seen in the console, and would bury the real ones. Turned
  /// off, the reports kept on the device are deleted, never sent later.
  ///
  /// Every method here is `async`, so a plugin that is not ready (it throws
  /// before it returns a future, as Crashlytics does when its native side
  /// has not reported yet) fails the returned future, never the caller: a
  /// caller that is `main` would otherwise end before `runApp`.
  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    final reporting = enabled && _releaseBuild;
    // At once, before the platform answers: what is logged meanwhile
    // follows the new choice.
    _reporting = reporting;
    try {
      await _crashlytics.setCrashlyticsCollectionEnabled(reporting);
    } finally {
      if (!reporting) await _crashlytics.deleteUnsentReports();
    }
  }

  @override
  Future<void> log(String message) async {
    if (_reporting) await _crashlytics.log(message);
  }

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {
    if (_reporting) await _crashlytics.recordFlutterFatalError(details);
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    if (!_reporting) return;
    await _crashlytics.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: fatal,
    );
  }
}
