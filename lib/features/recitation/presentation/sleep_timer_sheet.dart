import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/time/clock_text.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_snack_bar.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/application/digits_provider.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import '../domain/sleep_timer.dart';

/// Opens the sleep timer sheet over [context]'s screen.
Future<void> showSleepTimerSheet(BuildContext context) => AppSheet.show<void>(
  context: context,
  builder: (_) => const SleepTimerSheet(),
);

/// A remaining time as «٢٠:٠٥», or «١:٠٠:٠٥» from an hour.
String sleepClock(Duration value, String Function(String) digits) =>
    digits(clockText(value));

/// What a timer waits for, in words: «٢٠ دقيقة», «حتى نهاية السورة».
String sleepSpecName(
  AppLocalizations l10n,
  SleepTimerSpec spec,
  String Function(String) digits,
) => switch (spec.kind) {
  SleepTimerKind.minutes => l10n.playerSleepMinutes(digits('${spec.minutes}')),
  SleepTimerKind.endOfSurah => l10n.playerSleepEndOfSurah,
  SleepTimerKind.endOfJuz => l10n.playerSleepEndOfJuz,
};

/// The short form for a chip: «٢٠ د», «نهاية السورة».
String sleepChipText(
  AppLocalizations l10n,
  SleepTimerState sleep,
  String Function(String) digits,
) => switch (sleep.spec.kind) {
  SleepTimerKind.minutes => l10n.playerSleepChipMinutes(
    digits('${((sleep.remaining?.inSeconds ?? 0) / 60).ceil()}'),
  ),
  SleepTimerKind.endOfSurah => l10n.playerSleepChipSurah,
  SleepTimerKind.endOfJuz => l10n.playerSleepChipJuz,
};

/// A small «🌙 ٢٠ د» tag shown while a sleep timer runs; nothing otherwise.
/// With [onTap] it is a button of 48 dp that opens the sleep sheet.
class SleepTimerChip extends ConsumerWidget {
  /// Creates the chip.
  const SleepTimerChip({super.key, this.onTap});

  /// What a tap does; null for a plain tag.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(featuresProvider).has(AppFeature.sleepTimer)) {
      return const SizedBox.shrink();
    }
    final sleep = ref.watch(
      recitationControllerProvider.select((s) => s.sleep),
    );
    if (sleep == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = sleepChipText(l10n, sleep, digits);
    final body = Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppTokens.spaceMedium,
        vertical: AppTokens.spaceSmall,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bedtime_rounded,
            size: AppTokens.iconSmall + AppTokens.spaceSmall,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: AppTokens.tagGap),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      label: '${l10n.playerSleep}: $text',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: scheme.secondaryContainer,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? body
            : InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppTokens.minTarget,
                  ),
                  child: Center(widthFactor: 1, child: body),
                ),
              ),
      ),
    );
  }
}

/// The sleep timer's choices: a few minutes, the end of the surah or the
/// juz; while one runs, the time left, more time, cancel; and the way to the
/// sleep screen. A choice starts at one tap and closes the sheet with a
/// word of confirmation.
///
/// A timer needs something to stop: with nothing queued, a choice first goes
/// on from the last played (al-Fatiha when nothing was). When that cannot
/// play, it says so and sets no timer.
class SleepTimerSheet extends ConsumerWidget {
  /// Creates the sheet.
  const SleepTimerSheet({super.key});

  /// The minutes offered.
  static const List<int> minuteChoices = <int>[10, 20, 30, 60];

