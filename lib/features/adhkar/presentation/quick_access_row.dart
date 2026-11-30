import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../domain/adhkar_collection.dart';
import 'adhkar_icons.dart';
import 'adhkar_steps_sheet.dart';

/// The lists people reach for most, one tap from the top of the page: the
/// daily adhkar, the dua of istikhara, the duas of the Quran, ruqyah.
///
/// A list that is not in the catalog is left out, so a trimmed data file never
/// leaves a dead chip.
class QuickAccessRow extends StatelessWidget {
  /// Creates the row from [catalog].
  const QuickAccessRow({super.key, required this.catalog, this.except});

  /// Where the lists are looked up.
  final AdhkarCatalog catalog;

  /// A list not to repeat here because the page already shows it large.
  final String? except;

  /// Collection ids in the order they show.
  static const List<String> ids = [
    'morning',
    'evening',
    'sleep',
    'after_prayer',
    'hisn_28',
    'quran_duas',
    'ruqya',
    'prophetic_duas',
  ];

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final items = [
      for (final id in ids)
        if (id != except) ?catalog.byId(id),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    // A handful of chips, so a plain row: it is as tall as they are, and they
    // grow with the text size instead of being cut by a fixed height.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppTokens.minTarget),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: AppTokens.spaceSmall,
          children: [
            for (final collection in items)
              ActionChip(
                avatar: Icon(adhkarIconData(collection.icon), size: 18),
                label: Text(collection.title(language)),
                onPressed: () {
                  AdhkarSteps.show(context, collectionId: collection.id);
                },
              ),
          ],
        ),
      ),
    );
  }
}
