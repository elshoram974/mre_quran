import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/app_logger.dart';

/// Has the downloads carried on while the app is closed: the printed Mushaf's
/// readings and the recitations.
abstract interface class DownloadJob {
  /// Says a download was asked for: from now on the system looks, now and then
  /// while there is internet, at what is still missing.
  Future<void> keep();
}

/// [DownloadJob] as Android's job (`DownloadsJobService.kt`). There is none on
/// iOS: its download session waits for the network by itself.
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