  /// What «+» adds to a running timer.
  static const Duration extendBy = Duration(minutes: 10);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(displayDigitsFormatterProvider);
    final sleep = ref.watch(
      recitationControllerProvider.select((s) => s.sleep),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final router = GoRouter.maybeOf(context);

    Future<void> start(SleepTimerSpec spec) async {
      // Taken before the sheet closes, which takes its `ref` with it.
      final container = ProviderScope.containerOf(context, listen: false);
      RecitationState now() => container.read(recitationControllerProvider);
      final saved = now().item != null
          ? null
          : ref
                .read(lastPlayedProvider.future)
                .then((value) => value, onError: (Object _) => null);
      Navigator.of(context).pop();
      if (saved != null) {
        if (await saved == null) {
          await controller.playSurah(1);
        } else {
          await controller.resumeLastPlayed();
        }
      }
      if (now().item == null || now().status == RecitationStatus.error) {
        messenger?.showSnackBar(AppSnackBar(l10n.recBarErrorOther));
        return;
      }
      unawaited(controller.startSleepTimer(spec));
      messenger?.showSnackBar(
        AppSnackBar(l10n.playerSleepSet(sleepSpecName(l10n, spec, digits))),
      );
    }

    Widget choice(SleepTimerSpec spec) {
      final chosen = sleep?.spec == spec;
      final label = Text(
        sleepSpecName(l10n, spec, digits),
        textAlign: TextAlign.center,
      );
      final style = FilledButton.styleFrom(
        minimumSize: const Size(AppTokens.minTarget, AppTokens.playButton),
      );
      return Semantics(
        selected: chosen,
        child: chosen
            ? FilledButton.icon(
                style: style,
                onPressed: () => start(spec),
                icon: const Icon(Icons.check_rounded),
                label: label,
              )
            : FilledButton.tonal(
                style: style,
                onPressed: () => start(spec),
                child: label,
              ),
      );
    }

    final choices = <SleepTimerSpec>[
      for (final m in minuteChoices) SleepTimerSpec.minutes(m),
      SleepTimerSpec.endOfSurah,
      SleepTimerSpec.endOfJuz,
    ];
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.spaceLarge,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.playerSleep, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          if (sleep != null) ...[
            _Running(
              sleep: sleep,
              digits: digits,
              onExtend: () => controller.extendSleepTimer(extendBy),
              onCancel: () {
                controller.cancelSleepTimer();
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: AppTokens.spaceMedium),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 420 ? 3 : 2;
              final width =
                  (constraints.maxWidth -
                      AppTokens.spaceSmall * (columns - 1)) /
                  columns;
              return Wrap(
                spacing: AppTokens.spaceSmall,
                runSpacing: AppTokens.spaceSmall,
                children: [
                  for (final spec in choices)
                    SizedBox(width: width, child: choice(spec)),
                ],
              );
            },
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.playButton),
            ),
            onPressed: () {
              Navigator.of(context).pop();
              router?.push(AppRoute.listenSleep.path);
            },
            icon: const Icon(Icons.bedtime_outlined),
            label: Text(l10n.playerSleepScreen),
          ),
        ],
      ),
    );
  }
}

/// The running timer: the time left, more time, and cancel.
class _Running extends StatelessWidget {
  const _Running({
    required this.sleep,
    required this.digits,
    required this.onExtend,
    required this.onCancel,
  });

  final SleepTimerState sleep;
  final String Function(String) digits;
  final VoidCallback onExtend;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final remaining = sleep.remaining;
    final String status;
    if (remaining != null) {
      status = l10n.playerSleepRemaining(sleepClock(remaining, digits));
    } else if (sleep.endsAfterItem) {
      status = l10n.playerSleepLastAyah;
    } else {
      status = sleepSpecName(l10n, sleep.spec, digits);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            status,
            style: theme.textTheme.titleMedium?.copyWith(color: scheme.primary),
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        Wrap(
          spacing: AppTokens.spaceSmall,
          runSpacing: AppTokens.spaceSmall,
          children: [
            if (remaining != null)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: onExtend,
                child: Text(l10n.playerSleepExtend(digits('10'))),
              ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.square(AppTokens.minTarget),
                foregroundColor: scheme.error,
              ),
              onPressed: onCancel,
              child: Text(l10n.playerSleepCancel),
            ),
          ],
        ),
      ],
    );
  }
}
