import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import '../../quran_index/domain/quran_metadata.dart';
import '../../settings/application/digits_provider.dart';
import '../application/recitation_providers.dart';
import 'playlist_reciter.dart';

/// The surahs ticked, in the Mushaf's order, and who is to say them.
typedef SurahPick = ({List<int> surahs, String reciterId});

/// A tall sheet to search the 114 surahs and tick as many as wanted, with one
/// button at the bottom saying how many; null when the person closes it.
/// [chooseReciter] adds the reciter chip, starting on the current one.
Future<SurahPick?> showSurahPickerSheet(
  BuildContext context, {
  required String title,
  required String Function(String count) confirmLabel,
  required IconData confirmIcon,
  bool chooseReciter = false,
}) => AppSheet.showFilling<SurahPick>(
  context: context,
  builder: (_, scroll) => _SurahPickerSheet(
    scroll: scroll,
    title: title,
    confirmLabel: confirmLabel,
    confirmIcon: confirmIcon,
    chooseReciter: chooseReciter,
  ),
);

class _SurahPickerSheet extends ConsumerStatefulWidget {
  const _SurahPickerSheet({
    required this.scroll,
    required this.title,
    required this.confirmLabel,
    required this.confirmIcon,
    required this.chooseReciter,
  });

  final ScrollController scroll;
  final String title;
  final String Function(String count) confirmLabel;
  final IconData confirmIcon;
  final bool chooseReciter;

  @override
  ConsumerState<_SurahPickerSheet> createState() => _SurahPickerSheetState();
}

class _SurahPickerSheetState extends ConsumerState<_SurahPickerSheet> {
  final TextEditingController _search = TextEditingController();
  final Set<int> _picked = {};
  late String _reciterId = ref.read(currentReciterProvider).id;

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
    final surahs =
        ref.watch(indexSearcherProvider).value?.surahs(_search.text) ??
        const <Surah>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetDragArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.gutterCompact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(widget.title, style: theme.textTheme.titleLarge),
                ),
                if (widget.chooseReciter) ...[
                  const SizedBox(height: AppTokens.spaceSmall),
                  PlaylistReciterChip(
                    reciterId: _reciterId,
                    onChanged: (id) => setState(() => _reciterId = id),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
          ),
          child: MRETextField(
            controller: _search,
            hintText: l10n.listenSearchHint,
            prefixIcon: const Icon(Icons.search),
            showClearButton: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: widget.scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: surahs.isEmpty ? 1 : surahs.length,
            itemBuilder: (context, i) {
              if (surahs.isEmpty) {
                return Padding(
                  padding: const EdgeInsetsDirectional.all(
                    AppTokens.spaceLarge,
                  ),
                  child: Text(l10n.listenNoMatch, textAlign: TextAlign.center),
                );
              }
              final surah = surahs[i];
              return CheckboxListTile(
                key: ValueKey('pick-surah-${surah.number}'),
                value: _picked.contains(surah.number),
                title: Text(surah.nameIn(language)),
                subtitle: Text(
                  l10n.ayahCount(surah.ayahCount, digits(surah.ayahCount)),
                ),
                secondary: Text(digits(surah.number)),
                onChanged: (on) => setState(
                  () => (on ?? false)
                      ? _picked.add(surah.number)
                      : _picked.remove(surah.number),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
            AppTokens.gutterCompact,
            AppTokens.sheetEndPadding,
          ),
          child: FilledButton.icon(
            key: const ValueKey('pick-surahs-confirm'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.playButton),
            ),
            onPressed: _picked.isEmpty
                ? null
                : () => Navigator.of(context).pop((
                    surahs: _picked.toList()..sort(),
                    reciterId: _reciterId,
                  )),
            icon: Icon(widget.confirmIcon),
            label: Text(widget.confirmLabel(digits(_picked.length))),
          ),
        ),
      ],
    );
  }
}
