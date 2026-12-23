import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';

import '../notifications/reminder_tap.dart';
import 'push_platform.dart';
import 'push_reconciler.dart';
import 'push_record.dart';

/// The phone's push service. `main` overrides it; tests get none.
final pushPlatformProvider = Provider<PushPlatform>(
  (ref) => const NoPushPlatform(),
);

/// Where what was joined is kept.
/// On Android in a file of its own, which backups leave out (backup_rules.xml):
/// a restored phone must not think it has joined anything.
final pushRecordStoreProvider = Provider<PushRecordStore>(
  (ref) => LocalPushRecordStore(
    SharedPreferencesAsync(
      options: defaultTargetPlatform == TargetPlatform.android
          ? const SharedPreferencesAsyncAndroidOptions(
              backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences,
              originalSharedPreferencesOptions:
                  AndroidSharedPreferencesStoreOptions(fileName: 'push_record'),
            )
          : const SharedPreferencesOptions(),
    ),
  ),
);

/// Whether this is a debug build, which joins only the test topic.
final pushDebugBuildProvider = Provider<bool>((ref) => kDebugMode);

/// Joins and leaves the topics.
final pushReconcilerProvider = Provider<PushReconciler>(
  (ref) => PushReconciler(
    platform: ref.watch(pushPlatformProvider),
    store: ref.watch(pushRecordStoreProvider),
    debugBuild: ref.watch(pushDebugBuildProvider),
  ),
);

/// Whether this phone can receive, so the switch is shown.
final pushAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(pushPlatformProvider).available(),
);

/// Taps on pushed notices where the platform reports them here (Apple), as
/// the routes they name.
final pushTapsProvider = StreamProvider<ReminderTap>((ref) async* {
  final platform = ref.watch(pushPlatformProvider);
  // Listened to first: a tap may come while the held one is asked for.
  final pending = StreamController<ReminderTap>();
  final subscription = platform.taps.listen(
    (route) => pending.add(ReminderTap(route)),
    onError: pending.addError,
  );
  ref.onDispose(() {
    unawaited(subscription.cancel());
    unawaited(pending.close());
  });
  final held = await platform.takeTap();
  if (held != null) yield ReminderTap(held);
  yield* pending.stream;
});
