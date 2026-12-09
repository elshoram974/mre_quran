import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import '../data/reciters_catalogue.dart';
import '../domain/last_played.dart';
import '../domain/reciter.dart';
import 'recitation_bar.dart';
import 'player_controls.dart';

/// The top of the Listen tab: what is playing now, else where to go on from,
/// else a friendly invitation.
class ListenHeadCard extends ConsumerWidget {
  /// Creates the card.
  const ListenHeadCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasItem = ref.watch(
      recitationControllerProvider.select((s) => s.item != null),
    );
    if (hasItem) return const _NowPlayingCard();
    final starting = ref.watch(
      recitationControllerProvider.select(
        (s) => s.status == RecitationStatus.loading,
      ),
    );
    final last = ref.watch(lastPlayedProvider).value;
    if (last == null) return const _InviteCard();
    return _ContinueCard(last: last, busy: starting);
  }
}

/// "surah · ayah", or the surah alone when [ayah] is 0 (an old record).
String _place(
  BuildContext context,
  WidgetRef ref, {
  required int surah,
  required int ayah,
}) {
  final l10n = context.l10n;
  final language = Localizations.localeOf(context).languageCode;
  final digits = ref.watch(digitsFormatterProvider);
  final name = ref
      .watch(quranMetadataProvider)
      .value
      ?.surahs[surah - 1]
      .nameIn(language);
  final title = name ?? digits(surah);
  return ayah < 1 ? title : l10n.listenPlace(title, digits(ayah));
}

String _reciterName(BuildContext context, Reciter reciter) =>
    reciter.name(Localizations.localeOf(context).languageCode);

/// Nothing played yet: one line of welcome.
class _InviteCard extends StatelessWidget {
  const _InviteCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppHeroCard(
      watermark: Icons.headphones_rounded,
      child: Row(
        children: [
          const ExcludeSemantics(child: Icon(Icons.headphones_rounded)),
          const SizedBox(width: AppTokens.spaceMedium),
          Expanded(
            child: Text(
              context.l10n.listenInvite,
              style: theme.textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the person stopped, with one big button to go on.
class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.last, required this.busy});

  final LastPlayed last;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final metadata = ref.watch(quranMetadataProvider).value;
    final surahName =
        metadata?.surahs[last.surah - 1].nameIn(language) ?? '${last.surah}';
    final place = _place(context, ref, surah: last.surah, ayah: last.ayah);
    final Reciter? reciter = RecitersCatalogue.byId(last.reciterId);
    final reciterName = reciter == null ? null : _reciterName(context, reciter);
    return AppHeroCard(
      watermark: Icons.play_circle_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.listenContinueTitle,
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(surahName, style: theme.textTheme.headlineSmall),
          Text(
            reciterName == null ? place : '$place · $reciterName',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Semantics(
            button: true,
            label: l10n.listenResumeLabel(place),
            excludeSemantics: true,
            onTap: busy
                ? null
                : ref
                      .read(recitationControllerProvider.notifier)
                      .resumeLastPlayed,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTokens.playButton),
              ),
              onPressed: busy
                  ? null
                  : ref
                        .read(recitationControllerProvider.notifier)
                        .resumeLastPlayed,
              icon: busy
                  ? const SizedBox.square(
                      dimension: AppTokens.iconMedium,
                      child: CircularProgressIndicator(
                        strokeWidth: AppTokens.barProgressHeight,
                      ),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(l10n.listenResume),
            ),
          ),
        ],
      ),
    );
  }
}

/// What plays now: live play and pause, previous and next, a thin progress
/// line and the reciter.
class _NowPlayingCard extends ConsumerWidget {
  const _NowPlayingCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final item = ref.watch(recitationControllerProvider.select((s) => s.item));
    if (item == null) return const SizedBox.shrink();
    final status = ref.watch(
      recitationControllerProvider.select((s) => s.status),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final language = Localizations.localeOf(context).languageCode;
    final surahName =
        ref
            .watch(quranMetadataProvider)
            .value
            ?.surahs[item.surah - 1]
            .nameIn(language) ??
        '${item.surah}';
    final place = _place(context, ref, surah: item.surah, ayah: item.ayah);
    final loading = status == RecitationStatus.loading;
    final playing = status == RecitationStatus.playing;
    return AppHeroCard(
      watermark: Icons.graphic_eq_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.listenNowPlaying,
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(surahName, style: theme.textTheme.headlineSmall),
          Text(place, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppTokens.spaceSmall),
          const _ThinProgress(),
          const SizedBox(height: AppTokens.spaceSmall),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.recBarPrevious,
                style: _target,
                onPressed: controller.previous,
                icon: Icon(playerPreviousIcon(context)),
              ),
              const SizedBox(width: AppTokens.spaceSmall),
              IconButton.filled(
                tooltip: loading
                    ? l10n.recBarLoading
                    : playing
                    ? l10n.recBarPause
                    : l10n.recBarPlay,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.playButton),
                ),
                onPressed: loading
                    ? null
                    : playing
                    ? controller.pause
                    : controller.resume,
                icon: loading
                    ? const SizedBox.square(
                        dimension: AppTokens.iconMedium,
                        child: CircularProgressIndicator(
                          strokeWidth: AppTokens.barProgressHeight,
                        ),
                      )
                    : Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: AppTokens.iconMedium + AppTokens.spaceSmall,
                      ),
              ),
              const SizedBox(width: AppTokens.spaceSmall),
              IconButton(
                tooltip: l10n.recBarNext,
                style: _target,
                onPressed: controller.next,
                icon: Icon(playerNextIcon(context)),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Align(
            alignment: AlignmentDirectional.center,
            child: RecitationReciterChip(reciter: item.reciter),
          ),
        ],
      ),
    );
  }
}

final ButtonStyle _target = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);

/// The thin line of how far the current recording has played.
class _ThinProgress extends ConsumerWidget {
  const _ThinProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (position, duration) = ref.watch(
      recitationControllerProvider.select((s) => (s.position, s.duration)),
    );
    final total = duration?.inMilliseconds ?? 0;
    final value = total <= 0
        ? 0.0
        : (position.inMilliseconds / total).clamp(0.0, 1.0);
    return Semantics(
      label: context.l10n.recBarProgress,
      value: '${(value * 100).round()}%',
      child: LinearProgressIndicator(
        value: value,
        minHeight: AppTokens.barProgressHeight,
        borderRadius: BorderRadius.circular(AppTokens.barProgressHeight),
      ),
    );
  }
}
