import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/playlists_providers.dart';
import '../application/recitation_controller.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/reciter.dart';
import 'download_flow.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_actions.dart';
import 'playlist_reciter.dart';
import 'listen_choices.dart';
import 'listen_options.dart';
import 'listen_repeat.dart';

/// What the passage sheet is for.
enum ListenRangeMode {
  /// Play the passage, or add it to a playlist of the person's choice: two
  /// buttons of equal weight.
  play,

  /// Only add passages, one after another, to the playlist [playlistId] (or,
  /// without one, to the lists the person ticks): no play button, the sheet
  /// stays open and counts what it added, and «تم» closes it.
  add,

  /// Only download the passage, said by the reciter chosen on the sheet.
  download,
}

/// Opens the passage sheet, starting on the whole of [surah]. The passage may
/// run into other surahs. In [ListenRangeMode.add] with a [playlistId] the
/// passages go straight into that playlist.
Future<void> showListenRangeSheet(
  BuildContext context,
  Surah surah, {
  ListenRangeMode mode = ListenRangeMode.play,
  String? playlistId,
  String? reciterId,
}) => AppSheet.show<void>(
  context: context,
  builder: (_) => ListenRangeSheet(
    surah: surah,
    mode: mode,
    playlistId: playlistId,
    reciterId: reciterId,
  ),
);

/// Choose a passage (Hafs numbering, the clips' own) and play it, or add it to
/// a playlist: where it starts (a surah and an ayah of it) and where it ends,
/// possibly in a later surah, and who says it.
///
/// It starts as the whole of [surah]. The end never precedes the start:
/// moving the start past the end pushes the end along, and moving the end
/// before the start pulls the start back.
class ListenRangeSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const ListenRangeSheet({
    super.key,
    required this.surah,
    this.mode = ListenRangeMode.play,
    this.playlistId,
    this.reciterId,
  });

  /// Who the sheet starts with; null is the current reciter.
  final String? reciterId;

  /// The surah the passage starts as the whole of.
  final Surah surah;

  /// What the sheet is for.
  final ListenRangeMode mode;

  /// The playlist [ListenRangeMode.add] adds to; null asks which lists.
  final String? playlistId;

  @override
  ConsumerState<ListenRangeSheet> createState() => _ListenRangeSheetState();
}

class _ListenRangeSheetState extends ConsumerState<ListenRangeSheet> {
  late AyahRef _from = AyahRef(widget.surah.number, 1);
  late AyahRef _to = AyahRef(widget.surah.number, widget.surah.ayahCount);
  late ListenRepeat _times = ref.read(listenPassageRepeatProvider);

  /// Who says the passage; null is the current reciter.
  late String? _reciterId = widget.reciterId;

  /// How many passages the sheet has added to its playlist, in add mode.
  int _added = 0;

  bool get _adding => widget.mode == ListenRangeMode.add;
  bool get _downloading => widget.mode == ListenRangeMode.download;

  /// Closes the sheet and downloads the passage from the page under it.
  void _download() {
    final container = ProviderScope.containerOf(context);
    final navigator = Navigator.of(context);
    final Reciter reciter =
        (_reciterId == null ? null : RecitersCatalogue.byId(_reciterId!)) ??
        ref.read(currentReciterProvider);
    final span = (from: _from, to: _to);
    navigator.pop();
    startDownload(navigator.context, container, [
      (reciter: reciter, span: span),
    ]);
  }

  Future<void> _addNow() async {
    final playlistId = widget.playlistId;
    final reciter = _reciterId ?? ref.read(currentReciterProvider).id;
    if (playlistId == null) {
      await showAddToPlaylistSheet(
        context,
        from: _from,
        to: _to,
        reciterId: reciter,
      );
      return;
    }
    final l10n = context.l10n;
    final notifier = ref.read(playlistsProvider.notifier);
    final from = _from;
    final to = _to;
    final added = await guardPlaylist(
      ScaffoldMessenger.maybeOf(context),
      l10n,
      () =>
          notifier.addEntry(playlistId, from: from, to: to, reciterId: reciter),
    );
    if (added != null && mounted) setState(() => _added++);
  }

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
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PlaylistReciterChip(
              reciterId: _reciterId,
              onChanged: (id) => setState(() => _reciterId = id),
            ),
          ),
          if (!_adding && !_downloading) ...[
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
          ],
          const SizedBox(height: AppTokens.spaceLarge),
          if (_downloading)
            FilledButton.icon(
              key: const ValueKey('span-download'),
              style: _bigButton,
              onPressed: _download,
              icon: const Icon(Icons.download_rounded),
              label: Text(l10n.dlDownload),
            )
          else if (_adding) ...[
            FilledButton.icon(
              key: const ValueKey('span-add'),
              style: _bigButton,
              onPressed: _addNow,
              icon: const Icon(Icons.playlist_add_rounded),
              label: Text(l10n.playlistAddAction),
            ),
            if (_added > 0)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppTokens.spaceSmall,
                  ),
                  child: Text(
                    l10n.playlistAddedCount(digits(_added)),
                    key: const ValueKey('span-added'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppTokens.spaceSmall),
            OutlinedButton(
              key: const ValueKey('span-done'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTokens.minTarget),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.done),
            ),
          ] else ...[
            FilledButton.icon(
              key: const ValueKey('span-play'),
              style: _bigButton,
              onPressed: () {
                final controller = ref.read(
                  recitationControllerProvider.notifier,
                );
                final current = ref.read(currentReciterProvider).id;
                ref.read(listenPassageRepeatProvider.notifier).choose(_times);
                Navigator.of(context).pop();
                controller.playSpan(
                  from: _from,
                  to: _to,
                  repeat: _times.queueCount,
                  reciterId: _reciterId == current ? null : _reciterId,
                );
              },
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(l10n.playlistPlay),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
            if (ref.watch(featuresProvider).has(AppFeature.playlists))
              FilledButton.tonalIcon(
                key: const ValueKey('span-add'),
                style: _bigButton,
                onPressed: () {
                  final navigator = Navigator.of(context);
                  final root = navigator.context;
                  final from = _from;
                  final to = _to;
                  final reciter = _reciterId;
                  navigator.pop();
                  showAddToPlaylistSheet(
                    root,
                    from: from,
                    to: to,
                    reciterId: reciter,
                  );
                },
                icon: const Icon(Icons.playlist_add_rounded),
                label: Text(l10n.listenSpanAddToPlaylist),
              ),
            const SizedBox(height: AppTokens.spaceSmall),
            if (ref.watch(featuresProvider).has(AppFeature.recitationDownloads))
              TextButton.icon(
                key: const ValueKey('span-download'),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppTokens.minTarget),
                ),
                onPressed: _download,
                icon: const Icon(Icons.download_rounded),
                label: Text(l10n.dlDownload),
              ),
          ],
        ],
      ),
    );
  }
}

/// Both buttons of the sheet look the same size: adding is as easy as
/// playing, and never mistaken for it.
final ButtonStyle _bigButton = FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(AppTokens.playButton),
);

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
