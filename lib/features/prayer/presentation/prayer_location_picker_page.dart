import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/maps/google_storage.dart';
import '../../../core/maps/place_name.dart';
import '../../../core/maps/place_search.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_badge.dart';
import '../../../core/widgets/app_pin_map.dart';
import '../../../core/widgets/app_place_search.dart';
import '../../../core/widgets/place_name_credit.dart';
import '../../settings/application/digits_provider.dart';
import '../application/place_providers.dart';
import '../application/prayer_provider.dart';
import '../domain/prayer_times.dart';
import '../domain/qibla.dart';
import 'qibla_heading_mark.dart';
import 'prayer_labels.dart';
import 'location_problem_notice.dart';
import '../../../core/maps/place_name_provider.dart';

/// Lets a person choose a place on the map without asking for device-location
/// permission: the place of the prayer times, which is saved, or a place to
/// look for mosques around, which only goes back to who asked (D-196).
class PrayerLocationPickerPage extends ConsumerStatefulWidget {
  /// Creates the picker of the prayer place.
  const PrayerLocationPickerPage({super.key})
    : searchOnly = false,
      from = null,
      owner = PlaceOwner.adhan;

  /// Creates the picker of [owner]'s place, the mosques' or the Qibla's: it
  /// opens at [from], pops with the choice and saves nothing itself.
  const PrayerLocationPickerPage.searchAround({
    super.key,
    this.from,
    this.owner = PlaceOwner.mosques,
  }) : searchOnly = true;

  /// Whose place is being chosen.
  final PlaceOwner owner;

  /// Whether the choice is only searched around, never saved.
  final bool searchOnly;

  /// Where a [searchOnly] picker opens; the whole world without one.
  final PrayerPlace? from;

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

  /// Whether the map is moving: the pin is then over nowhere the phone is.
  bool _mapMoving = false;
  bool _restoredStart = false;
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
  final PlaceNamer _namer = PlaceNamer();

  /// The place whose name is being looked up.
  PrayerPlace? _namingFor;

  /// The place no one could name.
  PrayerPlace? _unnamed;

  /// What was picked in the search, in its own words, where those may not be
  /// saved (D-184): it heads the card, over the name that will be.
  (PrayerPlace, String)? _picked;

  PrayerResult _locationResult = PrayerResult.ok;

  /// The place the map opens at: the one asked for, or the saved one.
  PrayerPlace? get _start =>
      widget.searchOnly ? widget.from : ref.read(prayerProvider).value?.place;

