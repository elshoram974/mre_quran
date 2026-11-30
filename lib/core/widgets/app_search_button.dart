import 'package:material_ui/material_ui.dart';

import '../theme/app_tokens.dart';

/// Looks like a search field at the top of a page; a tap opens the page's
/// search. The [hint] says what is searched.
class AppSearchButton extends StatelessWidget {
  /// Creates the button.
  const AppSearchButton({super.key, required this.hint, required this.onTap});

  /// What the field would say: what the search looks through.
  final String hint;

  /// Opens the search.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: hint,
      // The node replaces its children's semantics, so it carries the tap.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTokens.minTarget + AppTokens.spaceTiny,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.cardPadding,
                vertical: AppTokens.spaceSmall,
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: scheme.onSurfaceVariant),
                  const SizedBox(width: AppTokens.spaceMedium),
                  Expanded(
                    child: Text(
                      hint,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
