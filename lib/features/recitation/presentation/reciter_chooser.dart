import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/search/search_folding.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/recitation_providers.dart';
import '../data/reciters_catalogue.dart';
import '../domain/qiraa.dart';
import '../domain/reciter.dart';

/// The name of a [ReciterStyle] in the app's language.
String reciterStyleName(AppLocalizations l10n, ReciterStyle style) =>
    switch (style) {
      ReciterStyle.murattal => l10n.recStyleMurattal,
      ReciterStyle.mujawwad => l10n.recStyleMujawwad,
      ReciterStyle.muallim => l10n.recStyleMuallim,
      ReciterStyle.muallimChildren => l10n.recStyleMuallimChildren,
    };

/// The sheikhs to choose from, with a search field above them: the starred
/// ones first, then the rest, the most listened to first. A sheikh with one
/// recording is chosen by a tap; one with several opens to choose how he is
/// recited (murattal, mujawwad, a teacher's), so no recording is out of
/// reach.
///
/// What it shows scrolls with [scroll], so it can sit in a filling sheet.
/// [leading] is a row above the first sheikh (for «the current reciter»).
class ReciterChooser extends ConsumerStatefulWidget {
  /// Creates the chooser.
  const ReciterChooser({
    super.key,
    required this.scroll,
    required this.sheikhs,
    required this.chosenId,
    required this.onPick,
    this.leading,
    this.searched,
  });

  /// The sheikhs to list, in the order of the catalogue.
  final List<Sheikh> sheikhs;

  /// The sheikhs a search looks through, when wider than [sheikhs]: each row
  /// found then says its reading.
  final List<Sheikh>? searched;

  /// The id of the recording in use, or null when none is marked.
  final String? chosenId;

  /// Called with the recording the person picks.
  final ValueChanged<Reciter> onPick;

  /// A row shown above the sheikhs, or null.
  final Widget? leading;

  /// The list's scroll controller.
  final ScrollController scroll;

  @override
  ConsumerState<ReciterChooser> createState() => _ReciterChooserState();
}

class _ReciterChooserState extends ConsumerState<ReciterChooser> {
  final TextEditingController _search = TextEditingController();

  /// The sheikh whose recordings are shown open, or null.
  String? _open;

  /// Whether what is listed now spans several readings.
  bool _mixed = false;

  @override
  void initState() {
    super.initState();
    final chosen = widget.chosenId == null
        ? null
        : RecitersCatalogue.byId(widget.chosenId!);
    if (chosen != null &&
        RecitersCatalogue.recitationsOf(chosen.sheikhId).length > 1) {
      _open = chosen.sheikhId;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Whether [sheikh] answers what was typed: any word of it is in his name,
  /// in either language, or in the name of one of his styles.
  bool _matches(Sheikh sheikh, String key, AppLocalizations l10n) {
    if (key.isEmpty) return true;
    final haystack = foldForSearch(
      [
        ...sheikh.names.values,
        for (final r in RecitersCatalogue.recitationsOf(sheikh.id))
          if (RecitersCatalogue.recitationsOf(sheikh.id).length > 1)
            reciterStyleName(l10n, r.style),
      ].join(' '),
    );
    return key.split(' ').every(haystack.contains);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final starred = ref.watch(
      recitationPrefsProvider.select(
        (prefs) => prefs.value?.favouriteSheikhs ?? const <String>[],
      ),
    );
    final key = foldForSearch(_search.text);
    final pool = key.isEmpty
        ? widget.sheikhs
        : widget.searched ?? widget.sheikhs;
    // A list of one reading needs no label; a mixed one says which reading.
    _mixed = pool.any((s) => s.qiraaId != pool.first.qiraaId);
    final found = [
      for (final sheikh in pool)
        if (_matches(sheikh, key, l10n)) sheikh,
    ];
    final favourites = [
      for (final sheikh in found)
        if (starred.contains(sheikh.id)) sheikh,
    ];
    final others = [
      for (final sheikh in found)
        if (!starred.contains(sheikh.id)) sheikh,
    ];
    final chosenSheikh = widget.chosenId == null
        ? null
        : RecitersCatalogue.byId(widget.chosenId!)?.sheikhId;

    // Headings and rows in one list, so a long one builds only what shows.
    final items = <Widget>[
      if (widget.leading != null) widget.leading!,
      if (favourites.isNotEmpty)
        AppSectionHeader(title: l10n.recPickerFavourites),
      for (final sheikh in favourites) _tile(sheikh, starred, chosenSheikh),
      if (favourites.isNotEmpty && others.isNotEmpty)
        AppSectionHeader(title: l10n.recPickerAll),
      for (final sheikh in others) _tile(sheikh, starred, chosenSheikh),
      if (found.isEmpty)
        Padding(
          padding: const EdgeInsetsDirectional.all(AppTokens.spaceLarge),
          child: Text(l10n.recPickerNoMatch, textAlign: TextAlign.center),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
            AppTokens.gutterCompact,
            AppTokens.spaceSmall,
          ),
          child: MRETextField(
            controller: _search,
            hintText: l10n.recPickerSearchHint,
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
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTokens.gutterCompact,
              0,
              AppTokens.gutterCompact,
              AppTokens.sheetEndPadding,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => items[index],
          ),
        ),
      ],
    );
  }

