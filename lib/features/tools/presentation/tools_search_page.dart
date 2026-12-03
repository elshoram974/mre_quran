import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/search/focus_when_shown.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_fold_header.dart';
import '../../../core/widgets/app_tag.dart';
import '../../../core/widgets/empty_state.dart';
import '../../adhkar/application/adhkar_providers.dart';
import '../../settings/application/digits_provider.dart';
import '../../adhkar/presentation/adhkar_icons.dart';
import '../../adhkar/presentation/adhkar_steps_sheet.dart';
import '../../prayer_guide/application/prayer_guide_providers.dart';
import '../application/tools_search_providers.dart';
import '../domain/tools_search.dart';
import '../domain/tools_section.dart';
import 'tools_feature_view.dart';
import 'tools_section_view.dart';

/// The search of the Tools tab. With a [section] it looks only through that
/// section; without one it looks through every section and says where each
/// result comes from, the results grouped by section.
class ToolsSearchPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const ToolsSearchPage({super.key, this.section});

  /// The one section searched, or null for all of them.
  final ToolsSection? section;

  @override
  ConsumerState<ToolsSearchPage> createState() => _ToolsSearchPageState();
}

class _ToolsSearchPageState extends ConsumerState<ToolsSearchPage>
    with FocusWhenShown {
  final TextEditingController _controller = TextEditingController();

  /// The last results shown, kept on screen while the next ones come.
  List<ToolsSearchGroup> _shown = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final section = widget.section;
    final padding = pagePadding(context);
    // What was typed, once typing pauses: the page rebuilds, and searches,
    // once per pause instead of at every letter.
    final query = toolsSearchQueryProvider(section);
    final text = ref.watch(query);
    final results = ref.watch(
      toolsSearchProvider((
        text: text,
        languageCode: Localizations.localeOf(context).languageCode,
        section: section,
      )),
    );
    if (results.value case final groups?) _shown = groups;
    return AppPageScaffold(
      title: l10n.search,
      body: ContentContainer(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                padding.start,
                padding.top,
                padding.end,
                AppTokens.spaceSmall,
              ),
              child: MRETextField(
                controller: _controller,
                focusNode: searchFocus,
                hintText: section?.searchHint(l10n) ?? l10n.toolsSearchHint,
                prefixIcon: const Icon(Icons.search),
                showClearButton: true,
                textInputAction: TextInputAction.search,
                onChanged: ref.read(query.notifier).type,
                onFieldSubmitted: ref.read(query.notifier).submit,
              ),
            ),
            Expanded(
              child: text.trim().isEmpty
                  ? EmptyState(
                      icon: Icons.search,
                      title: section?.searchHint(l10n) ?? l10n.toolsSearchHint,
                      message:
                          section?.searchPrompt(l10n) ?? l10n.toolsSearchPrompt,
                    )
                  : results.hasError
                  ? EmptyState(
                      icon: Icons.error_outline,
                      title: l10n.adhkarLoadError,
                      message: '',
                      actionLabel: l10n.retry,
                      onAction: () {
                        ref
                          ..invalidate(adhkarSearchIndexProvider)
                          ..invalidate(prayerGuideProvider)
                          ..invalidate(toolsSearchProvider);
                      },
                    )
                  : results.hasValue && _shown.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: l10n.noResults,
                      message: '',
                    )
                  : _Results(
                      groups: _shown,
                      labelled: section == null,
                      padding: padding,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.groups,
    required this.labelled,
    required this.padding,
  });

  final List<ToolsSearchGroup> groups;

  /// Whether each result says which section it comes from.
  final bool labelled;

  final EdgeInsetsDirectional padding;

  /// The row of a group's heading, in place of a result's index.
  static const int _header = -1;

  /// The row of the space after a group.
  static const int _gap = -2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final folded = labelled
        ? ref.watch(toolsSearchFoldedProvider)
        : const <ToolsSection>{};
    // One row per line of the list, so only the rows on screen are built.
    // A folded section keeps only its heading.
    final rows = <(ToolsSearchGroup, int)>[
      for (final group in groups) ...[
        if (labelled) (group, _header),
        if (!folded.contains(group.section))
          for (var at = 0; at < group.hits.length; at++) (group, at),
        if (labelled) (group, _gap),
      ],
    ];
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsetsDirectional.fromSTEB(
        padding.start,
        AppTokens.spaceTiny,
        padding.end,
        padding.bottom,
      ),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final (group, at) = rows[index];
        return switch (at) {
          _header => AppFoldHeader(
            key: ValueKey(('toolsSearchGroup', group.section)),
            title: group.section.label(l10n),
            count: ref.watch(digitsFormatterProvider)(group.hits.length),
            open: !folded.contains(group.section),
            onToggle: () => ref
                .read(toolsSearchFoldedProvider.notifier)
                .toggle(group.section),
          ),
          _gap => const SizedBox(height: AppTokens.spaceSmall),
          _ => _HitTile(
            hit: group.hits[at],
            section: group.section,
            label: labelled ? group.section.label(l10n) : null,
          ),
        };
      },
    );
  }
}

/// One result: its section's or its list's glyph, its title, the words that
/// matched, and, on the tab's search, the section it comes from.
class _HitTile extends ConsumerWidget {
  const _HitTile({required this.hit, required this.section, this.label});

  final ToolsSearchHit hit;
  final ToolsSection section;

  /// The section's name, shown on the tab's search.
  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final target = hit.target;
    // A list shows its own glyph, anything else its section's.
    final listIcon = switch (target) {
      OpenAdhkarList(:final collectionId) => ref.watch(
        adhkarCatalogProvider.select(
          (catalog) => catalog.value?.byId(collectionId)?.icon,
        ),
      ),
      OpenLocation() || OpenFeature() => null,
    };
    final icon = switch (target) {
      OpenFeature(:final feature) => feature.icon,
      _ => listIcon == null ? section.icon : adhkarIconData(listIcon),
    };
    void open() {
      switch (target) {
        case OpenAdhkarList(:final collectionId, :final focusOrder):
          unawaited(
            AdhkarSteps.show(
              context,
              collectionId: collectionId,
              focusOrder: focusOrder,
            ),
          );
        case OpenLocation(:final location):
          unawaited(context.push<void>(location));
        case OpenFeature(:final feature):
          unawaited(context.push<void>(feature.route.path));
      }
    }

    final snippet = hit.snippet;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppTokens.spaceSmall),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppTokens.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: AppTokens.iconInButton,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: AppTokens.spaceSnug),
                    Expanded(
                      child: Text(
                        hit.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    if (label case final label?) ...[
                      const SizedBox(width: AppTokens.spaceSmall),
                      AppTag(label, tone: AppTagTone.neutral),
                    ],
                  ],
                ),
                if (snippet != null) ...[
                  const SizedBox(height: AppTokens.spaceSmall),
                  if (hit.arabicSnippet)
                    // The words are Arabic whatever the app's language is.
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        snippet,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTokens.quranFontFamily,
                          fontSize: AppTokens.evidenceFontSize,
                          height: AppTokens.evidenceLineHeight,
                          color: scheme.onSurface,
                        ),
                      ),
                    )
                  else
                    Text(
                      snippet,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
