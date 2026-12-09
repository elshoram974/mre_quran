import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_controller.dart';
import 'add_to_playlist_sheet.dart';
import 'listen_choices.dart';
import 'listen_options.dart';
import 'listen_repeat.dart';

/// Opens the «play a passage» sheet, starting on the whole of [surah]. The
/// passage may run into other surahs.
///
/// [onAddToPlaylist] is called with the first and last ayah (Hafs numbering)
/// when the person adds the passage to a playlist; by default it opens the
/// add-to-playlist sheet.
Future<void> showListenRangeSheet(
  BuildContext context,
  Surah surah, {
  void Function(AyahRef from, AyahRef to)? onAddToPlaylist,
}) => AppSheet.show<void>(
  context: context,
  builder: (_) =>
      ListenRangeSheet(surah: surah, onAddToPlaylist: onAddToPlaylist),
);

/// Choose a passage (Hafs numbering, the clips' own) and play it, or add it to
/// a playlist: where it starts (a surah and an ayah of it) and where it ends,
/// possibly in a later surah.
///
/// It starts as the whole of [surah]. The end never precedes the start:
/// moving the start past the end pushes the end along, and moving the end
/// before the start pulls the start back.
class ListenRangeSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const ListenRangeSheet({
    super.key,
    required this.surah,
    this.onAddToPlaylist,
  });

  /// The surah the passage starts as the whole of.
  final Surah surah;

  /// Called to add the passage to a playlist; null opens the default sheet.
  final void Function(AyahRef from, AyahRef to)? onAddToPlaylist;

  @override
  ConsumerState<ListenRangeSheet> createState() => _ListenRangeSheetState();
}

class _ListenRangeSheetState extends ConsumerState<ListenRangeSheet> {
  late AyahRef _from = AyahRef(widget.surah.number, 1);
  late AyahRef _to = AyahRef(widget.surah.number, widget.surah.ayahCount);
  late ListenRepeat _times = ref.read(listenPassageRepeatProvider);

  QuranMetadata get _metadata => ref.read(quranMetadataProvider).requireValue;

  int _count(int surah) => _metadata.surahs[surah - 1].ayahCount;

  void _setFrom(AyahRef from) => setState(() {
    _from = from;
    if (_to.compareTo(_from) < 0) _to = _from;
  });

  void _setTo(AyahRef to) => setState(() {
    _to = to;
    if (_to.compareTo(_from) < 0) _from = _to;
  });

  /// The ayahs from [_from] to [_to], across surahs.
  int get _length {
    if (_from.surah == _to.surah) return _to.ayah - _from.ayah + 1;
    var n = _count(_from.surah) - _from.ayah + 1;
    for (var s = _from.surah + 1; s < _to.surah; s++) {
      n += _count(s);
    }
    return n + _to.ayah;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final display = ref.watch(displayDigitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).requireValue;
    String name(int surah) => metadata.surahs[surah - 1].nameIn(language);
    final length = _length;
    final where = _from.surah != _to.surah
        ? l10n.listenSpanFromTo(
            name(_from.surah),
            digits(_from.ayah),
            name(_to.surah),
            digits(_to.ayah),
          )
        : _from.ayah == _to.ayah
        ? l10n.listenRangeAyah(digits(_from.ayah))
        : l10n.listenRangeAyahs(digits(_from.ayah), digits(_to.ayah));
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppTokens.gutterCompact,
        0,
        AppTokens.gutterCompact,
        AppTokens.spaceLarge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.listenSpanTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          _EndPicker(
            key: const ValueKey('spanFrom'),
            title: l10n.listenSpanFrom,
            at: _from,
            count: _count,
            onChanged: _setFrom,
            // A new surah starts at its first ayah.
            ayahOnNewSurah: (_) => 1,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          _EndPicker(
            key: const ValueKey('spanTo'),
            title: l10n.listenSpanTo,
            at: _to,
            count: _count,
            onChanged: _setTo,
            // A new surah ends at its last ayah.
            ayahOnNewSurah: _count,
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          Semantics(
            liveRegion: true,
            child: Text(
              '${l10n.ayahCount(length, digits(length))} · $where',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          if (ref.watch(printedEditionProvider).id != MushafEditions.hafs.id)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppTokens.spaceSmall,
              ),
              child: Text(
                l10n.listenRangeHafsNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: AppTokens.spaceMedium),
          Text(l10n.listenRepeatPassage, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppTokens.spaceSmall),
          ListenChoices<ListenRepeat>(
            value: _times,
            onChanged: (v) => setState(() => _times = v),
            choices: [
              for (final r in ListenRepeat.queueChoices)
                r.choice(l10n, display),
            ],
          ),
          const SizedBox(height: AppTokens.spaceLarge),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.playButton),
            ),
            onPressed: () {
              final controller = ref.read(
                recitationControllerProvider.notifier,
              );
              ref.read(listenPassageRepeatProvider.notifier).choose(_times);
              Navigator.of(context).pop();
              controller.playSpan(
                from: _from,
                to: _to,
                repeat: _times.queueCount,
              );
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(l10n.listenFromAyahStart),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.minTarget),
            ),
            onPressed: () {
              final add = widget.onAddToPlaylist;
              final from = _from;
              final to = _to;
              if (add != null) {
                add(from, to);
              } else {
                final navigator = Navigator.of(context);
                final root = navigator.context;
                navigator.pop();
                showAddToPlaylistSheet(root, from: from, to: to);
              }
            },
            icon: const Icon(Icons.playlist_add_rounded),
            label: Text(l10n.listenSpanAddToPlaylist),
          ),
        ],
      ),
    );
  }
}

