import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/domain/ayah_range.dart';
import '../../quran_text/presentation/ayah_range_field.dart';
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
    final editor = ref.read(videoEditorProvider(start).notifier);
    final edition = MushafEditions.byId(design.editionId)!;
    final texts = ref.watch(editionTextsProvider(edition)).value;
    final made = ref.watch(madeVideosProvider).value ?? const [];
    final drafts = ref.watch(videoDraftsProvider).value ?? const [];
    if (texts == null) return const SizedBox.shrink();
    final AyahRange(start: from, end: to) = design.range;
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
        AyahRangeField(
          text: texts,
          range: design.range,
          limit: videoAyahLimit,
          onChanged: (range) => editor.change((d) => d.copyWith(range: range)),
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
        if (drafts.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.videoDrafts),
          VideoDraftsStrip(drafts: drafts),
        ],
        if (made.isNotEmpty) ...[
          const SizedBox(height: AppTokens.spaceLarge),
          AppSectionHeader(title: l10n.videoRecent),
          MadeVideosStrip(videos: made),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              key: const ValueKey('videoStorageLink'),
              onPressed: () => unawaited(
                context.push(AppRoute.recitationStorageVideos.path),
              ),
              icon: const Icon(Icons.folder_open_outlined),
              label: Text(l10n.recStorageLink),
            ),
          ),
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
