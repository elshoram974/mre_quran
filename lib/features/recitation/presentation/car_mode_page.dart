import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/queue_timeline.dart';
import 'player_controls.dart';

/// The Listen tab made for a driver: a few huge buttons and big words, the
/// screen kept awake. In portrait the controls stack under the name; in
/// landscape they sit beside it. It scrolls only when the person's text size
/// leaves no room for it all.
class CarModePage extends ConsumerWidget {
  /// Creates the page.
  const CarModePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final hasItem = ref.watch(
      recitationControllerProvider.select((s) => s.item != null),
    );
    final loading = ref.watch(
      recitationControllerProvider.select(
        (s) => s.status == RecitationStatus.loading,
      ),
    );
    return Scaffold(
      backgroundColor: scheme.surface,
      body: KeepScreenAwake(
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppTokens.gutterCompact,
                    AppTokens.minTarget + AppTokens.spaceSmall,
                    AppTokens.gutterCompact,
                    AppTokens.gutterCompact,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) => CustomScrollView(
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: hasItem
                              ? _Player(
                                  landscape:
                                      constraints.maxWidth >
                                      constraints.maxHeight,
                                )
                              : _IdleButton(busy: loading),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: AppTokens.spaceSmall,
                start: AppTokens.spaceSmall,
                child: IconButton.filledTonal(
                  tooltip: context.l10n.listenCarExit,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(AppTokens.minTarget),
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A button as big as the screen allows: what to do when nothing plays.
class _IdleButton extends ConsumerWidget {
  const _IdleButton({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasLast = ref.watch(lastPlayedProvider).value != null;
    final controller = ref.read(recitationControllerProvider.notifier);
    final label = hasLast ? l10n.listenCarResume : l10n.listenCarStart;
    void start() =>
        hasLast ? controller.resumeLastPlayed() : controller.playSurah(1);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: busy ? null : start,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppTokens.carButton),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          ),
        ),
        onPressed: busy ? null : start,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            busy
                ? SizedBox.square(
                    dimension: AppTokens.carIcon,
                    child: CircularProgressIndicator(
                      strokeWidth: AppTokens.spaceSmall,
                      color: theme.colorScheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.play_arrow_rounded, size: AppTokens.carIcon),
            const SizedBox(height: AppTokens.spaceMedium),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The name, the place and the controls of what plays.
class _Player extends StatelessWidget {
  const _Player({required this.landscape});

  final bool landscape;

  @override
  Widget build(BuildContext context) {
    const info = _Info();
    const controls = _Controls();
    if (landscape) {
      return const Row(
        children: [
          Expanded(child: info),
          SizedBox(width: AppTokens.spaceLarge),
          Expanded(child: controls),
        ],
      );
    }
    return const Column(
      children: [
        Expanded(child: info),
        SizedBox(height: AppTokens.spaceMedium),
        controls,
      ],
    );
  }
}

/// The surah in very large letters, the ayah and the reciter under it.
class _Info extends ConsumerWidget {
  const _Info();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = ref.watch(recitationControllerProvider.select((s) => s.item));
    if (item == null) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final l10n = context.l10n;
    final surah = ref
        .watch(quranMetadataProvider)
        .value
        ?.surahs[item.surah - 1]
        .nameIn(language);
    final ayah =
        ref.watch(recitationControllerProvider.select((s) => s.istiadhaPlaying))
        ? l10n.istiadhaName
        : ref.watch(
            recitationControllerProvider.select((s) => s.basmalaPlaying),
          )
        ? l10n.basmalaName
        : l10n.listenRangeAyah(digits(item.ayah));
    final reciter = item.reciter.name(language);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // The name is never broken inside a word: a long one in very large
          // text is drawn as wide as the screen.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              surah ?? digits(item.surah),
              textAlign: TextAlign.center,
              style: theme.textTheme.displayMedium?.copyWith(
                color: scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(
            ayah,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: scheme.onSurface,
            ),
          ),
          Text(
            reciter,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Past this text scale the controls reflow.
const double _largeTextScale = 1.3;

/// Play and pause in the middle, the ayah before and after at its sides, and
/// the two skips under it.
class _Controls extends ConsumerWidget {
  const _Controls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final controller = ref.read(recitationControllerProvider.notifier);
    final status = ref.watch(
      recitationControllerProvider.select((s) => s.status),
    );
    final (chosen, bySurah) = ref.watch(
      recitationPrefsProvider.select(
        (p) => (p.value?.skipSeconds, p.value?.stepBySurah ?? false),
      ),
    );
    final jump = chosen == null ? recitationSkip : Duration(seconds: chosen);
    final seconds = digits(jump.inSeconds);
    Future<void> skip(Duration by) async {
      final at = ref.read(recitationControllerProvider).queuePosition + by;
      await controller.seekInQueue(at < Duration.zero ? Duration.zero : at);
    }

    final previous = _CarButton(
      key: const ValueKey('carPrevious'),
      icon: playerPreviousIcon(context),
      label: bySurah ? l10n.playerPreviousSurah : l10n.recBarPrevious,
      onPressed: bySurah ? controller.previousSection : controller.previous,
    );
    final next = _CarButton(
      key: const ValueKey('carNext'),
      icon: playerNextIcon(context),
      label: bySurah ? l10n.playerNextSurah : l10n.recBarNext,
      onPressed: bySurah ? controller.nextSection : controller.next,
    );
    final play = PlayerPlayPause(status: status, size: AppTokens.carPlay);
    // Large words need the whole width: play goes above the two steps.
    final large = MediaQuery.textScalerOf(context).scale(1) > _largeTextScale;

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large) ...[
          Center(child: play),
          const SizedBox(height: AppTokens.spaceSmall),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: previous),
            const SizedBox(width: AppTokens.spaceSmall),
            if (!large) ...[play, const SizedBox(width: AppTokens.spaceSmall)],
            Expanded(child: next),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        Row(
          children: [
            Expanded(
              child: _CarButton(
                key: const ValueKey('carBack'),
                label: l10n.listenCarBack(seconds),
                spoken: l10n.listenCarBackSpoken(jump.inSeconds, seconds),
                onPressed: () => skip(-jump),
              ),
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: _CarButton(
                key: const ValueKey('carForward'),
                label: l10n.listenCarForward(seconds),
                spoken: l10n.listenCarForwardSpoken(jump.inSeconds, seconds),
                onPressed: () => skip(jump),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A big tonal button: an icon over a short word, at least [AppTokens.carButton]
/// high.
class _CarButton extends StatelessWidget {
  const _CarButton({
    super.key,
    this.icon,
    required this.label,
    this.spoken,
    required this.onPressed,
  });

  final IconData? icon;
  final String label;
  final String? spoken;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: spoken ?? label,
      excludeSemantics: true,
      onTap: onPressed,
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          minimumSize: const Size(AppTokens.carButton, AppTokens.carButton),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.spaceSmall,
            vertical: AppTokens.spaceSmall,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          ),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) Icon(icon, size: AppTokens.carIcon / 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: icon == null
                  ? theme.textTheme.headlineSmall
                  : theme.textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
