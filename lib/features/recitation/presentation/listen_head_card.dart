import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_action_strip.dart';
import '../../../core/widgets/app_hero_card.dart';
import '../../mushaf/presentation/show_recited.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../settings/application/digits_provider.dart';
import '../application/last_played_provider.dart';
import '../application/playlists_providers.dart';
import '../application/recitation_controller.dart';
import '../data/reciters_catalogue.dart';
import '../domain/last_played.dart';
import '../domain/reciter.dart';
import 'add_playing_to_playlist.dart';
import 'listen_range_sheet.dart';
import 'player_controls.dart';
import 'player_playlist.dart';
import 'queue_seek_bar.dart';
import 'recitation_bar.dart';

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
    final playlist = last.playlistId == null
        ? null
        : ref.watch(playlistProvider(last.playlistId!));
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
            [
              place,
              ?reciterName,
              if (playlist != null) l10n.playerPlaylistName(playlist.name),
            ].join(' · '),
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
    final language = Localizations.localeOf(context).languageCode;
    final surahName =
        ref
            .watch(quranMetadataProvider)
            .value
            ?.surahs[item.surah - 1]
            .nameIn(language) ??
        '${item.surah}';
    final digits = ref.watch(digitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).value;
    final canAdd = ref.watch(featuresProvider).has(AppFeature.playlists);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppHeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.listenNowPlaying,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.playerButtons,
                    style: _target,
                    onPressed: () => showPlayerButtonsSheet(context),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              Text(
                surahName,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              if (item.ayah >= 1)
                Text(
                  l10n.listenRangeAyah(digits(item.ayah)),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              const SizedBox(height: AppTokens.spaceSmall),
              Center(child: RecitationReciterChip(reciter: item.reciter)),
              const Center(child: PlayingPlaylistButton()),
              const SizedBox(height: AppTokens.spaceMedium),
              const QueueSeekBar(onHero: true),
              const SizedBox(height: AppTokens.spaceSmall),
              PlayerTransport(
                status: status,
                playSize: AppTokens.fullPlayButton,
                stepIconSize: AppTokens.playerStepIcon,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        // What else is done with what is playing, side by side under it.
        AppActionStrip(
          actions: [
            AppStripAction(
              icon: Icons.menu_book_rounded,
              label: l10n.playerFollowInMushaf,
              onTap: () => unawaited(showRecitedInMushaf(context, ref)),
            ),
            AppStripAction(
              icon: Icons.linear_scale_rounded,
              label: l10n.listenPassage,
              onTap: metadata == null
                  ? null
                  : () => showListenRangeSheet(
                      context,
                      metadata.surahs[item.surah - 1],
                    ),
            ),
            if (canAdd)
              AppStripAction(
                icon: Icons.playlist_add_rounded,
                label: l10n.playlistAddShort,
                onTap: () => showAddPlayingSheet(context, ref),
              ),
          ],
        ),
      ],
    );
  }
}

final ButtonStyle _target = IconButton.styleFrom(
  minimumSize: const Size.square(AppTokens.minTarget),
);
