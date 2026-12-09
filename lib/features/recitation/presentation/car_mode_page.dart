import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/keep_screen_awake.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import 'player_controls.dart';

/// How far the two skip buttons move.
const Duration carSkip = Duration(seconds: 15);

/// The Listen tab made for a driver: a few huge buttons and big words, no
/// scrolling, the screen kept awake. In portrait the controls stack under the
/// name; in landscape they sit beside it.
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
      // The screen has no scrolling and fixed big buttons, and its words are
      // already huge: past 1.5 times the person's text size the buttons would
      // have nowhere to go, so the scale stops there.
      body: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: KeepScreenAwake(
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
                    child: hasItem
                        ? const _Player()
                        : _IdleButton(busy: loading),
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
class _Player extends ConsumerWidget {
  const _Player();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = const _Info();
    final controls = const _Controls();
    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight;
        if (landscape) {
          return Row(
            children: [
              Expanded(child: info),
              const SizedBox(width: AppTokens.spaceLarge),
              Expanded(child: controls),
            ],
          );
        }
        return Column(
          children: [
            Expanded(child: info),
            const SizedBox(height: AppTokens.spaceMedium),
            controls,
          ],
        );
      },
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
    final ayah = l10n.listenRangeAyah(digits(item.ayah));
    final reciter = item.reciter.name(language);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            surah ?? digits(item.surah),
            textAlign: TextAlign.center,
            style: theme.textTheme.displayMedium?.copyWith(
              color: scheme.onSurface,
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
    final seconds = digits(carSkip.inSeconds);
    Future<void> skip(Duration by) async {
      final at = ref.read(recitationControllerProvider).queuePosition + by;
      await controller.seekInQueue(at < Duration.zero ? Duration.zero : at);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: _CarButton(
                key: const ValueKey('carPrevious'),
                icon: playerPreviousIcon(context),
                label: l10n.recBarPrevious,
                onPressed: controller.previous,
              ),
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            PlayerPlayPause(status: status, size: AppTokens.carPlay),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: _CarButton(
                key: const ValueKey('carNext'),
                icon: playerNextIcon(context),
                label: l10n.recBarNext,
                onPressed: controller.next,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        Row(
          children: [
            Expanded(
              child: _CarButton(
                key: const ValueKey('carBack'),
                label: l10n.listenCarBack(seconds),
                spoken: l10n.listenCarBackSpoken(seconds),
                onPressed: () => skip(-carSkip),
              ),
            ),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: _CarButton(
                key: const ValueKey('carForward'),
                label: l10n.listenCarForward(seconds),
                spoken: l10n.listenCarForwardSpoken(seconds),
                onPressed: () => skip(carSkip),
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
