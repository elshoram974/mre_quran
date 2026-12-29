import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_controller.dart';
import 'player_words.dart';
import 'sleep_timer_sheet.dart';

/// The screen for a dark room: black, with only a dim clock (or the time the
/// sleep timer has left), what is being recited, and one big soft pause and
/// play button. Everything but the words fades away; a tap anywhere shows the
/// controls for a few seconds. The screen is kept on while it is open.
///
/// It is always dark, whatever the app's theme, and closes by itself when the
/// recitation stops.
class SleepScreen extends ConsumerStatefulWidget {
  /// Creates the screen.
  const SleepScreen({super.key});

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  bool _controls = true;
  Timer? _hide;
  Timer? _tick;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _arm();
    _tick = Timer.periodic(
      const Duration(seconds: 20),
      (_) => setState(() => _now = DateTime.now()),
    );
  }

  @override
  void dispose() {
    _hide?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  /// Shows the controls and hides them again after a while.
  void _arm() {
    _hide?.cancel();
    _hide = Timer(AppTokens.sleepControlsFor, () {
      if (mounted) setState(() => _controls = false);
    });
  }

  void _show() {
    setState(() => _controls = true);
    _arm();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(recitationControllerProvider.select((state) => state.isActive), (
      _,
      active,
    ) {
      if (!active) Navigator.of(context).maybePop();
    });
    final l10n = context.l10n;
    // Always the black paper, so nothing bright shows in a dark room.
    final theme = AppTheme.of(AppPaper.black, AppAccent.gold);
    final scheme = theme.colorScheme;
    final item = ref.watch(
      recitationControllerProvider.select((state) => state.item),
    );
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final basmala = ref.watch(
      recitationControllerProvider.select((state) => state.basmalaPlaying),
    );
    final istiadha = ref.watch(
      recitationControllerProvider.select((state) => state.istiadhaPlaying),
    );
    final sleep = ref.watch(
      recitationControllerProvider.select((state) => state.sleep),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final words = PlayerWords.watch(context, ref);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final dim = scheme.onSurface.withValues(alpha: AppTokens.sleepDimOpacity);
    final faint = scheme.onSurface.withValues(
      alpha: AppTokens.sleepFaintOpacity,
    );
    final remaining = sleep?.remaining;
    final big = remaining != null
        ? sleepClock(remaining, digits)
        : digits(
            MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay.fromDateTime(_now),
              alwaysUse24HourFormat: true,
            ),
          );
    final playing = status == RecitationStatus.playing;
    final loading = status == RecitationStatus.loading;
    final soft = IconButton.styleFrom(
      minimumSize: const Size.square(AppTokens.sleepPlayButton),
      backgroundColor: scheme.onSurface.withValues(
        alpha: AppTokens.sleepButtonOpacity,
      ),
      foregroundColor: dim,
      disabledBackgroundColor: scheme.onSurface.withValues(
        alpha: AppTokens.sleepButtonOpacity,
      ),
      disabledForegroundColor: dim,
    );
    return Theme(
      data: theme,
      child: KeepScreenAwake(
        child: Scaffold(
          backgroundColor: scheme.surface,
          body: Semantics(
            hint: l10n.playerSleepTapHint,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _show,
              child: SafeArea(
                child: Stack(
                  children: [
                    Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsetsDirectional.all(
                          AppTokens.gutterWide,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Builder(
                              // Under the dark theme, for the sheet to be dark.
                              builder: (context) => InkWell(
                                key: const ValueKey('sleep-time'),
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusCard,
                                ),
                                // The first tap in the dark only brings the controls.
                                onTap: _controls
                                    ? () => showSleepTimerSheet(
                                        context,
                                        onSleepScreen: true,
                                      )
                                    : _show,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.all(
                                    AppTokens.spaceMedium,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        big,
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.displayLarge
                                            ?.copyWith(color: dim),
                                      ),
                                      if (sleep != null)
                                        Text(
                                          sleepChipText(context, sleep, digits),
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(color: dim),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTokens.spaceLarge),
                            if (item != null) ...[
                              Text(
                                words.surah(item),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: faint,
                                ),
                              ),
                              Text(
                                [
                                  words.place(
                                    item,
                                    basmala: basmala,
                                    istiadha: istiadha,
                                  ),
                                  item.reciter.name(
                                    Localizations.localeOf(context)
                                        .languageCode,
                                  ),
                                ].join(' · '),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: faint,
                                ),
                              ),
                            ],
                            const SizedBox(height: AppTokens.spaceSection),
                            AnimatedOpacity(
                              opacity: _controls ? 1 : 0,
                              duration: reduce
                                  ? Duration.zero
                                  : const Duration(milliseconds: 250),
                              child: IgnorePointer(
                                ignoring: !_controls,
                                child: ExcludeSemantics(
                                  excluding: !_controls,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: loading
                                            ? l10n.recBarLoading
                                            : playing
                                            ? l10n.recBarPause
                                            : l10n.recBarPlay,
                                        style: soft,
                                        onPressed: loading
                                            ? null
                                            : () {
                                                playing
                                                    ? controller.pause()
                                                    : controller.resume();
                                                _arm();
                                              },
                                        icon: loading
                                            ? SizedBox.square(
                                                dimension: AppTokens.iconMedium,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: AppTokens
                                                          .barProgressHeight,
                                                      color: dim,
                                                    ),
                                              )
                                            : Icon(
                                                playing
                                                    ? Icons.pause_rounded
                                                    : Icons.play_arrow_rounded,
                                                size: AppTokens.iconMedium * 2,
                                              ),
                                      ),
                                      if (sleep != null)
                                        Padding(
                                          padding:
                                              const EdgeInsetsDirectional.only(
                                                top: AppTokens.spaceMedium,
                                              ),
                                          child: TextButton(
                                            style: TextButton.styleFrom(
                                              minimumSize: const Size.square(
                                                AppTokens.minTarget,
                                              ),
                                              foregroundColor: dim,
                                            ),
                                            onPressed:
                                                controller.cancelSleepTimer,
                                            child: Text(l10n.playerSleepStop),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      top: AppTokens.spaceSmall,
                      start: AppTokens.spaceSmall,
                      child: AnimatedOpacity(
                        opacity: _controls ? 1 : 0,
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 250),
                        child: IgnorePointer(
                          ignoring: !_controls,
                          child: ExcludeSemantics(
                            excluding: !_controls,
                            child: IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .backButtonTooltip,
                              style: IconButton.styleFrom(
                                minimumSize: const Size.square(
                                  AppTokens.minTarget,
                                ),
                                foregroundColor: dim,
                              ),
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const BackButtonIcon(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
