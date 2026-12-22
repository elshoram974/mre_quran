import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/maps/google_storage.dart';
import '../../../core/maps/place_search.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../../core/widgets/app_place_search.dart';
import '../../settings/application/digits_provider.dart';
import '../application/place_search_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/prayer_times.dart';
import 'prayer_labels.dart';
import 'location_problem_notice.dart';

/// Lets a person choose the coordinates used for prayer times without asking
/// for device-location permission.
class PrayerLocationPickerPage extends ConsumerStatefulWidget {
  /// Creates the location picker.
  const PrayerLocationPickerPage({super.key});

  @override
  ConsumerState<PrayerLocationPickerPage> createState() =>
      _PrayerLocationPickerPageState();
}

class _PrayerLocationPickerPageState
    extends ConsumerState<PrayerLocationPickerPage> {
  final AppPinMapController _mapController = AppPinMapController();
  PrayerPlace? _selected;
  PrayerPlace? _deviceFix;
  MapPoint? _cameraTarget;
  bool _mapInteractionStarted = false;
  bool _restoredSavedPlace = false;
  bool _locating = false;

  /// Whether the chosen place is being saved: the alerts are planned again for
  /// it, which takes a moment, and the page says so rather than seem stuck.
  bool _saving = false;

  /// What the chosen place is called, found in the background as it is chosen,
  /// the language it is in, who gave it, and whether it may be saved with the
  /// place (a suggestion's Google text is shown but never saved: D-184).
  String? _selectedName;
  String? _selectedLanguage;
  PlaceSource? _selectedSource;
  bool _selectedNameKept = false;
  PrayerPlace? _selectedNameFor;
  Timer? _nameTimer;

  PrayerResult _locationResult = PrayerResult.ok;

  @override
  void dispose() {
    _nameTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formatDigits = ref.watch(displayDigitsFormatterProvider);
    final stored = ref.watch(prayerProvider).value?.place;
    final selected = _selected ?? stored;
    final initial = selected == null
        ? _world
        : (latitude: selected.latitude, longitude: selected.longitude);
    if (stored != null && !_restoredSavedPlace) {
      _restoredSavedPlace = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _restoreSavedPlace(stored),
      );
    }
    return AppPageScaffold(
      title: l10n.prayerMapTitle,
      // The search bar above and the save panel below sit beside the map, not
      // over it, so the map's own buttons and the pin are never covered; only
      // the suggestions float over them while a place is searched.
      body: AppPlaceSearch(
        hintText: l10n.prayerMapSearchHint,
        searchTooltip: l10n.prayerMapSearch,
        near: () => _cameraTarget,
        coordinatesLabel: (point) => l10n.prayerPlaceLine(
          formatPrayerCoordinate(point.latitude, formatDigits),
          formatPrayerCoordinate(point.longitude, formatDigits),
        ),
        nameOf: (point) async =>
            (await ref
                    .read(placeNameSourceProvider)
                    .nameOf(
                      PrayerPlace(point.latitude, point.longitude),
                      Localizations.localeOf(context),
                    ))
                ?.text,
        onPicked: _selectSuggestion,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              if (_locating || _saving) const LinearProgressIndicator(),
              Expanded(
                child: AppPinMap(
                  initial: initial,
                  zoom: selected == null ? _worldZoom : _placeZoom,
                  controller: _mapController,
                  onMoveStarted: () => _mapInteractionStarted = true,
                  onMove: (target) => _cameraTarget = target,
                  onIdle: _selectCameraTarget,
                ),
              ),
              SafeArea(
                top: false,
                child: ConstrainedBox(
                  // Small screens and large text: the panel scrolls rather than
                  // push the map away.
                  constraints: BoxConstraints(
                    // Of the room left above what floats over the page.
                    maxHeight: math.min(
                      MediaQuery.sizeOf(context).height * 0.5,
                      (constraints.maxHeight -
                              MediaQuery.paddingOf(context).bottom) *
                          0.7,
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppTokens.gutterCompact,
                      AppTokens.spaceMedium,
                      AppTokens.gutterCompact,
                      AppTokens.spaceMedium,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ChosenPlace(
                          hint: l10n.prayerMapHint,
                          online: l10n.prayerMapOnline,
                          place: selected == null
                              ? l10n.prayerMapNoPlace
                              // The name once it is found, else the numbers.
                              : selected.name != null ||
                                    _selectedNameFor == selected
                              ? l10n.prayerPlaceNamed(
                                  selected.name ?? _selectedName!,
                                )
                              : l10n.prayerPlaceLine(
                                  formatPrayerCoordinate(
                                    selected.latitude,
                                    formatDigits,
                                  ),
                                  formatPrayerCoordinate(
                                    selected.longitude,
                                    formatDigits,
                                  ),
                                ),
                          chosen: selected != null,
                        ),
                        if (_locationResult == PrayerResult.locationDenied) ...[
                          const SizedBox(height: AppTokens.spaceSmall),
                          LocationProblemNotice(
                            fallback: l10n.prayerLocationUnavailable,
                          ),
                        ],
                        const SizedBox(height: AppTokens.spaceSmall),
                        // A button with words: the way to the phone's own
                        // location is not left to an icon.
                        FilledButton.tonalIcon(
                          onPressed: _locating || _saving
                              ? null
                              : _useDeviceLocation,
                          icon: const Icon(Icons.my_location_outlined),
                          label: Text(l10n.prayerMapCurrentLocation),
                        ),
                        const SizedBox(height: AppTokens.spaceSmall),
                        FilledButton(
                          onPressed: selected == null || _saving ? null : _save,
                          child: _saving
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                    const SizedBox(width: AppTokens.spaceSmall),
                                    Text(l10n.prayerMapSaving),
                                  ],
                                )
                              : Text(l10n.prayerMapSave),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _useDeviceLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final place = await ref
        .read(prayerProvider.notifier)
        .previewDeviceLocation();
    if (!mounted) return;
    setState(() => _locating = false);
    if (place != null) {
      final MapPoint target = (
        latitude: place.latitude,
        longitude: place.longitude,
      );
      setState(() {
        _selected = place;
        _deviceFix = place;
        _cameraTarget = target;
        _locationResult = PrayerResult.ok;
      });
      _nameSelected(place);
      await _animateTo(target);
    } else {
      setState(() => _locationResult = PrayerResult.locationDenied);
    }
  }

  /// Looks up what [place] is called, a moment after the map stops moving, so
  /// panning does not ask for a name at every step.
  void _nameSelected(PrayerPlace place) {
    _nameTimer?.cancel();
    if (place.name != null) return;
    _nameTimer = Timer(const Duration(milliseconds: 500), () async {
      final locale = Localizations.localeOf(context);
      final name = await ref
          .read(placeNameSourceProvider)
          .nameOf(place, locale);
      if (!mounted || _selected != place || name == null) return;
      setState(() {
        _selectedName = name.text;
        _selectedLanguage = locale.languageCode;
        _selectedSource = name.source;
        _selectedNameKept = true;
        _selectedNameFor = place;
      });
    });
  }

  Future<void> _restoreSavedPlace(PrayerPlace place) async {
    if (!mounted || _mapInteractionStarted) return;
    final MapPoint target = (
      latitude: place.latitude,
      longitude: place.longitude,
    );
    setState(() {
      _selected = place;
      _cameraTarget = target;
    });
    _nameSelected(place);
    await _animateTo(target);
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    final point = suggestion.point;
    if (point == null) return;
    final place = PrayerPlace(point.latitude, point.longitude);
    final name = suggestion.label;
    final kept = suggestion.storableLabel != null;
    setState(() {
      _selected = place;
      _deviceFix = null;
      _cameraTarget = point;
      if (name != null) {
        _selectedName = name;
        _selectedLanguage = Localizations.localeOf(context).languageCode;
        _selectedSource = suggestion.source;
        _selectedNameKept = kept;
        _selectedNameFor = place;
      }
    });
    // A text that may not be saved (Google's suggestions) is shown, and the
    // point is named again, which may be.
    if (kept) {
      _nameTimer?.cancel();
    } else {
      _nameSelected(place);
    }
    await _animateTo(point);
  }

  Future<void> _animateTo(MapPoint target) =>
      _mapController.moveTo(target, _placeZoom);

  void _selectCameraTarget() {
    final target = _cameraTarget;
    if (target == null || !_mapInteractionStarted) return;
    final place = PrayerPlace(target.latitude, target.longitude);
    setState(() => _selected = place);
    _nameSelected(place);
  }

  Future<void> _save() async {
    final selected = _selected;
    if (selected == null || _saving) return;
    setState(() => _saving = true);
    // Keep the name found for it, so the prayer page can say it at once.
    final named =
        selected.name == null &&
            _selectedNameFor == selected &&
            _selectedNameKept
        ? selected.withName(
            _selectedName,
            language: _selectedLanguage,
            source: _selectedSource,
          )
        : selected;
    try {
      await ref
          .read(prayerProvider.notifier)
          .setPlace(named, automaticLocation: selected == _deviceFix);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (mounted) context.pop();
  }

  static const MapPoint _world = (latitude: 20, longitude: 0);

  /// Zoom that shows the whole world, before a place is chosen.
  static const double _worldZoom = 1.5;

  /// Zoom that shows a neighbourhood around a chosen place.
  static const double _placeZoom = 14;
}

/// What to do on the map, the place now chosen, and what the map needs.
class _ChosenPlace extends StatelessWidget {
  const _ChosenPlace({
    required this.hint,
    required this.online,
    required this.place,
    required this.chosen,
  });

  final String hint;
  final String online;
  final String place;
  final bool chosen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.touch_app_outlined, size: 20, color: scheme.primary),
              const SizedBox(width: AppTokens.spaceSmall),
              Expanded(child: Text(hint, style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                chosen ? Icons.location_on : Icons.location_off_outlined,
                size: 20,
                color: chosen ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppTokens.spaceSmall),
              Expanded(
                child: Text(
                  place,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: chosen ? FontWeight.w700 : null,
                    color: chosen ? null : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(
            online,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
