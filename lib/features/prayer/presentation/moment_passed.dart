import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/ticking_clock.dart';

/// Called by a countdown on each tick. Once [to] has come, or the clock has
/// been set back, the time the screens read ([tickingNowProvider], refreshed
/// only every half minute) is read again at once, so no countdown rests at
/// zero and what comes next takes its place.
void refreshWhenPassed(BuildContext context, WidgetRef ref, DateTime to) {
  final now = ref.read(clockProvider)();
  if (to.isAfter(now) && !now.isBefore(ref.read(tickingNowProvider))) return;
  final ticking = ref.read(tickingNowProvider.notifier);
  // Not during the build: providers may not change then.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) ticking.refresh();
  });
}
