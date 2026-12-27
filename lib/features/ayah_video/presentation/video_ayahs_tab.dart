import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../settings/application/digits_provider.dart';
import '../application/ayah_video_providers.dart';
import '../application/video_editor.dart';
import '../domain/ayah_video.dart';
import '../domain/video_phrases.dart';
import 'made_videos.dart';

/// Chooses the ayahs: one more or less at either end, and where in them the
/// video starts and stops. The videos made before are under it.
class VideoAyahsTab extends ConsumerWidget {
  /// Creates the tab of [start]'s [design].
  const VideoAyahsTab({super.key, required this.start, required this.design});

  /// The editor.
  final VideoStart start;

  /// The video now.
  final AyahVideoDesign design;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final editor = ref.read(videoEditorProvider(start).notifier);
    final edition = MushafEditions.byId(design.editionId)!;
    final texts = ref.watch(editionTextsProvider(edition)).value;
    final made = ref.watch(madeVideosProvider).value ?? const [];
    if (texts == null) return const SizedBox.shrink();
    final order = AyahOrder.of(texts);
    final AyahRange(start: from, end: to) = design.range;
    String name(AyahRef ayah) =>
        '${texts.metadata.surah(ayah.surah).nameIn(l10n.localeName)} '
        '${digits(ayah.ayah)}';
    void moveStart(int by) => editor.change(
      (d) => d.copyWith(
        range: order.moveStart(
          d.range,
          order.step(d.range.start, by),
          limit: videoAyahLimit,
        ),
      ),
    );
    void moveEnd(int by) => editor.change(
      (d) => d.copyWith(
        range: order.moveEnd(
          d.range,
          order.step(d.range.end, by),
          limit: videoAyahLimit,
        ),
      ),
    );
    List<String> words(AyahRef ayah) =>
        ref
            .watch(
              videoWordsProvider((editionId: design.editionId, ayah: ayah)),
            )
            .value ??
        const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
          child: Column(
            children: [
              AppStepper(
                key: const ValueKey('videoFrom'),
                label: '${l10n.shareFrom} ${name(from)}',
                decreaseLabel: l10n.previousAyah,
                increaseLabel: l10n.nextAyah,
                onDecrease: order.indexOf(from) > 0
                    ? () => moveStart(-1)
                    : null,
                onIncrease: order.indexOf(from) < order.total - 1
                    ? () => moveStart(1)
                    : null,
              ),
              AppStepper(
                key: const ValueKey('videoTo'),
                label: '${l10n.shareTo} ${name(to)}',
                decreaseLabel: l10n.previousAyah,
                increaseLabel: l10n.nextAyah,
                onDecrease: order.indexOf(to) > 0 ? () => moveEnd(-1) : null,
                onIncrease: order.indexOf(to) < order.total - 1
                    ? () => moveEnd(1)
                    : null,
              ),
            ],
          ),
        ),
        _Cut(
          design: design,
          first: words(from),
          last: words(to),
          fontFamily: texts.fontFamily,
          onChanged: (firstWord, lastWord) => editor.change(
            (d) => d.copyWith(firstWord: firstWord, lastWord: () => lastWord),
          ),
        ),
        if (made.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.videoRecent),
          MadeVideosStrip(videos: made),
        ],
      ],
    );
  }
}

/// Cuts the video where a reciter may stop; nothing when the ayahs have no
/// such place.
class _Cut extends ConsumerWidget {
  const _Cut({
    required this.design,
    required this.first,
    required this.last,
    required this.fontFamily,
    required this.onChanged,
  });

  final AyahVideoDesign design;

  /// The words of the first ayah.
  final List<String> first;

  /// The words of the last.
  final List<String> last;

  final String fontFamily;
  final void Function(int firstWord, int? lastWord) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final starts = videoPhrases(first);
    final ends = videoPhrases(last);
    // An ayah just added has no words for a moment.
    if (starts.isEmpty || ends.isEmpty) return const SizedBox.shrink();
    if (starts.length < 2 && ends.length < 2) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final one = design.range.isSingle;
    final lastWord = design.lastWord ?? last.length - 1;
    final from = starts
        .indexWhere((phrase) => phrase.to > design.firstWord)
        .clamp(0, starts.length - 1);
    final to = ends
        .indexWhere((phrase) => phrase.to > lastWord)
        .clamp(0, ends.length - 1);
    void set({int? start, int? stop}) {
      final end = ends[stop ?? to];
      onChanged(
        starts[start ?? from].from,
        end.to == last.length ? null : end.to - 1,
      );
    }

    // The words said at each end, for they are what is being chosen.
    String said(List<String> words, int start, int end) =>
        words.sublist(start, end).take(4).join(' ');
    final style = theme.textTheme.titleMedium?.copyWith(fontFamily: fontFamily);
    Widget end({
      required Key key,
      required String title,
      required String words,
      required String less,
      required String more,
      required VoidCallback? onLess,
      required VoidCallback? onMore,
    }) => Column(
      children: [
        AppStepper(
          key: key,
          label: title,
          decreaseLabel: less,
          increaseLabel: more,
          onDecrease: onLess,
          onIncrease: onMore,
        ),
        Text(
          words,
          style: style,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    final stopped = ends[to];
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppTokens.spaceLarge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(title: l10n.videoCutTitle),
          AppCard(
            padding: const EdgeInsetsDirectional.all(AppTokens.spaceSmall),
            child: Column(
              spacing: AppTokens.spaceSmall,
              children: [
                if (starts.length > 1)
                  end(
                    key: const ValueKey('videoStartsAt'),
                    title: l10n.videoStartsAt,
                    words: said(first, starts[from].from, starts[from].to),
                    less: l10n.videoStartLess,
                    more: l10n.videoStartMore,
                    onLess: from > 0 ? () => set(start: from - 1) : null,
                    onMore: from < (one ? to : starts.length - 1)
                        ? () => set(start: from + 1)
                        : null,
                  ),
                if (ends.length > 1)
                  end(
                    key: const ValueKey('videoStopsAt'),
                    title: l10n.videoStopsAt,
                    words: said(
                      last,
                      stopped.to - 4 < stopped.from
                          ? stopped.from
                          : stopped.to - 4,
                      stopped.to,
                    ),
                    less: l10n.videoEndLess,
                    more: l10n.videoEndMore,
                    onLess: to > (one ? from : 0)
                        ? () => set(stop: to - 1)
                        : null,
                    onMore: to < ends.length - 1
                        ? () => set(stop: to + 1)
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
