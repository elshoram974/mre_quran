import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/mosque.dart';

/// «Google Maps», which Google asks to see with what its Places API gives
/// where no map of its own shows it, and whoever else it names as a source:
/// never translated, on one line, small but readable (D-142).
class MosqueAttribution extends ConsumerWidget {
  /// Creates the credit for [mosques], some of them Google's.
  const MosqueAttribution({super.key, required this.mosques});

  /// The mosques shown.
  final Iterable<Mosque> mosques;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final others = {for (final mosque in mosques) ...mosque.attributions};
    return Wrap(
      spacing: AppTokens.spaceSmall,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          AppConfig.googleMapsName,
          style: style,
          maxLines: 1,
          softWrap: false,
        ),
        for (final (:provider, :uri) in others)
          if (uri == null)
            Text(provider, style: style)
          else
            TextButton(
              onPressed: () => openLinkOrSay(context, ref, uri),
              child: Text(provider),
            ),
      ],
    );
  }
}
