import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../diagnostics/app_logger.dart';
import 'fetch_retry.dart';
import 'remote_values.dart';
import 'remote_values_provider.dart';

/// [RemoteConfigSource] over Firebase Remote Config, as MRE CashBook reads
/// it (`docs/REMOTE_CONFIG_PLAN.md`): the app's own values set as defaults,
/// what was fetched last time activated at once, then a fetch, tried again
/// until it succeeds, and another each time the app comes back to the front.
/// Changes published meanwhile come at once through the listener. The first
/// fetch of a run asks the server whatever was fetched before; later ones at
/// most every fifteen minutes in a release build.
class FirebaseRemoteConfigSource implements RemoteConfigSource {
  /// Creates the source. Use it only once Firebase has started.
  FirebaseRemoteConfigSource();

  StreamSubscription<RemoteConfigUpdate>? _updates;
  AppLifecycleListener? _lifecycle;
  FetchRetry? _fetching;

  /// Whether the listener gave up: it is set again at the next return.
  bool _deaf = false;

  /// Long enough for a slow connection; nothing on screen waits for it.
  static const Duration _fetchTimeout = Duration(seconds: 30);

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async {
    try {
      final config = FirebaseRemoteConfig.instance;
      void publish() =>
          onValues(RemoteValues.read((key) => config.getValue(key).asString()));
      Future<void> settings(Duration interval) => config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: _fetchTimeout,
          minimumFetchInterval: interval,
        ),
      );
      const later = kReleaseMode ? Duration(minutes: 15) : Duration.zero;
      var first = true;
      _fetching?.dispose();
      final fetching = _fetching = FetchRetry(() async {
        try {
          await settings(first ? Duration.zero : later);
          await config.fetchAndActivate();
          first = false;
          publish();
          return true;
        } on Object catch (error) {
          // Offline, or Firebase unreachable: the values kept stand.
          AppLogger.debug('Remote config not fetched: ${error.runtimeType}');
          return false;
        }
      });

      Future<void> listen() async {
        try {
          await _updates?.cancel();
          _deaf = false;
          _updates = config.onConfigUpdated.listen(
            (_) async {
              try {
                // A fetch, not only an activation: the update's keys are not
                // always in place for activate alone.
                await config.fetchAndActivate();
                publish();
              } on Object catch (error) {
                AppLogger.debug(
                  'Remote update not fetched: ${error.runtimeType}',
                );
                unawaited(fetching.run());
              }
            },
            onError: (Object error) {
              _deaf = true;
              AppLogger.debug('Remote updates stopped: ${error.runtimeType}');
            },
          );
        } on Object catch (error) {
          _deaf = true;
          AppLogger.debug('Remote updates not heard: ${error.runtimeType}');
        }
      }

      // Before anything that can fail: every return to the app tries again.
      _lifecycle?.dispose();
      _lifecycle = AppLifecycleListener(
        onResume: () => unawaited(() async {
          if (_deaf) await listen();
          await fetching.run();
        }()),
      );
      await config.setDefaults(RemoteValues.defaults);
      // What was fetched last time, at once, offline too.
      await config.activate();
      publish();
      await listen();
      await fetching.run();
    } on Object catch (error) {
      AppLogger.debug('Remote config unavailable: ${error.runtimeType}');
    }
  }
}
