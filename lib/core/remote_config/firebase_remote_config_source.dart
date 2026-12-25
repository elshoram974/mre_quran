import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../diagnostics/app_logger.dart';
import 'remote_values.dart';
import 'remote_values_provider.dart';

/// [RemoteConfigSource] over Firebase Remote Config, as MRE CashBook reads
/// it (`docs/REMOTE_CONFIG_PLAN.md`): the app's own values set as defaults,
/// the listener for published changes set before the first fetch, what was
/// fetched last time activated at once, then a fetch, and another each time
/// the app comes back to the front. In a release build a fetch is made at most
/// every fifteen minutes; changes published meanwhile still come at once
/// through the listener.
class FirebaseRemoteConfigSource implements RemoteConfigSource {
  /// Creates the source. Use it only once Firebase has started.
  FirebaseRemoteConfigSource();

  StreamSubscription<RemoteConfigUpdate>? _updates;
  AppLifecycleListener? _lifecycle;

  /// Whether the listener gave up: it is set again at the next return.
  bool _deaf = false;

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async {
    try {
      final config = FirebaseRemoteConfig.instance;
      void publish() =>
          onValues(RemoteValues.read((key) => config.getValue(key).asString()));
      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kReleaseMode
              ? const Duration(minutes: 15)
              : Duration.zero,
        ),
      );
      await config.setDefaults(RemoteValues.defaults);
      Future<void> fetch() async {
        try {
          await config.fetchAndActivate();
        } on Object catch (error) {
          // Offline, or Firebase unreachable: the values kept stand.
          AppLogger.debug('Remote config not fetched: ${error.runtimeType}');
        }
        publish();
      }

      Future<void> listen() async {
        await _updates?.cancel();
        _deaf = false;
        _updates = config.onConfigUpdated.listen(
          (_) async {
            try {
              // A fetch, not only an activation: the update's keys are not
              // always in place for activate alone.
              await config.fetchAndActivate();
            } on Object catch (error) {
              AppLogger.debug(
                'Remote update not fetched: ${error.runtimeType}',
              );
              await config.activate();
            }
            publish();
          },
          onError: (Object error) {
            _deaf = true;
            AppLogger.debug('Remote updates stopped: ${error.runtimeType}');
          },
        );
      }

      await listen();
      // Offline at the start, or published while the app was away.
      _lifecycle?.dispose();
      _lifecycle = AppLifecycleListener(
        onResume: () => unawaited(() async {
          try {
            if (_deaf) await listen();
            await fetch();
          } on Object catch (error) {
            AppLogger.debug('Remote config not read: ${error.runtimeType}');
          }
        }()),
      );
      // What was fetched last time, at once, offline too.
      await config.activate();
      publish();
      await fetch();
    } on Object catch (error) {
      AppLogger.debug('Remote config unavailable: ${error.runtimeType}');
    }
  }
}
