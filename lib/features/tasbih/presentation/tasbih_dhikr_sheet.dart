import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/features/app_feature.dart';
import '../../../core/features/features_provider.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/search/search_folding.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_sheet_title.dart';
import '../../../core/widgets/empty_state.dart';
import '../../adhkar/application/adhkar_providers.dart';
import '../../adhkar/domain/adhkar_collection.dart';
import '../../adhkar/domain/dhikr.dart';
import '../../settings/application/digits_provider.dart';
import '../application/tasbih_providers.dart';
import '../domain/tasbih_subject.dart';

/// Opens the sheet where the dhikr to count is chosen: no dhikr, one already
/// counted, one of the adhkar's library, or words the person writes.
Future<void> showTasbihDhikrChooser(BuildContext context) =>
    AppSheet.showFilling<void>(
      context: context,
      builder: (context, scroll) => _DhikrSheet(scroll: scroll),
    );

/// A dhikr of the library, with the list it is in and its words folded for
/// searching.
class _Entry {
  _Entry(this.collection, this.dhikr) : folded = foldForSearch(dhikr.text);

  final AdhkarCollection collection;
  final Dhikr dhikr;
  final String folded;
}

class _DhikrSheet extends ConsumerStatefulWidget {
  const _DhikrSheet({required this.scroll});

  final ScrollController scroll;

  @override
  ConsumerState<_DhikrSheet> createState() => _DhikrSheetState();
}

class _DhikrSheetState extends ConsumerState<_DhikrSheet> {
  final _own = TextEditingController();
  String _query = '';
  AdhkarCatalog? _built;
  List<_Entry> _entries = const [];

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  /// The library's dhikr with words (those of the Quran have none of their
  /// own), folded once for as long as the catalog is the same.
  List<_Entry> _entriesOf(AdhkarCatalog catalog) {
    if (!identical(catalog, _built)) {
      _built = catalog;
      _entries = [
        for (final collection in catalog.collections)
          for (final dhikr in collection.entries)
            if (dhikr.text.trim().isNotEmpty) _Entry(collection, dhikr),
      ];
    }
    return _entries;
  }

  void _choose(TasbihSubject subject) {
    ref.read(tasbihProvider.notifier).choose(subject);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final digits = ref.watch(digitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final state = ref.watch(tasbihProvider).value;
    final library = ref.watch(
      featuresProvider.select((features) => features.has(AppFeature.adhkar)),
    );
    final catalog = library ? ref.watch(adhkarCatalogProvider).value : null;
    final words = foldForSearch(_query).split(' ')
      ..removeWhere((word) => word.isEmpty);
    final matches = catalog == null
        ? const <_Entry>[]
        : [
            for (final entry in _entriesOf(catalog))
              if (words.every(
                (word) =>
                    entry.folded.contains(word) ||
                    foldForSearch(entry.collection.title(language))
                        .contains(word),
              ))
                entry,
          ];
    return CustomScrollView(
      controller: widget.scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppTokens.gutterCompact,
          ),
          sliver: SliverList.list(
            children: [
              AppSheetTitle(
                l10n.tasbihChooseDhikr,
                icon: Icons.touch_app_outlined,
              ),
              const SizedBox(height: AppTokens.spaceMedium),
              _OptionCard(
                text: l10n.tasbihFreeName,
                selected: state?.subject.isFree ?? true,
                onTap: () => _choose(TasbihSubject.free),
              ),
              const SizedBox(height: AppTokens.spaceSmall),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppTokens.spaceSmall,
                children: [
                  Expanded(
                    child: MRETextField(
                      controller: _own,
                      hintText: l10n.tasbihOwnHint,
                      maxLength: 120,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) => _useOwn(),
                    ),
                  ),
                  FilledButton(
                    onPressed: _own.text.trim().isEmpty ? null : _useOwn,
                    child: Text(l10n.tasbihUseOwn),
                  ),
                ],
              ),
              if (state != null && state.counted.isNotEmpty) ...[
                AppSectionHeader(title: l10n.tasbihEachDhikr),
                for (final item in state.counted) ...[
                  _OptionCard(
                    text: item.text.isEmpty ? l10n.tasbihFreeName : item.text,
                    trailing: digits(item.count),
                    selected: item.key == state.subject.key,
                    onTap: () {
                      final subject = TasbihSubject.restore(
                        item.key,
                        item.text,
                      );
                      if (subject != null) _choose(subject);
                    },
                  ),
                  const SizedBox(height: AppTokens.spaceSmall),
                ],
              ],
              if (library) ...[
                AppSectionHeader(title: l10n.tasbihFromAdhkar),
                MRETextField(
                  hintText: l10n.tasbihSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  showClearButton: true,
                  textInputAction: TextInputAction.search,
                  onChanged: (text) => setState(() => _query = text),
                ),
                const SizedBox(height: AppTokens.spaceSmall),
              ],
            ],
          ),
        ),
        if (library && catalog != null && matches.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.search_off,
              title: l10n.tasbihNothingFound,
              message: '',
            ),
          ),
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            0,
            AppTokens.gutterCompact,
            AppTokens.sheetEndPadding,
          ),
          sliver: SliverList.builder(
            itemCount: matches.length,
            itemBuilder: (context, index) {
              final entry = matches[index];
              return Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: AppTokens.spaceSmall,
                ),
                child: _OptionCard(
                  text: entry.dhikr.text,
                  caption: entry.collection.title(language),
                  onTap: () => _choose(
                    TasbihSubject.library(
                      collectionId: entry.collection.id,
                      order: entry.dhikr.order,
                      text: entry.dhikr.text,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _useOwn() {
    final subject = TasbihSubject.custom(_own.text);
    if (!subject.isFree) _choose(subject);
  }
}

/// A row of the chooser: the words, a line under them, a number at the end.
class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.text,
    required this.onTap,
    this.caption,
    this.trailing,
    this.selected = false,
  });

  final String text;
  final String? caption;
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: AppCard(
        padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
        onTap: onTap,
        child: Row(
          spacing: AppTokens.spaceMedium,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppTokens.spaceTiny,
                children: [
                  Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (caption != null)
                    Text(
                      caption!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null)
              Text(trailing!, style: theme.textTheme.titleMedium),
            if (selected)
              Icon(Icons.check_circle, color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }
}
