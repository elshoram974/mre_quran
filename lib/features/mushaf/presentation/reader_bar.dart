import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_surface_style.dart';
import '../../../core/theme/app_tokens.dart';

/// A raised, rounded surface floating over the page: the reader's toolbar
/// and controls. Opaque on every platform, since glass never goes over the
/// Quran text.
class ReaderFloatingSurface extends StatelessWidget {
  /// Creates the surface around [child].
  const ReaderFloatingSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: AppTokens.spaceTiny,
    ),
    this.shape = const StadiumBorder(),
    this.soft = false,
  });

  /// Whether it floats as the tab bar does, on a hairline edge and a faint
  /// wide shadow, rather than on the reader's firmer one.
  final bool soft;

  /// Its outline: a pill, unless it holds more than one row.
  final OutlinedBorder shape;

  /// Content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = AppSurfaceStyle.of(context);
    final surface = Material(
      color: soft ? style.raised : scheme.surfaceContainerLowest,
      elevation: soft ? 0 : 3,
      shadowColor: scheme.shadow.withValues(alpha: 0.35),
      surfaceTintColor: Colors.transparent,
      shape: soft
          ? shape.copyWith(side: BorderSide(color: style.hairline))
          : shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
    if (!soft) return surface;
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: style.floatingShadow),
      child: surface,
    );
  }
}

/// The toolbar that floats at the top while the reader's bars show: the
/// index, a search field, and the page bookmark.
class ReaderToolbar extends StatelessWidget {
  /// Creates the toolbar.
  const ReaderToolbar({
    super.key,
    required this.menu,
    this.beforeSearch = const [],
    required this.searchLabel,
    required this.onSearch,
    required this.actions,
  });

  /// The leading button.
  final Widget menu;

  /// Actions between the index and search.
  final List<Widget> beforeSearch;

  /// Placeholder of the search field.
  final String searchLabel;

  /// Opens search; null where search is off, and its field is not drawn.
  final VoidCallback? onSearch;

  /// Trailing buttons.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        children: [
          ReaderFloatingSurface(child: menu),
          for (final action in beforeSearch) ...[
            const SizedBox(width: AppTokens.spaceSmall),
            ReaderFloatingSurface(child: action),
          ],
          const SizedBox(width: AppTokens.spaceSmall),
          if (onSearch == null)
            const Spacer()
          else
            Expanded(
              child: ReaderFloatingSurface(
                padding: EdgeInsets.zero,
                child: Semantics(
                  button: true,
                  label: searchLabel,
                  // The node replaces its children's semantics, so it carries
                  // the tap.
                  onTap: onSearch,
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onSearch,
                    child: SizedBox(
                      height: AppTokens.minTarget,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppTokens.spaceSmall),
                          Flexible(
                            child: Text(
                              searchLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          for (final action in actions) ...[
            const SizedBox(width: AppTokens.spaceSmall),
            ReaderFloatingSurface(child: action),
          ],
        ],
      ),
    );
  }
}

/// The pill that says where the reader is: the page, and under it the surah
/// and juz, over a thin bar showing how far into the Mushaf that is. A tap
/// opens the page scrubber.
class ReaderPlacePill extends StatelessWidget {
  /// Creates the pill.
  const ReaderPlacePill({
    super.key,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.tooltip,
    required this.onPressed,
  });

  /// Height of the pill, shared with the pills beside it.
  static const double extent = AppTokens.minTarget + 12;

  /// The page, as shown.
  final String title;

  /// The surah and juz of the page.
  final String subtitle;

  /// Position in the Mushaf, 0–1.
  final double progress;

  /// What a tap does.
  final String tooltip;

  /// Called on tap.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: '$title, $subtitle, $tooltip',
        // The node replaces its children's semantics, so it carries the tap.
        onTap: onPressed,
        excludeSemantics: true,
        child: ReaderFloatingSurface(
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: extent,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppTokens.spaceMedium + AppTokens.spaceSmall,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.expand_less_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    bottom: 0,
                    child: Directionality(
                      // The Mushaf runs right to left.
                      textDirection: TextDirection.rtl,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        color: scheme.primary,
                        backgroundColor: scheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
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
