import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_fields/mre_fields.dart';

import '../config/app_config.dart';
import '../diagnostics/app_logger.dart';
import '../l10n/l10n.dart';
import '../maps/google_storage.dart';
import '../maps/place_search.dart';
import '../maps/place_suggestions_provider.dart';
import '../theme/app_tokens.dart';
import 'app_map_credit.dart';
import 'app_notice.dart';
import 'app_page_scaffold.dart';
import 'app_pin_map.dart';

/// A page searched from its bar: a place search field stands where the title
/// would, over [child] (a map), with suggestions as the name is typed,
/// floating over [child] without moving it.
///
/// The keyboard covers the page's foot rather than move the map. The list
/// keeps clear of it and scrolls under the bar. It closes on a pick, a tap
/// outside, and the back button.
class AppPlaceSearch extends ConsumerStatefulWidget {
  /// Creates the search.
  const AppPlaceSearch({
    super.key,
    required this.title,
    required this.hintText,
    required this.searchTooltip,
    required this.onPicked,
    required this.coordinatesLabel,
    required this.child,
    this.near,
    this.nameOf,
  });

  /// What the page is, said to a screen reader.
  final String title;

  /// What the empty field says.
  final String hintText;

  /// The search button's name.
  final String searchTooltip;

  /// Called with the place chosen.
  final ValueChanged<PlaceSuggestion> onPicked;

  /// Writes a point's coordinates, for a place without a name.
  final String Function(MapPoint point) coordinatesLabel;

  /// The middle of the map, which nearer places are preferred to.
  final MapPoint? Function()? near;

  /// Names a point the search found without a name.
  final Future<String?> Function(MapPoint point)? nameOf;

  /// The page, under the suggestions.
  final Widget child;

  @override
  ConsumerState<AppPlaceSearch> createState() => _AppPlaceSearchState();
}

class _AppPlaceSearchState extends ConsumerState<AppPlaceSearch> {
  final TextEditingController _text = TextEditingController();
  bool _open = false;

  /// The field in the bar, and where it was last drawn: the list stands
  /// under it where the page is wider than a search needs.
  final GlobalKey _field = GlobalKey();
  Rect? _fieldAt;

