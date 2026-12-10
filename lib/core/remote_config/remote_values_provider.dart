import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_version.dart';
import '../diagnostics/app_logger.dart';
import 'remote_values.dart';

/// Where the values come from: Firebase Remote Config in the app, nothing in
/// tests or when Firebase did not start.
abstract interface class RemoteConfigSource {
  /// Starts reading: hands [onValues] what is kept from last time, then
  /// what the network brings, then each change published while the app runs.
  /// Never throws; a source that cannot read hands nothing.
  Future<void> start(void Function(RemoteValues values) onValues);
}

/// A source that never has anything: the app keeps its own values.
class NoRemoteConfigSource implements RemoteConfigSource {
  /// Creates the source.
  const NoRemoteConfigSource();

  @override
  Future<void> start(void Function(RemoteValues values) onValues) async {}
}

/// The source of the remote values. `main` puts Firebase's in once Firebase
/// has started.
final remoteConfigSourceProvider = Provider<RemoteConfigSource>(
  (ref) => const NoRemoteConfigSource(),
);

/// What Remote Config says, the app's own values until something arrives.
/// It is first read by the update gate, as the app's first screen is built,
/// and never awaited, so the launch never waits for it.
final remoteValuesProvider =
    NotifierProvider<RemoteValuesNotifier, RemoteValues>(
      RemoteValuesNotifier.new,
    );

/// Holds the remote values and takes each that arrives.
class RemoteValuesNotifier extends Notifier<RemoteValues> {
  @override
  RemoteValues build() {
    final source = ref.watch(remoteConfigSourceProvider);
    // Started after this build, never awaited: nothing on screen waits for
    // the network, and the values come in when they come.
    unawaited(
      Future.microtask(
        () => source.start((values) {
          if (ref.mounted && values != state) state = values;
        }),
      ),
    );
    return const RemoteValues();
  }
}

/// The store this install came from ([detectAppStore]).
final appStoreProvider = FutureProvider<AppStore>((ref) => detectAppStore());

/// The store this install came from: the App Store on iOS; on Android the
/// installer it names (AppGallery or Play), Play when none does (installed
/// from a file). Read on the device; nothing is sent.
Future<AppStore> detectAppStore() async {
  if (defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    return AppStore.apple;
  }
  try {
    final installer = (await PackageInfo.fromPlatform()).installerStore;
    return installer == huaweiInstaller ? AppStore.huawei : AppStore.google;
  } on Object catch (error) {
    AppLogger.debug('Installer unknown: ${error.runtimeType}');
    return AppStore.google;
  }
}

/// The package name of Huawei AppGallery, as Android names the installer.
const String huaweiInstaller = 'com.huawei.appmarket';

/// What this install needs by its store's update rule: nothing until the
/// version, the store and the rules are known.
final updateNeedProvider = Provider<UpdateNeed>((ref) {
  final build = int.tryParse(ref.watch(appVersionProvider).value?.build ?? '');
  final store = ref.watch(appStoreProvider).value;
  if (build == null || store == null) return UpdateNeed.none;
  return ref
      .watch(remoteValuesProvider.select((values) => values.ruleOf(store)))
      .needOf(build);
});
