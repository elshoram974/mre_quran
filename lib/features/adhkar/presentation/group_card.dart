import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_art_tile.dart';
import '../../settings/application/digits_provider.dart';
import '../domain/adhkar_collection.dart';
import 'adhkar_art.dart';

/// A compact tile for one group, so a screen shows many at once: the picture,
/// the name, and how many lists are inside. A tap opens the group.
class GroupCard extends ConsumerWidget {
  /// Creates a tile for [group] holding [count] lists.
  const GroupCard({super.key, required this.group, required this.count});

  /// The group it opens.
  final AdhkarGroup group;

  /// Number of lists inside.
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final digits = ref.watch(digitsFormatterProvider);
    final title = group.title(Localizations.localeOf(context).languageCode);
    final subtitle = context.l10n.adhkarListCount(count, digits(count));
    final picture = AdhkarPicture.values.byName(group.icon.name);
    return AppArtTile(
      asset: picture.asset,
      draw: picture.draw,
      disc: ArtDisc.dhikr,
      label: title,
      subtitle: subtitle,
      onTap: () => context.push(AppRoute.adhkarGroupPath(group.id)),
    );
  }
}