  Widget _tile(Sheikh sheikh, List<String> starred, String? chosenSheikh) {
    final recitations = RecitersCatalogue.recitationsOf(sheikh.id);
    final language = Localizations.localeOf(context).languageCode;
    return _SheikhTile(
      key: ValueKey('sheikh-${sheikh.id}'),
      sheikh: sheikh,
      qiraaName: _mixed ? Qiraa.byId(sheikh.qiraaId).name(language) : null,
      recitations: recitations,
      chosenId: widget.chosenId,
      chosen: sheikh.id == chosenSheikh,
      starred: starred.contains(sheikh.id),
      open: _open == sheikh.id,
      onTap: () {
        if (recitations.length == 1) {
          widget.onPick(recitations.single);
        } else {
          setState(() => _open = _open == sheikh.id ? null : sheikh.id);
        }
      },
      onStar: () => ref
          .read(recitationPrefsProvider.notifier)
          .toggleFavouriteSheikh(sheikh.id),
      onPick: widget.onPick,
    );
  }
}

class _SheikhTile extends StatelessWidget {
  const _SheikhTile({
    super.key,
    required this.sheikh,
    required this.qiraaName,
    required this.recitations,
    required this.chosenId,
    required this.chosen,
    required this.starred,
    required this.open,
    required this.onTap,
    required this.onStar,
    required this.onPick,
  });

  final Sheikh sheikh;
  final String? qiraaName;
  final List<Reciter> recitations;
  final String? chosenId;
  final bool chosen;
  final bool starred;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onStar;
  final ValueChanged<Reciter> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final language = Localizations.localeOf(context).languageCode;
    final name = sheikh.name(language);
    final several = recitations.length > 1;
    final shown = [
      if (several) ...recitations.map((r) => reciterStyleName(l10n, r.style)),
      ?qiraaName,
    ];
    final styles = shown.isEmpty ? null : shown.join(' · ');
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                selected: chosen,
                expanded: several ? open : null,
                label: styles == null ? name : '$name, $styles',
                excludeSemantics: true,
                onTap: onTap,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(AppTokens.radiusField),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppTokens.minTarget + AppTokens.spaceMedium,
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppTokens.spaceSmall,
                        vertical: AppTokens.spaceSmall,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: chosen ? FontWeight.w700 : null,
                                  ),
                                ),
                                if (styles != null)
                                  Text(
                                    styles,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (chosen)
                            Icon(
                              Icons.check_circle_rounded,
                              color: scheme.primary,
                            )
                          else if (several)
                            Icon(
                              open
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('star-${sheikh.id}'),
              tooltip: starred
                  ? l10n.recPickerRemoveFavourite(name)
                  : l10n.recPickerAddFavourite(name),
              isSelected: starred,
              onPressed: onStar,
              icon: const Icon(Icons.star_outline_rounded),
              selectedIcon: Icon(Icons.star_rounded, color: scheme.primary),
              constraints: const BoxConstraints(
                minWidth: AppTokens.minTarget,
                minHeight: AppTokens.minTarget,
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: duration,
          alignment: AlignmentDirectional.topStart,
          child: open && several
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppTokens.spaceSmall,
                    end: AppTokens.spaceSmall,
                    bottom: AppTokens.spaceSmall,
                  ),
                  child: Semantics(
                    container: true,
                    label: l10n.recPickerStyles,
                    child: Wrap(
                      spacing: AppTokens.spaceSmall,
                      runSpacing: AppTokens.spaceSmall,
                      children: [
                        for (final reciter in recitations)
                          ChoiceChip(
                            key: ValueKey('style-${reciter.id}'),
                            label: Text(reciterStyleName(l10n, reciter.style)),
                            selected: reciter.id == chosenId,
                            onSelected: (_) => onPick(reciter),
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                          ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
