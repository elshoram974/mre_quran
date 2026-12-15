import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/loading_sign.dart';
import '../application/launch_hold.dart';
import '../application/startup_providers.dart';

/// Lets the native launch screen go once the first screen is ready
/// ([startupReadyProvider]: the Quran text read and, when the app opens on
/// the Mushaf, its page drawn; or the screen a notification asked for open
/// and nothing on it loading), so no loading is ever seen. Until then nothing
/// animates, so the first frame shown is that screen, whole. The hold's own
/// limit lets it go anyway on a slow device. It draws nothing.
class LaunchGate extends ConsumerStatefulWidget {
  /// Creates the gate over [child].
  const LaunchGate({super.key, required this.child});

  /// The app.
  final Widget child;

  @override
  ConsumerState<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends ConsumerState<LaunchGate> {
  final LoadingSigns _loading = LoadingSigns();
  late final LaunchHold _hold = ref.read(launchHoldProvider);

  @override
  void initState() {
    super.initState();
    ref.listenManual(startupReadyProvider, (_, ready) {
      if (ready) unawaited(_release());
    }, fireImmediately: true);
  }

  Future<void> _release() async {
    if (!_hold.held) return;
    // The Mushaf says itself when its page is on screen. Another screen is
    // drawn in the frames after it opens, once nothing on it is loading.
    if (ref.read(launchTargetProvider) != LaunchTarget.mushaf) {
      do {
        await WidgetsBinding.instance.endOfFrame;
      } while (mounted && _hold.held && _loading.shown > 0);
      // The limit may have let it go, or something may have asked to open
      // over the first screen meanwhile.
      if (!mounted || !_hold.held || !ref.read(startupReadyProvider)) return;
    }
    // Out of the frame being built: the first frame is scheduled only while
    // the scheduler is idle.
    Timer.run(_hold.release);
  }

  @override
  Widget build(BuildContext context) => LoadingSignsScope(
    signs: _loading,
    child: ValueListenableBuilder<bool>(
      valueListenable: _hold.holding,
      child: widget.child,
      builder: (context, holding, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: holding ? media.copyWith(disableAnimations: true) : media,
          child: child!,
        );
      },
    ),
  );
}