/// One end of the passage: a surah to choose from the 114, and an ayah of it
/// by steps or a slider.
class _EndPicker extends ConsumerWidget {
  const _EndPicker({
    super.key,
    required this.title,
    required this.at,
    required this.count,
    required this.onChanged,
    required this.ayahOnNewSurah,
  });

  final String title;
  final AyahRef at;

  /// The ayah count of a surah.
  final int Function(int surah) count;
  final ValueChanged<AyahRef> onChanged;

  /// The ayah to take when the surah is changed to another.
  final int Function(int surah) ayahOnNewSurah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final metadata = ref.watch(quranMetadataProvider).requireValue;
    final surahName = metadata.surahs[at.surah - 1].nameIn(language);
    final total = count(at.surah);
    Future<void> pickSurah() async {
      final picked = await AppSheet.show<Surah>(
        context: context,
        builder: (_) => const _SurahPicker(),
      );
      if (picked == null || picked.number == at.surah) return;
      onChanged(AyahRef(picked.number, ayahOnNewSurah(picked.number)));
    }

    void setAyah(int ayah) =>
        onChanged(AyahRef(at.surah, ayah.clamp(1, total)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(width: AppTokens.spaceSmall),
            Expanded(
              child: Semantics(
                button: true,
                label: l10n.listenSpanSurahLabel(title, surahName),
                excludeSemantics: true,
                onTap: pickSurah,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppTokens.minTarget),
                  ),
                  onPressed: pickSurah,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          surahName,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down_rounded),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.spaceSmall),
        AppStepper(
          label: l10n.listenRangeAyah(digits(at.ayah)),
          decreaseLabel: l10n.listenFromAyahPrevious,
          increaseLabel: l10n.listenFromAyahNext,
          onDecrease: at.ayah > 1 ? () => setAyah(at.ayah - 1) : null,
          onIncrease: at.ayah < total ? () => setAyah(at.ayah + 1) : null,
        ),
        if (total > 1)
          Slider(
            min: 1,
            max: total.toDouble(),
            divisions: total - 1,
            value: at.ayah.toDouble(),
            label: digits(at.ayah),
            semanticFormatterCallback: (v) => digits(v.round()),
            onChanged: (v) => setAyah(v.round()),
          ),
      ],
    );
  }
}

/// The 114 surahs, to search by name and pick one; pops with the surah.
class _SurahPicker extends ConsumerStatefulWidget {
  const _SurahPicker();

  @override
  ConsumerState<_SurahPicker> createState() => _SurahPickerState();
}

class _SurahPickerState extends ConsumerState<_SurahPicker> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final digits = ref.watch(digitsFormatterProvider);
    final searcher = ref.watch(indexSearcherProvider).value;
    final surahs = searcher?.surahs(_search.text) ?? const <Surah>[];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppTokens.gutterCompact,
          0,
          AppTokens.gutterCompact,
          AppTokens.spaceLarge,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.listenSpanPickSurah,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMedium),
            MRETextField(
              controller: _search,
              hintText: l10n.listenSearchHint,
              prefixIcon: const Icon(Icons.search),
              showClearButton: true,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            Expanded(
              child: surahs.isEmpty
                  ? Center(child: Text(l10n.listenNoMatch))
                  : ListView.builder(
                      itemCount: surahs.length,
                      itemExtent: AppTokens.minTarget + AppTokens.spaceSmall,
                      itemBuilder: (context, i) {
                        final surah = surahs[i];
                        return ListTile(
                          key: ValueKey('pick${surah.number}'),
                          minTileHeight: AppTokens.minTarget,
                          leading: Text(digits(surah.number)),
                          title: Text(surah.nameIn(language)),
                          onTap: () => Navigator.of(context).pop(surah),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
