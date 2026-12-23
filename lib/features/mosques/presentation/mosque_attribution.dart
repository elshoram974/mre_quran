import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/links/link_opener.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/place_name_credit.dart';
import '../domain/mosque.dart';

export '../../../core/widgets/place_name_credit.dart'
    show googleMapsSourceIcon, openStreetMapSourceIcon;

/// Which sources have [mosque], as their two glyphs alone; a screen reader
/// hears each by name. The list they stand in names both in words once
/// ([MosqueAttribution]).
class MosqueSourceMarks extends StatelessWidget {
  /// Creates the marks of [mosque].
  const MosqueSourceMarks({super.key, required this.mosque});

  /// The mosque marked.
  final Mosque mosque;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget mark(IconData icon, String source) => Icon(
      icon,
      size: AppTokens.iconSmall,
      color: color,
      semanticLabel: context.l10n.mosqueFromSource(source),
    );
    return Wrap(
      spacing: AppTokens.spaceSmall,
      children: [
        if (mosque.fromGoogle)
          mark(googleMapsSourceIcon, AppConfig.googleMapsName),
        if (mosque.onOpenStreetMap)
          mark(openStreetMapSourceIcon, AppConfig.openStreetMapName),
      ],
    );
  }
}

/// Where mosques come from, in words, each after its glyph: «Google Maps»,
/// which Google asks to see with what its Places API gives where no map of its
/// own shows it, and whoever else it names as a source, and «OpenStreetMap».
/// Google's name is text, never a logo, never translated, on one line, small
/// but readable (D-142).
class MosqueAttribution extends ConsumerWidget {
  /// Creates the credit for [mosques]: Google's name when any is Google's.
  const MosqueAttribution({
    super.key,
    required this.mosques,
    this.google = false,
    this.openStreetMap = false,
    this.copyright = false,
  });

  /// The mosques shown.
  final Iterable<Mosque> mosques;

  /// Whether Google Maps is named even when none of [mosques] is Google's,
  /// as when the place's name is.
  final bool google;

  /// Whether OpenStreetMap is named too.
  final bool openStreetMap;

  /// Whether OpenStreetMap is named as its licence words it, opening its
  /// copyright page.
  final bool copyright;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final others = {for (final mosque in mosques) ...mosque.attributions};
    Widget marked(IconData icon, Widget text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Icon(
            icon,
            size: AppTokens.iconSmall,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: AppTokens.spaceTiny),
        Flexible(child: text),
      ],
    );
    return Wrap(
      spacing: AppTokens.spaceMedium,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (google || mosques.any((mosque) => mosque.fromGoogle))
          marked(
            googleMapsSourceIcon,
            Text(
              AppConfig.googleMapsName,
              style: style,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        for (final (:provider, :uri) in others)
          if (uri == null)
            Text(provider, style: style)
          else
            TextButton(
              onPressed: () => openLinkOrSay(context, ref, uri),
              child: Text(provider),
            ),
        if (openStreetMap)
          marked(
            openStreetMapSourceIcon,
            copyright
                ? TextButton(
                    onPressed: () =>
                        openLinkOrSay(context, ref, AppConfig.osmCopyright),
                    child: Text(context.l10n.mosquesAttribution, style: style),
                  )
                : Text(AppConfig.openStreetMapName, style: style),
          ),
      ],
    );
  }
}
