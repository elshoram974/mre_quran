import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../mushaf/presentation/show_recited.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/last_played_provider.dart';
import '../application/recitation_controller.dart';
import '../data/reciters_catalogue.dart';
import '../domain/last_played.dart';
import '../domain/reciter.dart';
import 'add_playing_to_playlist.dart';
import 'listen_range_sheet.dart';
import 'recitation_bar.dart';
import 'player_controls.dart';
import 'queue_seek_bar.dart';

/// Whether the Listen page is scrolled past its [ListenHeadCard], so the
/// shell shows the floating player there as on the other tabs.
final listenHeadHiddenProvider = NotifierProvider<ListenHeadHidden, bool>(
  ListenHeadHidden.new,
);

/// Holds whether the head card is out of view.
class ListenHeadHidden extends Notifier<bool> {
  @override
  bool build() => false;

  /// Records where the page's scroll left the card.
  void report({required bool hidden}) => state = hidden;
}

/// The sliver of the head card. It stays laid out when scrolled away, so its
/// height is always known, and a change of that height out of view (a surah
/// tapped far down turns the card into the player) moves the scroll with it,
/// so what is on screen stays where it is.
class ListenHeadSliver extends SingleChildRenderObjectWidget {
  /// Creates the sliver around [child].
  const ListenHeadSliver({super.key, required Widget super.child});

  @override
  RenderSliverToBoxAdapter createRenderObject(BuildContext context) =>
      _RenderListenHead();
}

class _RenderListenHead extends RenderSliverToBoxAdapter {
  double? _height;

  @override
  void performLayout() {
    super.performLayout();
    final old = _height;
    final height = child!.size.height;
    _height = height;
    if (old != null && height != old && constraints.scrollOffset >= old) {
      geometry = SliverGeometry(scrollOffsetCorrection: height - old);
    }
  }
}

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

/// A button that opens the passage sheet of [surah] (the one playing or last
/// played).
class _PassageButton extends ConsumerWidget {
  const _PassageButton({required this.surah});

  final int surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final metadata = ref.watch(quranMetadataProvider).value;
    void open() {
      if (metadata != null) {
        showListenRangeSheet(context, metadata.surahs[surah - 1]);
      }
    }

    return Semantics(
      button: true,
      label: l10n.listenPassageLabel,
      excludeSemantics: true,
      onTap: open,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          minimumSize: const Size(AppTokens.minTarget, AppTokens.minTarget),
        ),
        onPressed: open,
        icon: const Icon(Icons.linear_scale_rounded),
        label: Text(l10n.listenPassage),
      ),
    );
  }
}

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
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _PassageButton(surah: last.surah),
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
          const QueueSeekBar(onHero: true),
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
              PlayerPlayPause(status: status, size: AppTokens.playButton),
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
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSmall,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppTokens.minTarget,
                    AppTokens.minTarget,
                  ),
                ),
                onPressed: () => unawaited(showRecitedInMushaf(context, ref)),
                icon: const Icon(Icons.menu_book_rounded),
                label: Text(l10n.playerFollowInMushaf),
              ),
              RecitationReciterChip(reciter: item.reciter),
              _PassageButton(surah: item.surah),
              const AddPlayingButton(),
            ],
          ),
        ],
      ),
    );
  }
}

final ButtonStyle _target = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);