  void _findField() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final box = _field.currentContext?.findRenderObject();
    if (!mounted || box is! RenderBox || !box.hasSize) return;
    final at = box.localToGlobal(Offset.zero) & box.size;
    if (at != _fieldAt) setState(() => _fieldAt = at);
  });

  /// The list's room at the two sides of a page [width] wide: under the field
  /// on a wide one, and the whole width but a margin on a phone held up.
  (double, double) _listSides(double width) {
    final field = _fieldAt;
    if (field == null || width < AppTokens.searchMaxWidth) {
      return (AppTokens.gutterCompact, AppTokens.gutterCompact);
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final start = rtl ? width - field.right : field.left;
    return (start, math.max(0, width - start - field.width));
  }

  /// Whether the point of a place that was tapped is being fetched (Google's
  /// suggestions have none until picked), and whether that failed.
  bool _picking = false;
  bool _pickFailed = false;

  /// The text the list was closed on: a pending debounce does not reopen it.
  String? _settled;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _close() {
    _settled = _text.text;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_open) setState(() => _open = false);
  }

  void _search(String text, {int? shortest}) {
    setState(() {
      _open = true;
      _pickFailed = false;
    });
    ref
        .read(placeSuggestionsProvider.notifier)
        .search(
          text,
          locale: Localizations.localeOf(context),
          near: widget.near?.call(),
          shortest: shortest ?? PlaceSuggestionsNotifier.minLength,
          nameOf: widget.nameOf,
        );
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = ref.watch(placeSuggestionsProvider);
    final showing = _open && suggestions.query.isNotEmpty;
    if (showing) _findField();
    return PopScope(
      canPop: !showing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AppPageScaffold(
        title: widget.title,
        // A map starts right under the bar: nothing scrolls there.
        scrollEdge: false,
        resizeForKeyboard: false,
        // Centred where the bar is wider than a search needs.
        titleContent: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppTokens.searchMaxWidth,
            ),
            child: TapRegion(
              key: _field,
              groupId: this,
              onTapOutside: (_) {
                if (_open && ref.read(placeSuggestionsProvider).query != '') {
                  _close();
                } else {
                  FocusManager.instance.primaryFocus?.unfocus();
                }
              },
              child: MRETextField(
                controller: _text,
                hintText: widget.hintText,
                showClearButton: true,
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppTokens.spaceMedium,
                  vertical: AppTokens.spaceSnug,
                ),
                suffixIcon: IconButton(
                  tooltip: widget.searchTooltip,
                  onPressed: () => _submit(_text.text),
                  icon: const Icon(Icons.search),
                ),
                textInputAction: TextInputAction.search,
                debounceDuration: AppTokens.searchDebounce,
                onTap: () => setState(() => _open = true),
                onChanged: (text) {
                  _settled = null;
                  if (text.trim().characters.length <
                      PlaceSuggestionsNotifier.minLength) {
                    ref.read(placeSuggestionsProvider.notifier).clear();
                  }
                },
                onChangedDebounced: (text) {
                  if (text != _settled && text == _text.text) _search(text);
                },
                onFieldSubmitted: _submit,
              ),
            ),
          ),
        ),
        // Under the bar, which the page starts only its own height down: the
        // status bar's room is still to be kept.
        body: SafeArea(
          bottom: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned.fill(child: widget.child),
                if (showing)
                  PositionedDirectional(
                    top: AppTokens.spaceTiny,
                    start: _listSides(constraints.maxWidth).$1,
                    end: _listSides(constraints.maxWidth).$2,
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppTokens.searchMaxWidth,
                        ),
                        child: TapRegion(
                          groupId: this,
                          child: _panel(
                            context,
                            suggestions,
                            // Clear of the keyboard, which covers the page.
                            math.max(
                              0,
                              math.min(
                                AppTokens.suggestionsMaxHeight,
                                constraints.maxHeight -
                                    MediaQuery.viewInsetsOf(context).bottom -
                                    AppTokens.spaceSmall,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The keyboard's search key and the button: asks at once, however short.
  void _submit(String text) {
    if (text.trim().isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _settled = text;
    _search(text, shortest: 1);
  }

  Widget _panel(
    BuildContext context,
    PlaceSuggestions state,
    double maxHeight,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final places = state.places ?? const <PlaceSuggestion>[];
    final Widget? message = state.failed || _pickFailed
        ? Column(
            children: [
              AppNotice(l10n.placeSearchFailed, error: true),
              TextButton(
                onPressed: () => _search(state.query, shortest: 1),
                child: Text(l10n.retry),
              ),
            ],
          )
        : places.isNotEmpty
        ? null
        : state.loading
        ? Semantics(
            liveRegion: true,
            child: Text(l10n.placeSearching, textAlign: TextAlign.center),
          )
        : AppNotice(l10n.prayerMapNoResults, error: true);
    // The list stands clear of the screen's edges, so its rows keep no room
    // for a cutout there.
    return MediaQuery.removePadding(
      context: context,
      removeLeft: true,
      removeRight: true,
      child: Material(
        key: const ValueKey('place-suggestions'),
        color: theme.colorScheme.surfaceContainerHigh,
        elevation: AppTokens.suggestionsElevation,
        borderRadius: BorderRadius.circular(AppTokens.radiusField),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.loading || _picking) const LinearProgressIndicator(),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    if (message != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.all(
                          AppTokens.spaceMedium,
                        ),
                        child: message,
                      )
                    else
                      for (final place in places) _tile(context, place),
                    // Who gave the places: OpenStreetMap's licence and Google's
                    // terms each ask for their credit here too.
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _credit(context, places),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _credit(BuildContext context, List<PlaceSuggestion> places) {
    final google = places.any((place) => place.source == PlaceSource.google);
    final others =
        places.isEmpty || places.any((p) => p.source != PlaceSource.google);
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (google)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              end: AppTokens.spaceSmall,
            ),
            child: Text(
              AppConfig.googleMapsName,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        if (others) const Flexible(child: AppMapCredit()),
      ],
    );
  }

  /// Chooses [place]: a suggestion with no point yet (Google's) is asked for
  /// it first, and the list stays until it comes.
  Future<void> _pick(PlaceSuggestion place) async {
    if (_picking) return;
    if (place.point != null) {
      _close();
      widget.onPicked(place);
      return;
    }
    setState(() {
      _picking = true;
      _pickFailed = false;
    });
    try {
      final picked = await ref
          .read(placeSuggestionSourceProvider)
          .pick(
            place,
            locale: Localizations.localeOf(context),
            near: widget.near?.call(),
          );
      if (!mounted) return;
      setState(() => _picking = false);
      _close();
      widget.onPicked(picked);
    } on Object catch (error) {
      AppLogger.debug('Place pick failed: ${error.runtimeType}');
      if (mounted) {
        setState(() {
          _picking = false;
          _pickFailed = true;
        });
      }
    }
  }

  Widget _tile(BuildContext context, PlaceSuggestion place) {
    final point = place.point;
    final coordinates = point == null ? null : widget.coordinatesLabel(point);
    final title = place.name ?? coordinates;
    final subtitle = place.name == null ? null : place.detail ?? coordinates;
    return ListTile(
      leading: const Icon(Icons.place_outlined),
      title: Text(title ?? ''),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: () => _pick(place),
    );
  }
}
