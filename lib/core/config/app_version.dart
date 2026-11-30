import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../diagnostics/app_logger.dart';

/// The app's version as the store and the phone know it.
///
/// It is written in one place only, `version` in pubspec.yaml: Flutter gives
/// it to Android (`versionName`, and `versionCode` after the `+`) and to iOS
/// (`CFBundleShortVersionString` and `CFBundleVersion`), and this reads it
/// back from there. Nothing in the code repeats it.
typedef AppVersion = ({String version, String build});

/// The app's version, read once from the platform; null when it cannot be
/// read, so a screen shows no version rather than a wrong one.
final appVersionProvider = FutureProvider<AppVersion?>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return (version: info.version, build: info.buildNumber);
  } on Object catch (error) {
    AppLogger.debug('App version unavailable: ${error.runtimeType}');
    return null;
  }
});
