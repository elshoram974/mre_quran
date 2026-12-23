import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/diagnostics/app_logger.dart';
import 'core/downloads/checked_downloads.dart';
import 'core/downloads/wanted_downloads.dart';
import 'features/mushaf/application/mushaf_packs.dart';
import 'features/recitation/application/downloads_providers.dart';

/// Where Android's download job starts the app's Dart code, with no screen
/// (`DownloadsJobService.kt`): it asks again for what is missing of the
/// readings, recitations, adhan voices and tafsirs the person asked for, and
/// says whether any is
/// still on its way.
@pragma('vm:entry-point')
Future<void> backgroundDownloads() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Plug-ins written in Dart register themselves only for `main`.
  DartPluginRegistrant.ensureInitialized();
  // Not knowing counts as waiting: the job comes again rather than forget.
  var waiting = true;
  final container = ProviderContainer();
  try {
    // Both are run, whatever the first one says.
    final readings = await carryOnDownloads(container);
    final recitations = await carryOnRecitations(container);
    final files = await carryOnWanted(
      container.read(wantedDownloadsProvider),
      container.read(checkedDownloadsProvider),
    );
    waiting = readings || recitations || files;
    AppLogger.debug('Background download check: waiting $waiting');
  } on Object catch (error) {
    AppLogger.debug('Background download failed: ${error.runtimeType}');
  } finally {
    container.dispose();
    await _done(waiting);
  }
}

Future<void> _done(bool waiting) async {
  try {
    await const MethodChannel('net.mrecode.mre_quran/background_downloads')
        .invokeMethod<void>('done', waiting);
  } on Object catch (error) {
    AppLogger.debug('Background download not closed: ${error.runtimeType}');
  }
}
