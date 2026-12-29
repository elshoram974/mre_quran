import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/selection/picked_provider.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_group_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_selection.dart';

/// What is kept of one reciter, or in one playlist, as one card: whose it is
/// and how much, then its rows, the first few until the rest are asked for
/// (D-268).
class SavedGroup extends StatefulWidget {
  /// Creates the card of the [count] rows [rowAt] builds.
  const SavedGroup({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.count,
    required this.rowAt,
    this.trailing,
    this.onOpen,
  });

  /// What the group is of.
  final IconData icon;

  /// Its name.
  final String title;

  /// How much it holds, under the name.
  final String detail;

  /// How many rows it has.
  final int count;

  /// Builds the row at an index.
  final Widget Function(int index) rowAt;

  /// What can be done with all of it.
  final Widget? trailing;

  /// Opens the page of what the group is of, when it has one.
  final VoidCallback? onOpen;

  /// How many rows show before the rest are asked for.
  static const int few = 4;

  @override
  State<SavedGroup> createState() => _SavedGroupState();
}

class _SavedGroupState extends State<SavedGroup>
    with AutomaticKeepAliveClientMixin {
  bool _all = false;

  // An opened one stays open when it is scrolled away: its list would jump.
  @override
  bool get wantKeepAlive => _all;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // One row more is shown, not hidden behind a row that says so.
    final folds = widget.count > SavedGroup.few + 1;
    final shown = folds && !_all ? SavedGroup.few : widget.count;
    return AppGroupCard(
      children: [
        ListTile(
          contentPadding: const EdgeInsetsDirectional.only(
            start: AppTokens.cardPadding,
            end: AppTokens.spaceSmall,
          ),
          leading: AppIconBadge(widget.icon),
          title: Semantics(
            header: true,
            child: Text(widget.title, style: theme.textTheme.titleMedium),
          ),
          subtitle: Text(widget.detail),
          trailing: widget.trailing,
          onTap: widget.onOpen,
        ),
        for (var i = 0; i < shown; i++) widget.rowAt(i),
        if (folds)
          TextButton.icon(
            key: const ValueKey('saved-more'),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(AppTokens.minTarget),
              shape: const RoundedRectangleBorder(),
            ),
            onPressed: () {
              setState(() => _all = !_all);
              updateKeepAlive();
            },
            icon: Icon(_all ? Icons.expand_less : Icons.expand_more),
            label: Text(_all ? l10n.savedLess : l10n.savedMore),
          ),
      ],
    );
  }
}

/// How a row takes part in picking; [picked] is null while the page is not
/// picking.
typedef RowPick = ({bool? picked, VoidCallback toggle, VoidCallback start});

/// The part the row named [key] takes in the picking of [page].
RowPick rowPick(WidgetRef ref, String page, String key) {
  final picked = ref.watch(
    pickedProvider(page).select((held) => held?.contains(key)),
  );
  final notifier = ref.read(pickedProvider(page).notifier);
  return (
    picked: picked,
    toggle: () => notifier.toggle(key),
    start: () => notifier.start(key),
  );
}

/// One thing kept, a row of a [SavedGroup]: a tap plays it. While the page is
/// picking a tap picks it instead, and a long press starts the picking.
class SavedRow extends StatelessWidget {
  /// Creates the row.
  const SavedRow({
    super.key,
    required this.title,
    required this.onTap,
    this.detail,
    this.footer,
    this.leading = const Icon(Icons.play_arrow_rounded),
    this.trailing,
    this.pick,
  });

  /// Its part in picking; null on a row that cannot be picked.
  final RowPick? pick;

  /// What it is.
  final String title;

  /// Plays it.
  final VoidCallback onTap;

  /// The line under [title].
  final String? detail;

  /// Anything small under [detail], such as the playlists it is in.
  final Widget? footer;

  /// The mark at the start.
  final Widget leading;

  /// What can be done with it.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    final footer = this.footer;
    final picked = pick?.picked;
    final row = ListTile(
      contentPadding: const EdgeInsetsDirectional.only(
        start: AppTokens.cardPadding,
        end: AppTokens.spaceSmall,
      ),
      minTileHeight: AppTokens.playButton,
      leading: SizedBox(
        width: AppTokens.minTarget,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: picked == null ? leading : AppPickMark(picked: picked),
        ),
      ),
      iconColor: Theme.of(context).colorScheme.primary,
      title: Text(title),
      subtitle: detail == null && footer == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (detail != null) Text(detail),
                if (footer != null) ...[
                  const SizedBox(height: AppTokens.spaceTiny),
                  footer,
                ],
              ],
            ),
      // What can be done with one waits until the picking ends.
      trailing: picked == null ? trailing : null,
      onTap: picked == null ? onTap : pick!.toggle,
      onLongPress: picked == null ? pick?.start : null,
    );
    return picked == null ? row : Semantics(checked: picked, child: row);
  }
}