  @override
  void dispose() {
    _namer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formatDigits = ref.watch(displayDigitsFormatterProvider);
    // Watched for the saved place, which may still be read as the page opens.
    ref.watch(prayerProvider);
    final start = _start;
    final selected = _selected ?? start;
    // Which way the phone points means something only where the phone is: a
    // fix read on this page, or the one the Qibla's page read.
    final qibla = widget.owner == PlaceOwner.qibla;
    final here = qibla
        ? ref.watch(visitPlaceProvider(PlaceOwner.qibla)).value
        : null;
    final onHere =
        !_mapMoving &&
        selected != null &&
        (selected == _deviceFix?.rounded() ||
            (here != null && !here.picked && selected == here.rounded()) ||
            selected == _deviceFix ||
            (here != null && !here.picked && selected == here));
    final initial = selected == null
        ? _world
        : (latitude: selected.latitude, longitude: selected.longitude);
    if (start != null && !_restoredStart) {
      _restoredStart = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore(start));
    }
    final name = selected == null
        ? null
        : selected.name ??
              (_selectedNameFor == selected ? _selectedName : null);
    // Who gave the name shown.
    final nameSource = selected?.name != null
        ? selected?.nameSource
        : _selectedNameFor == selected
        ? _selectedSource
        : null;
    final coordinates = selected == null
        ? null
        : l10n.prayerPlaceLine(
            formatPrayerCoordinate(selected.latitude, formatDigits),
            formatPrayerCoordinate(selected.longitude, formatDigits),
          );
    final (headline, detail) = switch ((selected, name, coordinates)) {
      _ when _picked != null && _picked?.$1 == selected => _pickedLines(
        _picked!.$2,
        saved: _selectedNameKept && _selectedNameFor == selected
            ? _selectedName
            : null,
      ),
      (_, final name?, _) => _headline(name),
      (final chosen?, _, final coordinates?) when _namingFor == chosen => (
        l10n.prayerMapNaming,
        coordinates,
      ),
      (final chosen?, _, final coordinates?) when _unnamed == chosen => (
        coordinates,
        l10n.prayerMapNameFailed,
      ),
      (_, _, final coordinates?) => (coordinates, null),
      _ => (l10n.prayerMapNoPlace, null),
    };
    final panel = _PlacePanel(
      headline: headline,
      detail: detail,
      // OpenStreetMap is credited for a name it gave (ODbL, D-225).
      credit: nameSource == PlaceSource.openStreetMap
          ? const PlaceNameCredit(source: PlaceSource.openStreetMap)
          : null,
      chosen: selected != null,
      note: switch (widget.owner) {
        PlaceOwner.adhan => l10n.prayerMapOnline,
        PlaceOwner.qibla => l10n.qiblaPlaceMapNote,
        PlaceOwner.mosques => l10n.mosquePlaceNote,
      },
      saveLabel: switch (widget.owner) {
        PlaceOwner.adhan => l10n.prayerMapSave,
        PlaceOwner.qibla => l10n.qiblaPlaceUse,
        PlaceOwner.mosques => l10n.mosquePlaceSearch,
      },
      notice: _locationResult == PrayerResult.locationDenied
          ? LocationProblemNotice(fallback: l10n.prayerLocationUnavailable)
          : null,
      saving: _saving,
      onSave: selected == null || _saving ? null : _save,
    );
    final map = AppPinMap(
      initial: initial,
      zoom: selected == null ? _worldZoom : _zoomAt(selected),
      controller: _mapController,
      // For the Qibla: the way to the Kaaba from the pin, and which way the
      // phone points.
      route: qibla && selected != null ? qiblaRoute : null,
      underPin: qibla && onHere ? const QiblaHeadingMark() : null,
      onMoveStarted: () {
        _mapInteractionStarted = true;
        if (qibla) setState(() => _mapMoving = true);
      },
      onMove: (target) => _cameraTarget = target,
      onIdle: () {
        if (_mapMoving) setState(() => _mapMoving = false);
        _selectCameraTarget();
      },
      hint: switch (widget.owner) {
        PlaceOwner.adhan => l10n.prayerMapHint,
        PlaceOwner.qibla => l10n.qiblaPlaceHint,
        PlaceOwner.mosques => l10n.mosquePlaceHint,
      },
      actions: [
        AppMapAction.myLocation(
          tooltip: l10n.prayerMapCurrentLocation,
          busy: _locating,
          onPressed: _saving ? null : _useDeviceLocation,
        ),
      ],
    );
    // The search field stands in the bar; the panel below (or beside) sits
    // off the map, so the map's own buttons and the pin are never covered.
    return AppPlaceSearch(
      title: switch (widget.owner) {
        PlaceOwner.adhan => l10n.prayerMapTitle,
        PlaceOwner.qibla => l10n.qiblaPlaceTitle,
        PlaceOwner.mosques => l10n.mosquePlaceTitle,
      },
      hintText: l10n.prayerMapSearchHint,
      searchTooltip: l10n.prayerMapSearch,
      // The middle of the world, where the map first stands, is near no one.
      near: () => selected == null ? null : _cameraTarget,
      coordinatesLabel: (point) => l10n.prayerPlaceLine(
        formatPrayerCoordinate(point.latitude, formatDigits),
        formatPrayerCoordinate(point.longitude, formatDigits),
      ),
      nameOf: (point) async =>
          (await ref
                  .read(placeNameSourceProvider)
                  .nameOf(point, Localizations.localeOf(context)))
              ?.text,
      onPicked: _selectSuggestion,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final window = MediaQuery.sizeOf(context);
          final insets = MediaQuery.viewPaddingOf(context);
          // The screen's own edge beside the panel: a cutout, or the
          // system's buttons. The panel's other side meets the map.
          final edge = Directionality.of(context) == TextDirection.rtl
              ? insets.left
              : insets.right;
          final beside =
              window.width >= AppTokens.mapPanelWidth * 2 &&
              window.width > window.height;
          final scroll = SingleChildScrollView(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppTokens.gutterCompact,
              vertical: AppTokens.spaceSmall,
            ),
            child: Align(
              alignment: AlignmentDirectional.topCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTokens.mapCardMaxWidth,
                ),
                child: panel,
              ),
            ),
          );
          // One Flex either way, so turning the phone keeps the same map.
          return Flex(
            direction: beside ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Beside the panel the map would run to the screen's foot, where
              // its buttons and credit would lie under the mini player or the
              // system's bar: it ends above them.
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    bottom: beside ? insets.bottom : 0,
                  ),
                  child: map,
                ),
              ),
              if (beside)
                SizedBox(
                  width: AppTokens.mapPanelWidth + edge,
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: edge,
                      bottom: insets.bottom,
                    ),
                    child: scroll,
                  ),
                )
              else
                SafeArea(
                  top: false,
                  maintainBottomViewPadding: true,
                  child: ConstrainedBox(
                    // Small screens and large text: the panel scrolls
                    // rather than push the map away.
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        0,
                        math.min(
                          window.height * 0.5,
                          constraints.maxHeight -
                              insets.bottom -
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
    );
  }

  /// The lines for a place [picked] in the search: its name as picked, then
  /// the rest of it, or what it will be [saved] as once that is found.
  static (String, String?) _pickedLines(String picked, {String? saved}) {
    final (headline, rest) = _headline(picked);
    if (saved == null) return (headline, rest);
    final (first, others) = _headline(saved);
    return (headline, first == headline ? others : saved);
  }

  /// A place's name as two lines: its first part, then the rest.
  static (String, String?) _headline(String name) {
    final at = name.indexOf(RegExp('[,،]'));
    if (at <= 0) return (name, null);
    final rest = name.substring(at + 1).trim();
    return (name.substring(0, at).trim(), rest.isEmpty ? null : rest);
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
        _picked = null;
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
    _namer.cancel();
    _unnamed = null;
    _namingFor = null;
    if (place.name != null) return;
    setState(() => _namingFor = place);
    final locale = Localizations.localeOf(context);
    _namer.ask(
      ref.read(placeNameSourceProvider),
      (latitude: place.latitude, longitude: place.longitude),
      locale,
      (name) {
        if (!mounted || _selected != place) return;
        setState(() {
          _namingFor = null;
          if (name == null) {
            _unnamed = place;
            return;
          }
          _selectedName = name.text;
          _selectedLanguage = locale.languageCode;
          _selectedSource = name.source;
          _selectedNameKept = true;
          _selectedNameFor = place;
        });
      },
    );
  }

  Future<void> _restore(PrayerPlace place) async {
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
    final place = PrayerPlace(
      point.latitude,
      point.longitude,
      takenAt: DateTime.now(),
      picked: true,
    );
    final name = suggestion.label;
    final kept = suggestion.storableLabel != null;
    setState(() {
      _selected = place;
      _picked = name != null && !kept ? (place, name) : null;
      _deviceFix = null;
      _cameraTarget = point;
      _locationResult = PrayerResult.ok;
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
      _namer.cancel();
      _namingFor = null;
    } else {
      _nameSelected(place);
    }
    await _animateTo(point);
  }

  Future<void> _animateTo(MapPoint target) => _mapController.moveTo(
    target,
    widget.owner == PlaceOwner.qibla ? qiblaZoom(target) : _placeZoom,
  );

  double _zoomAt(PrayerPlace place) => widget.owner == PlaceOwner.qibla
      ? qiblaZoom((latitude: place.latitude, longitude: place.longitude))
      : _placeZoom;

  void _selectCameraTarget() {
    final target = _cameraTarget;
    if (target == null || !_mapInteractionStarted) return;
    final place = PrayerPlace(
      target.latitude,
      target.longitude,
      takenAt: DateTime.now(),
      picked: true,
    );
    // At rest where the choice already is (the map was moved there, or only
    // resized): its name, and the height the phone read, are kept.
    if (place == (_selected ?? _start)?.rounded()) return;
    setState(() {
      _selected = place;
      _picked = null;
      _locationResult = PrayerResult.ok;
    });
    _nameSelected(place);
  }

  Future<void> _save() async {
    final selected = _selected;
    if (selected == null || _saving) return;
    // Keep the name found for it, so the page it goes to can say it at once.
    // A text that may not be saved may still be shown where nothing is.
    // Every choice is kept, so only a text that may be saved goes with it
    // (D-184).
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
    if (widget.searchOnly) {
      context.pop(named);
      return;
    }
    setState(() => _saving = true);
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
    required this.headline,
    required this.detail,
    required this.credit,
    required this.chosen,
    required this.note,
    required this.saveLabel,
    required this.notice,
    required this.saving,
    required this.onSave,
  });

  /// The place's name, or what stands for it until one is chosen or found.
  final String headline;

  /// The rest of the name, or the numbers while it is looked up.
  final String? detail;

  /// Who gave the name, where the map does not say; null when nothing is due.
  final Widget? credit;
  final bool chosen;

  /// What is worth knowing before choosing.
  final String note;

  /// What the button does with the choice.
  final String saveLabel;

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
          // Said again by a screen reader when the choice changes.
          Semantics(
            liveRegion: true,
            container: true,
            child: Row(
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
                        headline,
                        style: chosen
                            ? theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              )
                            : theme.textTheme.bodyLarge?.copyWith(color: muted),
                      ),
                      if (detail case final detail?)
                        Text(
                          detail,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.spaceSmall),
          Text(note, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          ?credit,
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
                : Text(saveLabel),
          ),
        ],
      ),
    );
  }
}
