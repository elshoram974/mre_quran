import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/layout/orientation_hold.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/compass_provider.dart';
import '../application/place_providers.dart';
import '../application/prayer_provider.dart';
import '../data/location_source.dart';
import '../domain/magnetic_field.dart';
import '../domain/prayer_times.dart';
import '../domain/qibla.dart';
import 'prayer_labels.dart';
import 'place_card.dart';
import 'prayer_no_place.dart';
import 'qibla_compass.dart';
import 'qibla_heading_mark.dart';
import '../../permissions/presentation/permission_warning.dart';

/// A compass that points to the Qibla from the person's approximate place.
/// Everything is worked out on the phone: the place stays on the device and
/// the sensors need no permission.
///
/// The page is drawn at once, before the place has loaded: the dial and the
/// hints are in their places, dimmed and inert, and the bar says it is
/// loading. It comes alive where it stands when the place arrives.
///
/// The dial is drawn up the screen, and the heading is of the top of the
/// screen: the compass turns the sensors' reading by the screen's turn on the
/// device, so a tablet, whose screen turns with it whatever the app asks,
/// points right held any way up. A phone's screen is held upright while the
/// page is in sight all the same, so the page does not swing round as the
/// phone is laid flat. Next to a magnetic pole, where no compass works, the
/// page says so and never claims to face the Qibla.
class QiblaPage extends ConsumerStatefulWidget {
  /// Creates the page.
  const QiblaPage({super.key});

  @override
  ConsumerState<QiblaPage> createState() => _QiblaPageState();
}

/// What the page shows, so a change from one to another cross-fades.
enum _View { compass, noPlace, error }

class _QiblaPageState extends ConsumerState<QiblaPage> {
  /// A fix for the Qibla alone, from the person's tap.
  Future<void> _take() async {
    final came = await ref.read(visitPlaceProvider(_owner).notifier).take();
    if (!came && mounted) await warnLocation(context, ref, retry: _take);
  }

  /// Opens the map at [from]; what is picked there is the Qibla's place.
  Future<void> _chooseOnMap(PrayerPlace? from) async {
    final chosen = await context.push<PrayerPlace>(
      AppRoute.qiblaPlace.path,
      extra: from,
    );
    if (chosen == null || !mounted) return;
    await ref.read(visitPlaceProvider(_owner).notifier).choose(chosen);
  }

  static const PlaceOwner _owner = PlaceOwner.qibla;

  static ({double latitude, double longitude}) _pointOf(PrayerPlace place) =>
      (latitude: place.latitude, longitude: place.longitude);

  // A person who left and came back may have walked: read again.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(visitPlaceProvider(_owner).notifier).refresh(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(prayerProvider);
    final shown = ref.watch(shownPlaceProvider(_owner));
    final place = shown?.place;
    final visit = ref.watch(visitPlaceProvider(_owner));
    final own = ref.watch(ownPlaceProvider(_owner));
    final loading = state.isLoading || own.isLoading || visit.isLoading;
    final upright = canHoldOrientation(context);
    final Widget body;
    if (state.hasError) {
      body = EmptyState(
        key: const ValueKey(_View.error),
        icon: Icons.error_outline,
        title: l10n.adhkarLoadError,
        message: '',
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(prayerProvider),
      );
    } else if (!loading && place == null) {
      body = ContentContainer(
        key: const ValueKey(_View.noPlace),
        child: PrayerNoPlace(
          title: l10n.qiblaNoPlaceTitle,
          message: l10n.qiblaNoPlaceBody,
          denied: ref.watch(locationProblemProvider) != LocationProblem.none,
          onLocate: _take,
          onChooseMap: () => _chooseOnMap(null),
        ),
      );
    } else {
      // Loading or loaded, it is the same compass: it comes alive in place.
      body = ContentContainer(
        key: const ValueKey(_View.compass),
        child: _Compass(
          qibla: place == null ? null : qiblaBearing(place),
          // Only a fix of this visit is where the person is.
          elsewhere: place != null && !loading && !(shown?.now ?? false),
          nearKaaba: place != null && metresToKaaba(_pointOf(place)) < 500,
          onLocate: _take,
          source: PlaceCard(
            key: const ValueKey('qiblaSource'),
            owner: _owner,
            shown: shown,
            locating: visit.isLoading,
            onLocate: _take,
            onOpenMap: () => _chooseOnMap(place),
            route: qiblaRoute,
            // Which way the phone points means something only where it is.
            underPin: (shown?.now ?? false) ? const QiblaHeadingMark() : null,
            zoom: place == null ? 14 : qiblaZoom(_pointOf(place)),
          ),
        ),
      );
    }
    return OrientationHoldScope(
      orientations: upright ? const [DeviceOrientation.portraitUp] : const [],
      child: AppPageScaffold(
        title: l10n.qiblaTitle,
        // Also while the phone is being asked where it is.
        loading: loading,
        body: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppTokens.motionMedium,
          child: body,
        ),
      ),
    );
  }
}

