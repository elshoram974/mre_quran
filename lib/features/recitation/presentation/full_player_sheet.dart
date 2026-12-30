import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../mushaf/presentation/ayah_share_sheet.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../mushaf/presentation/show_recited.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../domain/qiraa.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';
import 'add_playing_to_playlist.dart';
import 'keep_heard.dart';
import 'player_controls.dart';
import 'player_playlist.dart';
import 'player_queue_row.dart';
import 'player_words.dart';
import 'queue_seek_bar.dart';
import 'sleep_timer_sheet.dart';
import 'recitation_bar.dart';

/// Opens the full player over [context]'s screen.
Future<void> showFullPlayer(BuildContext context) => AppSheet.showFilling<void>(
  context: context,
  builder: (_, scroll) => FullPlayerSheet(scroll: scroll),
  initialSize: 0.9,
);

/// The full player: what is playing, the reciter, the playlist, and the
/// controls pinned at the foot, where a thumb reaches them.
///
/// The words, the reciter and the playlist scroll; the progress of the current
/// ayah, previous, play or pause, next, repeat, speed and stop stay at the
/// bottom. It closes by itself when the recitation stops.
class FullPlayerSheet extends ConsumerWidget {
  /// Creates the sheet; [scroll] is the filling sheet's scroll controller,
  /// given to the part that scrolls.
  const FullPlayerSheet({super.key, required this.scroll});

  /// The sheet's scroll controller.
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(recitationControllerProvider.select((state) => state.isActive), (
      _,
      active,
    ) {
      if (!active) Navigator.of(context).maybePop();
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppTokens.fullPlayerMaxWidth,
              ),
              child: CustomScrollView(
                controller: scroll,
                slivers: const [
                  SliverToBoxAdapter(child: _Header()),
                  _Queue(),
                ],
              ),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.fullPlayerMaxWidth,
            ),
            child: const _Controls(),
          ),
        ),
      ],
    );
  }
}

const EdgeInsetsDirectional _gutter = EdgeInsetsDirectional.symmetric(
  horizontal: AppTokens.gutterCompact,
);

