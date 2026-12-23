import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/reminder_tap.dart';
import 'push_platform.dart';
import 'push_reconciler.dart';
import 'push_record.dart';

/// The phone's push service. `main` overrides it; tests get none.
final pushPlatformProvider = Provider<PushPlatform>(
  (ref) => const NoPushPlatform(),
);

/// Where what was joined is kept.
final pushRecordStoreProvider = Provider<PushRecordStore>(
  (ref) => LocalPushRecordStore(SharedPreferencesAsync()),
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
  final taps = platform.taps;
  final held = await platform.takeTap();
  if (held != null) yield ReminderTap(held);
  yield* taps.map(ReminderTap.new);
});
