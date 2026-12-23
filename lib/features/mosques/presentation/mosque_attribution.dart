import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/mosque.dart';

/// Where mosques come from: «Google Maps», which Google asks to see with what
/// its Places API gives where no map of its own shows it, and whoever else it
/// names as a source, and «OpenStreetMap». Text, never a logo; never
/// translated, each on one line, small but readable (D-142).
class MosqueAttribution extends ConsumerWidget {
  /// Creates the credit for [mosques]: Google's name when any is Google's.
  const MosqueAttribution({
    super.key,
    required this.mosques,
    this.openStreetMap = false,
    this.links = true,
  });

  /// The mosques shown.
  final Iterable<Mosque> mosques;

  /// Whether OpenStreetMap is named too.
  final bool openStreetMap;

  /// Whether a source with a page opens it; off inside a tappable row.
  final bool links;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final others = {for (final mosque in mosques) ...mosque.attributions};
    Widget name(String text) =>
        Text(text, style: style, maxLines: 1, softWrap: false);
    return Wrap(
      spacing: AppTokens.spaceMedium,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (mosques.any((mosque) => mosque.fromGoogle))
          name(AppConfig.googleMapsName),
        for (final (:provider, :uri) in others)
          if (uri == null || !links)
            Text(provider, style: style)
          else
            TextButton(
              onPressed: () => openLinkOrSay(context, ref, uri),
              child: Text(provider),
            ),
        if (openStreetMap) name(AppConfig.openStreetMapName),
      ],
    );
  }
}
