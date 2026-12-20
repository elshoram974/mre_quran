import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';

/// Has a reading's download carried on while the app is closed.
abstract interface class DownloadJob {
  /// Says a download was asked for: from now on the system looks, now and then
  /// while there is internet, at what is still missing.
  Future<void> keep();
}

/// [DownloadJob] as Android's job (`DownloadsJobService.kt`). iOS needs none:
/// its download session waits for the network and tries again by itself.
class ChannelDownloadJob implements DownloadJob {
  /// Creates the job.
  const ChannelDownloadJob();

  static const MethodChannel _channel = MethodChannel(
    'net.mrecode.mre_quran/downloads',
  );

  @override
  Future<void> keep() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('keep');
    } on Object catch (error) {
      AppLogger.debug('Download job not kept: ${error.runtimeType}');
    }
  }
}

/// Provides the [DownloadJob]. Tests override it.
final downloadJobProvider = Provider<DownloadJob>(
  (ref) => const ChannelDownloadJob(),
);