class _Compass extends ConsumerWidget {
  const _Compass({
    required this.qibla,
    required this.elsewhere,
    required this.nearKaaba,
    required this.onLocate,
    required this.source,
  });

  /// Whether the direction is from a saved or a picked place, not from where
  /// the phone is now.
  final bool elsewhere;

  /// Whether the Kaaba is a few steps away, where a fix's error turns the
  /// direction.
  final bool nearKaaba;

  /// Takes the phone's place.
  final VoidCallback onLocate;

  /// Where the direction is from.
  final Widget source;

  /// The Qibla's bearing, or null while the place is loading: everything is
  /// drawn in its place, inert.
  final double? qibla;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final qibla = this.qibla;
    final inert = qibla == null;
    final digits = ref.watch(digitsFormatterProvider);
    // The heading and the tilt change many times a second: only the dial and
    // the lines that follow them are rebuilt, not the whole page. Nothing is
    // read from the sensors before there is a bearing to turn to.
    final noSensor = !inert && ref.watch(compassMissingProvider);
    // How far a compass can be trusted where the person is.
    final zone = inert
        ? null
        : ref.watch(magneticFieldProvider.select((field) => field?.zone));
    // Facing the Qibla is not claimed where the dial cannot be trusted.
    final trusted = zone != CompassZone.blackout;
    String? line;
    String? semanticLabel;
    String? noSensorNote;
    if (qibla != null) {
      final degrees = digits(qibla.round());
      final point = compassPointName(l10n, CompassPoint.of(qibla));
      line = l10n.qiblaDirectionLine(degrees, point);
      semanticLabel = l10n.qiblaSemantics(degrees, point);
      if (noSensor) {
        // The dial's angle is from true north; whoever finds north with a
        // hand compass needs it from magnetic north.
        final onCompass =
            ref.watch(magneticFieldProvider)?.magneticFromTrue(qibla) ?? qibla;
        noSensorNote = l10n.qiblaNoSensor(digits(onCompass.round() % 360));
      }
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final dial = math.min(constraints.maxWidth, 360.0);
        return AppInert(
          inert: inert,
          child: ListView(
            padding: pagePadding(context),
            children: [
              _DirectionLine(line),
              const SizedBox(height: 16),
              Center(
                child: SizedBox.square(
                  dimension: dial,
                  child: _Dial(
                    qibla: qibla,
                    trusted: trusted,
                    letters: [
                      l10n.compassLetterNorth,
                      l10n.compassLetterEast,
                      l10n.compassLetterSouth,
                      l10n.compassLetterWest,
                    ],
                    semanticLabel: semanticLabel,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!noSensor) _TurnLine(qibla: qibla, trusted: trusted),
              const SizedBox(height: 16),
              if (zone == CompassZone.blackout) ...[
                AppNotice(l10n.qiblaZoneBlackout, important: true),
                const SizedBox(height: 8),
              ] else if (zone == CompassZone.caution) ...[
                AppNotice(
                  l10n.qiblaZoneCaution,
                  icon: Icons.warning_amber_rounded,
                ),
                const SizedBox(height: 8),
              ],
              if (noSensorNote != null)
                AppNotice(noSensorNote)
              else ...[
                _FlatHint(live: !inert),
                const SizedBox(height: 8),
                AppNotice(l10n.qiblaHintCalibrate, icon: Icons.gesture),
              ],
              const SizedBox(height: 8),
              // Above the place they speak of; the dial and its hints do not
              // move as they come.
              if (elsewhere) ...[
                AppNotice(
                  l10n.qiblaNotHere,
                  important: true,
                  action: TextButton.icon(
                    onPressed: onLocate,
                    icon: const Icon(Icons.my_location),
                    label: Text(l10n.qiblaUpdatePlace),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (nearKaaba) ...[
                AppNotice(l10n.qiblaNearKaaba),
                const SizedBox(height: 8),
              ],
              // What to do with the phone stays by the dial; where the
              // direction is from follows.
              source,
              const SizedBox(height: 8),
              AppNotice(l10n.qiblaPlaceNote, icon: Icons.lock_outline),
            ],
          ),
        );
      },
    );
  }
}

/// The Qibla's bearing in words. Its line is kept while the bearing is not
/// known, so nothing under it moves when the words arrive; where large text
/// needs a second line for them, the room for it eases open.
class _DirectionLine extends StatelessWidget {
  const _DirectionLine(this.text);

  final String? text;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final line = AnimatedSwitcher(
      duration: still ? Duration.zero : AppTokens.motionMedium,
      child: Text(
        text ?? '',
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    );
    // With animations off the room is simply there (and an AnimatedSize
    // cannot be given no time at all).
    if (still) return line;
    return AnimatedSize(
      duration: AppTokens.motionMedium,
      alignment: AlignmentDirectional.topCenter,
      child: line,
    );
  }
}

/// The dial, redrawn with each reading of the compass.
class _Dial extends ConsumerWidget {
  const _Dial({
    required this.qibla,
    required this.trusted,
    required this.letters,
    required this.semanticLabel,
  });

  final double? qibla;

  /// Whether the dial can be trusted to say the phone faces the Qibla.
  final bool trusted;
  final List<String> letters;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qibla = this.qibla;
    final heading = qibla == null ? null : ref.watch(compassHeadingProvider);
    final tilt = qibla == null ? null : ref.watch(phoneTiltProvider);
    final pointing = qibla == null
        ? null
        : ref.watch(qiblaPointingProvider(qibla));
    return QiblaCompass(
      qibla: qibla,
      heading: heading,
      // Facing the Qibla is only claimed of a level phone, or of one that
      // cannot tell how it is held, and only where the dial can be trusted.
      aligned: trusted && (pointing ?? false) && (tilt?.level ?? true),
      tilt: tilt,
      letters: letters,
      semanticLabel: semanticLabel,
    );
  }
}

/// Which way to turn, and by how many degrees: rebuilt only when that whole
/// number, pointing at the Qibla, or being level changes. Its line is kept
/// before the first reading, so nothing under it moves when one comes.
class _TurnLine extends ConsumerWidget {
  const _TurnLine({required this.qibla, required this.trusted});

  final double? qibla;

  /// Whether the dial can be trusted to say the phone faces the Qibla.
  final bool trusted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qibla = this.qibla;
    final turn = qibla == null
        ? null
        : ref.watch(
            compassHeadingProvider.select(
              (heading) =>
                  heading == null ? null : angleBetween(heading, qibla).round(),
            ),
          );
    // Null where the phone cannot tell how it is held: nothing is asked of
    // it then.
    final level =
        qibla == null ||
        (ref.watch(phoneTiltProvider.select((tilt) => tilt?.level)) ?? true);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final pointing =
        qibla != null && (ref.watch(qiblaPointingProvider(qibla)) ?? false);
    final aligned = trusted && pointing && level;
    return Semantics(
      // Said aloud when the phone comes round to the Qibla, not at every
      // degree on the way.
      liveRegion: pointing,
      child: Text(
        turn == null
            ? ''
            : aligned
            ? l10n.qiblaAligned
            : pointing && !trusted
            // Next to a magnetic pole.
            ? l10n.qiblaUnconfirmed
            : pointing
            // Stood upright, the top of the phone points nowhere on the ground.
            ? l10n.qiblaHoldFlat
            : turn > 0
            ? l10n.qiblaTurnRight(digits(turn.abs()))
            : l10n.qiblaTurnLeft(digits(turn.abs())),
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          color: aligned ? theme.colorScheme.primary : null,
        ),
      ),
    );
  }
}

/// "Hold the phone flat", made live where the phone can tell how it is held:
/// it confirms a level phone, and asks again of a tilted one. Rebuilt only
/// when that changes, not with every reading.
class _FlatHint extends ConsumerWidget {
  const _FlatHint({required this.live});

  /// Whether the page is live. Inert, the hint is only the advice.
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = live
        ? ref.watch(phoneTiltProvider.select((tilt) => tilt?.level))
        : null;
    final l10n = context.l10n;
    final advice = AppNotice(l10n.qiblaHintFlat, icon: Icons.phone_android);
    if (level == null) return advice;
    // Its words change only when the phone becomes level or stops being so,
    // and that is when screen readers say them.
    return Semantics(
      liveRegion: true,
      child: level ? AppNotice(l10n.qiblaLevel, confirmed: true) : advice,
    );
  }
}
