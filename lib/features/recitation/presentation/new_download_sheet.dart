import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/audio_download.dart';
import '../domain/qiraa.dart';
import '../domain/reciter.dart';
import 'download_flow.dart';
import 'download_words.dart';
import 'listen_range_sheet.dart';
import 'playlist_reciter.dart';
import 'surah_picker_sheet.dart';

/// Choose the reciter, then what of theirs to download.
Future<void> showNewDownloadSheet(BuildContext context) => AppSheet.show<void>(
  context: context,
  expandable: true,
  builder: (_) => const _NewDownloadSheet(),
);

const EdgeInsetsDirectional _sheetPadding = EdgeInsetsDirectional.fromSTEB(
  AppTokens.gutterCompact,
  0,
  AppTokens.gutterCompact,
  AppTokens.spaceLarge,
);

class _NewDownloadSheet extends ConsumerStatefulWidget {
  const _NewDownloadSheet();

  @override
  ConsumerState<_NewDownloadSheet> createState() => _NewDownloadSheetState();
}

class _NewDownloadSheetState extends ConsumerState<_NewDownloadSheet> {
  String? _reciterId;

  Reciter get _reciter =>
      (_reciterId == null ? null : RecitersCatalogue.byId(_reciterId!)) ??
      ref.read(currentReciterProvider);

  /// Closes this sheet and downloads [spans] from the page under it.
  void _start(List<AyahSpan> spans) {
    final container = ProviderScope.containerOf(context);
    final navigator = Navigator.of(context);
    final reciter = _reciter;
    navigator.pop();
    startDownload(navigator.context, container, [
      for (final span in spans) (reciter: reciter, span: span),
    ]);
  }

  Future<void> _juz(QuranMetadata metadata) async {
    final number = await AppSheet.show<int>(
      context: context,
      expandable: true,
      builder: (_) => _JuzPicker(count: metadata.juzs.length),
    );
    if (number != null && mounted) _start([juzSpan(metadata, number)]);
  }

  Future<void> _surahs(QuranMetadata metadata) async {
    final l10n = context.l10n;
    final picked = await showSurahPickerSheet(
      context,
      title: l10n.dlSurahs,
      confirmLabel: l10n.dlSurahsConfirm,
      confirmIcon: Icons.download_rounded,
    );
    if (picked == null || !mounted) return;
    _start([
      for (final n in picked.surahs)
        (from: AyahRef(n, 1), to: AyahRef(n, metadata.surahs[n - 1].ayahCount)),
    ]);
  }

  void _passage(QuranMetadata metadata) {
    final navigator = Navigator.of(context);
    final reciterId = _reciter.id;
    navigator.pop();
    showListenRangeSheet(
      navigator.context,
      metadata.surahs.first,
      mode: ListenRangeMode.download,
      reciterId: reciterId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final metadata = ref.watch(quranMetadataProvider).value;
    final current = ref.watch(currentReciterProvider);
    final reciter =
        (_reciterId == null ? null : RecitersCatalogue.byId(_reciterId!)) ??
        current;
    return Padding(
      padding: _sheetPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.dlNew, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PlaylistReciterChip(
              reciterId: _reciterId,
              onChanged: (id) => setState(() => _reciterId = id),
            ),
          ),
          Text(
            Qiraa.byId(reciter.qiraaId).name(l10n.localeName),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMedium),
          for (final (key, icon, title, action) in [
            ('dl-surahs', Icons.checklist_rounded, l10n.dlSurahs, _surahs),
            ('dl-juz', Icons.pie_chart_outline_rounded, l10n.dlJuzPick, _juz),
            ('dl-passage', Icons.short_text_rounded, l10n.dlPassage, _passage),
            (
              'dl-whole',
              Icons.menu_book_rounded,
              l10n.dlWhole,
              (QuranMetadata m) => _start([wholeSpan(m)]),
            ),
          ]) ...[
            AppTileCard(
              key: ValueKey(key),
              icon: icon,
              title: title,
              onTap: metadata == null ? null : () => action(metadata),
            ),
            const SizedBox(height: AppTokens.spaceSmall),
          ],
        ],
      ),
    );
  }
}

class _JuzPicker extends ConsumerWidget {
  const _JuzPicker({required this.count});

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final digits = ref.watch(digitsFormatterProvider);
    return Padding(
      padding: _sheetPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var n = 1; n <= count; n++)
            ListTile(
              key: ValueKey('juz$n'),
              minTileHeight: AppTokens.minTarget,
              title: Text(context.l10n.dlJuz(digits(n))),
              onTap: () => Navigator.of(context).pop(n),
            ),
        ],
      ),
    );
  }
}
