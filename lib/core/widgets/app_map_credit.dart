import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../l10n/l10n.dart';
import '../links/link_opener.dart';
import '../theme/app_tokens.dart';

/// A small ⓘ button that shows who made the map data, with the link its
/// licence (ODbL) asks for, on tap.
class AppMapCredit extends ConsumerStatefulWidget {
  /// Creates the button, closed.
  const AppMapCredit({super.key});

  @override
  ConsumerState<AppMapCredit> createState() => _AppMapCreditState();
}

class _AppMapCreditState extends ConsumerState<AppMapCredit> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: _shown
          ? scheme.surface.withValues(alpha: AppTokens.mapCreditOpacity)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(AppTokens.radiusField),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.mapCreditTooltip,
            onPressed: () => setState(() => _shown = !_shown),
            icon: Icon(
              Icons.info_outline,
              size: AppTokens.mapCreditIcon,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (_shown)
            Flexible(
              child: InkWell(
                onTap: () =>
                    openLinkOrSay(context, ref, AppConfig.osmCopyright),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    0,
                    AppTokens.spaceTiny,
                    AppTokens.spaceMedium,
                    AppTokens.spaceTiny,
                  ),
                  child: Text(
                    l10n.mosquesAttribution,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
