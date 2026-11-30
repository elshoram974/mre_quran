import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_tokens.dart';
import 'app_sheet.dart';

/// Number of options above which [AppSelectField] shows a search field.
const int appSelectSearchThreshold = 5;

/// One choice in an [AppSelectField].
@immutable
class AppSelectOption<T extends Object> {
  /// Creates an option with a [value] and the [label] shown to the reader.
  const AppSelectOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.leading,
    this.detail,
  });

  /// Value returned when this option is chosen.
  final T value;

  /// Localized text shown for this option.
  final String label;

  /// Optional secondary line shown under [label].
  final String? subtitle;

  /// Optional leading icon.
  final IconData? icon;

  /// Shown at the start of the option's row in the sheet in place of
  /// [icon], such as a status that changes while the sheet is open.
  final Widget? leading;

  /// Shown under [label] in the sheet in place of [subtitle], for a line
  /// that changes while the sheet is open.
  final Widget? detail;
}

/// Shared single-choice picker used across the app.
///
/// Shows a labelled field that opens a themed bottom sheet. When there are more
/// than [appSelectSearchThreshold] options the sheet includes a search field.
class AppSelectField<T extends Object> extends StatelessWidget {
  /// Creates a picker for [options] with the current [value] selected.
  const AppSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.onChanged,
    this.value,
    this.sheetTitle,
  });

  /// Field label, also used as the sheet title unless [sheetTitle] is set.
  final String label;

  /// Available choices.
  final List<AppSelectOption<T>> options;

  /// Currently selected value, or null when nothing is chosen.
  final T? value;

  /// Called with the newly chosen value.
  final ValueChanged<T> onChanged;

  /// Optional sheet title that overrides [label].
  final String? sheetTitle;

  AppSelectOption<T>? get _selected {
    for (final option in options) {
      if (option.value == value) return option;
    }
    return null;
  }

  Future<void> _open(BuildContext context) async {
    final searchable = options.length > appSelectSearchThreshold;
    final chosen = await AppSheet.show<T>(
      context: context,
      expandable: searchable,
      builder: (_) => _SelectSheet<T>(
        title: sheetTitle ?? label,
        options: options,
        value: value,
      ),
    );
    if (chosen != null && chosen != value) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _selected;
    return Semantics(
      button: true,
      label: label,
      value: selected?.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
            isEmpty: selected == null,
            child: Row(
              children: [
                if (selected?.icon != null) ...[
                  Icon(
                    selected!.icon,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    selected?.label ?? context.l10n.selectOption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectSheet<T extends Object> extends StatefulWidget {
  const _SelectSheet({
    required this.title,
    required this.options,
    required this.value,
  });

  final String title;
  final List<AppSelectOption<T>> options;
  final T? value;

  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T extends Object> extends State<_SelectSheet<T>> {
  static final RegExp _arabicMarks = RegExp('[\u064B-\u0652\u0670\u0640]');
  String _query = '';

  bool get _searchable => widget.options.length > appSelectSearchThreshold;

  static String _normalize(String text) =>
      text.replaceAll(_arabicMarks, '').toLowerCase().trim();

  List<AppSelectOption<T>> get _visible {
    final query = _normalize(_query);
    if (query.isEmpty) return widget.options;
    return [
      for (final option in widget.options)
        if (_normalize(option.label).contains(query)) option,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final visible = _visible;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppTokens.gutterWide,
            0,
            AppTokens.gutterWide,
            AppTokens.spaceSmall,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: Text(widget.title, style: theme.textTheme.titleLarge),
            ),
          ),
        ),
        if (_searchable)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppTokens.gutterCompact,
              AppTokens.spaceTiny,
              AppTokens.gutterCompact,
              AppTokens.spaceSmall,
            ),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.searchOptions,
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (text) => setState(() => _query = text),
            ),
          ),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppTokens.emptyStatePadding),
            child: Text(
              l10n.noResults,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          )
        else
          for (final option in visible)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceSmall,
              ),
              child: ListTile(
                key: ValueKey<Object>(option.value),
                minVerticalPadding: AppTokens.spaceMedium,
                selected: option.value == widget.value,
                leading:
                    option.leading ??
                    (option.icon == null
                        ? null
                        : Icon(
                            option.icon,
                            color: option.value == widget.value
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          )),
                title: Text(option.label),
                subtitle:
                    option.detail ??
                    (option.subtitle == null ? null : Text(option.subtitle!)),
                trailing: option.value == widget.value
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.of(context).pop(option.value),
              ),
            ),
        SizedBox(height: MediaQuery.viewInsetsOf(context).bottom + 24),
      ],
    );
  }
}