/// Surah, ayah and juz, the playlist's name, the reciter, and a failure.
class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = ref.watch(
      recitationControllerProvider.select((state) => state.item),
    );
    // A playlist has its own card, under this.
    final title = ref.watch(
      recitationControllerProvider.select(
        (state) => state.queue.playlistId == null ? state.queue.title : null,
      ),
    );
    final error = ref.watch(
      recitationControllerProvider.select(
        (state) => state.status == RecitationStatus.error ? state.error : null,
      ),
    );
    final Reciter current = ref.watch(currentReciterProvider);
    final Reciter reciter = item?.reciter ?? current;
    final words = PlayerWords.watch(context, ref);
    final basmala = ref.watch(
      recitationControllerProvider.select((state) => state.basmalaPlaying),
    );
    final istiadha = ref.watch(
      recitationControllerProvider.select((state) => state.istiadhaPlaying),
    );
    final detail = item == null
        ? ''
        : <String?>[
            words.place(item, basmala: basmala, istiadha: istiadha),
            words.juz(item),
          ].nonNulls.join(' · ');
    return Padding(
      padding: _gutter.add(
        const EdgeInsetsDirectional.only(top: AppTokens.spaceSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              item == null ? '' : words.surah(item),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (detail.isNotEmpty)
            Text(
              detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppTokens.spaceHairline,
              ),
              child: Text(
                l10n.playerPlaylistName(title),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: AppTokens.spaceMedium),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: AppTokens.spaceSmall,
                    runSpacing: AppTokens.spaceSmall,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      RecitationReciterChip(reciter: reciter),
                      const KeepHeardChip(),
                      SleepTimerChip(onTap: () => showSleepTimerSheet(context)),
                    ],
                  ),
                ),
              ),
              const AddPlayingButton(),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.square(AppTokens.minTarget),
            ),
            onPressed: () {
              unawaited(showRecitedInMushaf(context, ref));
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(l10n.playerFollowInMushaf),
          ),
          if (error != null) ...[
            const SizedBox(height: AppTokens.spaceMedium),
            AppNotice(playerErrorMessage(l10n, error), error: true),
            const SizedBox(height: AppTokens.spaceSmall),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: ref
                    .read(recitationControllerProvider.notifier)
                    .resume,
                child: Text(l10n.recBarRetry),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// What is played from here on: a playlist by its passages, anything else by
/// its surahs, with the ayahs of the one being heard behind a button.
class _Queue extends ConsumerStatefulWidget {
  const _Queue();

  @override
  ConsumerState<_Queue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<_Queue> {
  bool _ayahs = false;

  void _toggle() => setState(() => _ayahs = !_ayahs);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final queue = ref.watch(
      recitationControllerProvider.select((state) => state.queue),
    );
    final playlist = queue.playlistId != null;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: _gutter.add(
              const EdgeInsetsDirectional.only(
                top: AppTokens.spaceLarge,
                bottom: AppTokens.spaceSmall,
              ),
            ),
            child: playlist
                ? PlayerPlaylistCard(
                    queue: queue,
                    onOpen: () => Navigator.of(context).pop(),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l10n.playerQueue,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        key: const ValueKey('player-ayahs'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size.square(AppTokens.minTarget),
                        ),
                        onPressed: _toggle,
                        icon: Icon(
                          _ayahs
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                        label: Text(
                          _ayahs
                              ? l10n.playerQueueHideAyahs
                              : l10n.playerQueueAyahs,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (playlist)
          PlayerPlaylistEntries(queue: queue)
        else
          _Surahs(queue: queue, ayahs: _ayahs, onCurrent: _toggle),
      ],
    );
  }
}

/// The surahs from the one being heard on, each with its length, and with
/// [ayahs] the ayahs left of this one under it; then the surah that follows,
/// for a listening that goes on. Built as they scroll into view.
class _Surahs extends ConsumerWidget {
  const _Surahs({
    required this.queue,
    required this.ayahs,
    required this.onCurrent,
  });

  final RecitationQueue queue;
  final bool ayahs;

  /// What a tap on the surah being heard does.
  final VoidCallback onCurrent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (index, timeline, goesOn) = ref.watch(
      recitationControllerProvider.select(
        (s) => (
          s.index,
          s.timeline,
          s.queue.continuesToNextSurah &&
              s.repeatQueue == RecitationState.defaultRepeatQueue &&
              (s.sleep == null || !s.sleep!.estimated),
        ),
      ),
    );
    final auto = ref.watch(
      recitationPrefsProvider.select((p) => p.value?.autoNextSurah ?? true),
    );
    final words = PlayerWords.watch(context, ref);
    final controller = ref.read(recitationControllerProvider.notifier);
    final items = queue.items;
    if (index < 0 || index >= items.length) return const SliverToBoxAdapter();
    final surahs = _surahsOf(queue);
    final now = surahs.indexWhere((s) => index <= s.last);
    final left = surahs.sublist(now);
    final inside = ayahs ? left.first.last - index : 0;
    final after = items.last.surah + 1;
    final next = goesOn && auto && after <= words.surahCount ? after : null;
    return SliverList.builder(
      itemCount: left.length + inside + (next == null ? 0 : 1),
      itemBuilder: (context, i) {
        if (i > 0 && i <= inside) {
          final at = index + i;
          return PlayerQueueRow(
            key: ValueKey<int>(at),
            title: words.part(items[at]),
            current: false,
            onTap: () => controller.jumpTo(at),
          );
        }
        final which = i == 0 ? 0 : i - inside;
        if (which == left.length) {
          return PlayerQueueRow(
            key: const ValueKey('player-next-surah'),
            title: context.l10n.playerQueueNext(words.surahNamed(next!)),
            current: false,
            onTap: controller.nextSection,
          );
        }
        final surah = left[which];
        // The bar already says how long the one being heard is.
        final length = which > 0 && surah.last < timeline.length
            ? timeline.offsetOf(surah.last) +
                  timeline.lengthOf(surah.last) -
                  timeline.offsetOf(surah.first)
            : null;
        return PlayerQueueRow(
          key: ValueKey('player-surah-${surah.first}'),
          title: words.surah(items[surah.first]),
          detail: which == 0 ? words.place(items[index]) : null,
          trailing: length == null ? null : words.time(length),
          current: which == 0,
          onTap: which == 0 ? onCurrent : () => controller.jumpTo(surah.first),
        );
      },
    );
  }
}

/// The runs of one surah in [queue], in the order they are heard.
List<({int first, int last})> _surahsOf(RecitationQueue queue) {
  final items = queue.items;
  final out = <({int first, int last})>[];
  for (var i = 0; i < items.length;) {
    var last = i;
    while (last + 1 < items.length && items[last + 1].surah == items[i].surah) {
      last++;
    }
    out.add((first: i, last: last));
    i = last + 1;
  }
  return out;
}

/// The controls pinned at the foot: progress, transport, repeat, speed, stop.
class _Controls extends ConsumerWidget {
  const _Controls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final status = ref.watch(
      recitationControllerProvider.select((state) => state.status),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    return Padding(
      padding: _gutter.add(
        const EdgeInsetsDirectional.only(
          top: AppTokens.spaceSmall,
          bottom: AppTokens.spaceMedium,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const QueueSeekBar(),
          PlayerTransport(
            status: status,
            playSize: AppTokens.fullPlayButton,
            stepIconSize: AppTokens.playerStepIcon,
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppTokens.spaceSmall,
            children: [
              const RecitationRepeatButton(),
              const RecitationSpeedButton(),
              IconButton(
                tooltip: l10n.playerButtons,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: () => showPlayerButtonsSheet(context),
                icon: const Icon(Icons.tune_rounded),
              ),
              if (ref.watch(featuresProvider).has(AppFeature.sleepTimer))
                IconButton(
                  tooltip: l10n.playerSleep,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(AppTokens.minTarget),
                  ),
                  onPressed: () => showSleepTimerSheet(context),
                  icon: const Icon(Icons.bedtime_outlined),
                ),
              const _ShareHeard(),
              IconButton(
                tooltip: l10n.recBarStop,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppTokens.minTarget),
                ),
                onPressed: controller.stop,
                icon: const Icon(Icons.stop_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shares what is being heard: the ayah it is at now, in the voice reading it.
class _ShareHeard extends ConsumerWidget {
  const _ShareHeard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ayah = ref.watch(currentAyahProvider);
    final edition = ref.watch(printedEditionProvider);
    final texts = ref.watch(editionTextsProvider(edition)).value;
    return IconButton(
      key: const ValueKey('playerShare'),
      tooltip: context.l10n.playerShare,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppTokens.minTarget),
      ),
      onPressed: ayah == null || texts == null
          ? null
          : () {
              // Taken as it is pressed: the voice goes on while one chooses.
              final reciter = ref
                  .read(recitationControllerProvider)
                  .item
                  ?.reciter;
              showAyahShare(
                context,
                texts,
                AyahRange.single(ayah),
                // A voice of another reading recites other words.
                reciterId: reciter?.qiraaId == Qiraa.forEdition(edition.id)?.id
                    ? reciter?.id
                    : null,
              );
            },
      icon: const Icon(Icons.ios_share_outlined),
    );
  }
}
