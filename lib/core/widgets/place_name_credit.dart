import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/l10n.dart';
import '../links/link_opener.dart';
import '../maps/google_storage.dart';
import '../theme/app_tokens.dart';

/// The glyph that stands for Google Maps as a source. A plain Material Icons
/// pin, not Google's logo or any mark of theirs.
const IconData googleMapsSourceIcon = Icons.place_outlined;

/// The glyph that stands for OpenStreetMap: a plain Material Icons globe, not
/// the project's logo, which its trademark policy does not let an app use.
const IconData openStreetMapSourceIcon = Icons.public;

/// The one quiet line, at the foot of what shows a place's name with no map to
/// say who gave it: «Google Maps» for Google's, whose terms ask that its
/// content is always clear (D-184), and OpenStreetMap's attribution, which
/// opens its copyright page, as its licence asks (D-225). Nothing for the
/// phone's own.
class PlaceNameCredit extends ConsumerWidget {
  /// Creates the credit of [source].
  const PlaceNameCredit({super.key, required this.source});

  /// Who gave the name shown; null when it is not known.
  final PlaceSource? source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final style = theme.textTheme.bodySmall?.copyWith(color: color);
    final (IconData, Widget)? line = switch (source) {
      PlaceSource.google => (
        googleMapsSourceIcon,
        Text(
          AppConfig.googleMapsName,
          style: style,
          maxLines: 1,
          softWrap: false,
        ),
      ),
      PlaceSource.openStreetMap => (
        openStreetMapSourceIcon,
        TextButton(
          onPressed: () => openLinkOrSay(context, ref, AppConfig.osmCopyright),
          child: Text(context.l10n.mosquesAttribution, style: style),
        ),
      ),
      PlaceSource.device || null => null,
    };
    if (line == null) return const SizedBox.shrink();
    final (icon, text) = line;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: AppTokens.iconSmall, color: color),
        ),
        const SizedBox(width: AppTokens.spaceTiny),
        Flexible(child: text),
      ],
    );
  }
}
