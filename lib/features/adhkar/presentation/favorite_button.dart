import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../application/favorites_provider.dart';
import '../domain/adhkar_collection.dart';
import '../domain/adhkar_progress.dart';
import '../domain/dhikr.dart';

/// A star that adds a list, or one dhikr, to the favourites or takes it out.
class FavoriteButton extends ConsumerWidget {
  /// Creates the star for the list [collectionId].
  const FavoriteButton({super.key, required String collectionId})
    : _id = collectionId;

  /// Creates the star for [dhikr] of [collection].
  FavoriteButton.dhikr(AdhkarCollection collection, Dhikr dhikr, {super.key})
    : _id = AdhkarProgress.key(collection, dhikr);

  final String _id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final starred = ref.watch(isAdhkarFavoriteProvider(_id));
    final l10n = context.l10n;
    return IconButton(
      tooltip: starred ? l10n.adhkarFavoriteRemove : l10n.adhkarFavoriteAdd,
      isSelected: starred,
      icon: const Icon(Icons.star_border_rounded),
      selectedIcon: Icon(
        Icons.star_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      onPressed: () => ref.read(adhkarFavoritesProvider.notifier).toggle(_id),
    );
  }
}
