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
import '../../../core/widgets/app_icon_badge.dart';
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
    final place = selected == null
        ? l10n.prayerMapNoPlace
        // The name once it is found, else the numbers.
        : selected.name != null || _selectedNameFor == selected
        ? l10n.prayerPlaceNamed(selected.name ?? _selectedName!)
        : l10n.prayerPlaceLine(
            formatPrayerCoordinate(selected.latitude, formatDigits),
            formatPrayerCoordinate(selected.longitude, formatDigits),
          );
    final panel = _PlacePanel(
      place: place,
      chosen: selected != null,
      online: l10n.prayerMapOnline,
      notice: _locationResult == PrayerResult.locationDenied
          ? LocationProblemNotice(fallback: l10n.prayerLocationUnavailable)
          : null,
      saving: _saving,
      onSave: selected == null || _saving ? null : _save,
    );
    final map = AppPinMap(
      initial: initial,
      zoom: selected == null ? _worldZoom : _placeZoom,
      controller: _mapController,
      onMoveStarted: () => _mapInteractionStarted = true,
      onMove: (target) => _cameraTarget = target,
      onIdle: _selectCameraTarget,
      hint: l10n.prayerMapHint,
      actions: [
        AppMapAction.myLocation(
          tooltip: l10n.prayerMapCurrentLocation,
          busy: _locating,
          onPressed: _saving ? null : _useDeviceLocation,
        ),
      ],
    );
    return AppPageScaffold(
      title: l10n.prayerMapTitle,
      loading: _locating || _saving,
      // The search bar above and the panel below (or beside) sit off the map,
      // so its own buttons and the pin are never covered; only the
      // suggestions float over it while a place is searched.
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
          builder: (context, constraints) {
            // By the window, not the room left: the keyboard must not move
            // the panel from under the map to beside it.
            final window = MediaQuery.sizeOf(context);
            final beside =
                window.width >= AppTokens.mapPanelWidth * 2 &&
                window.width > window.height;
            final bottom = MediaQuery.paddingOf(context).bottom;
            final scroll = SingleChildScrollView(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppTokens.gutterCompact,
                vertical: AppTokens.spaceSmall,
              ),
              child: panel,
            );
            // One Flex either way, so turning the phone keeps the same map.
            return Flex(
              direction: beside ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: map),
                if (beside)
                  SizedBox(
                    width: AppTokens.mapPanelWidth,
                    child: SafeArea(top: false, child: scroll),
                  )
                else
                  SafeArea(
                    top: false,
                    child: ConstrainedBox(
                      // Small screens and large text: the panel scrolls
                      // rather than push the map away.
                      constraints: BoxConstraints(
                        maxHeight: math.max(
                          0,
                          math.min(
                            window.height * 0.5,
                            constraints.maxHeight -
                                bottom -
                                AppTokens.mapMinHeight,
                          ),
                        ),
                      ),
                      child: scroll,
                    ),
                  ),
              ],
            );
          },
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

/// The place now chosen, what the map needs, and the button that keeps it.
class _PlacePanel extends StatelessWidget {
  const _PlacePanel({
    required this.place,
    required this.chosen,
    required this.online,
    required this.notice,
    required this.saving,
    required this.onSave,
  });

  final String place;
  final bool chosen;
  final String online;

  /// Why the phone's own location could not be used; null when nothing is
  /// wrong.
  final Widget? notice;
  final bool saving;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return AppCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppIconBadge(
                chosen ? Icons.location_on : Icons.location_off_outlined,
                emphasized: chosen,
              ),
              const SizedBox(width: AppTokens.spaceMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place,
                      style: chosen
                          ? theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            )
                          : theme.textTheme.bodyLarge?.copyWith(color: muted),
                    ),
                    const SizedBox(height: AppTokens.spaceTiny),
                    Text(
                      online,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (notice case final notice?) ...[
            const SizedBox(height: AppTokens.spaceSmall),
            notice,
          ],
          const SizedBox(height: AppTokens.spaceMedium),
          FilledButton(
            onPressed: onSave,
            child: saving
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox.square(
                        dimension: AppTokens.iconSmall,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                      const SizedBox(width: AppTokens.spaceSmall),
                      Flexible(child: Text(l10n.prayerMapSaving)),
                    ],
                  )
                : Text(l10n.prayerMapSave),
          ),
        ],
      ),
    );
  }
}
