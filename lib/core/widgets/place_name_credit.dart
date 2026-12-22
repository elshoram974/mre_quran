import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';

/// «Google Maps», small, beside a place's name that Google gave and that
/// shows with no Google map under it: Google's terms ask that it is always
/// clear which content is Google's (D-184). Never translated, on one line.
class PlaceNameCredit extends StatelessWidget {
  /// Creates the credit.
  const PlaceNameCredit({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      AppConfig.googleMapsName,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      maxLines: 1,
      softWrap: false,
    );
  }
}
