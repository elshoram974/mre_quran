import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app/router.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/layout/adaptive_layout.dart';
import '../../../core/layout/orientation_hold.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_inert.dart';
import '../../../core/widgets/app_notice.dart';
import '../../../core/widgets/app_page_scaffold.dart';
import '../../../core/widgets/app_tile_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../settings/application/digits_provider.dart';
import '../application/compass_provider.dart';
import '../application/prayer_provider.dart';
import '../domain/magnetic_field.dart';
import '../domain/prayer_times.dart';
import '../domain/qibla.dart';
import 'prayer_labels.dart';
import 'prayer_no_place.dart';
import 'qibla_compass.dart';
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

/// Whether a phone tilted [angle] degrees from flat still has a heading; one
/// that cannot tell its tilt is taken at its word.
bool _readable(double? angle) => angle == null || angle <= 60;

/// What the page shows, so a change from one to another cross-fades.
enum _View { compass, noPlace, error }

class _QiblaPageState extends ConsumerState<QiblaPage> {
  PrayerResult _result = PrayerResult.ok;
  bool _locating = false;

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final result = await ref.read(prayerProvider.notifier).locate();
      if (!mounted) return;
      setState(() => _result = result);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
    if (_result == PrayerResult.locationDenied && mounted) {
      await warnLocation(context, ref, retry: _locate);
    }
  }

  /// A fix for the Qibla alone, from the person's tap.
  Future<void> _take() async {
    final came = await ref.read(qiblaFixProvider.notifier).take();
    if (!came && mounted) await warnLocation(context, ref, retry: _take);
  }

  // A person who left and came back may have walked: read again.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => ref.invalidate(qiblaFixProvider),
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
    final data = state.value;
    final place = ref.watch(qiblaPlaceProvider);
    final fix = ref.watch(qiblaFixProvider);
    final fixed = fix.value != null;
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
    } else if (data != null && place == null) {
      body = ContentContainer(
        key: const ValueKey(_View.noPlace),
        child: PrayerNoPlace(
          denied: _result == PrayerResult.locationDenied,
          onLocate: _locate,
          onChooseMap: () => context.push(AppRoute.prayerLocationPicker.path),
        ),
      );
    } else {
      // Loading or loaded, it is the same compass: it comes alive in place.
      body = ContentContainer(
        key: const ValueKey(_View.compass),
        child: _Compass(
          qibla: place == null ? null : qiblaBearing(place),
          source: _Source(
            place: place,
            fixed: fixed,
            locating: fix.isLoading,
            onTake: _take,
          ),
        ),
      );
    }
    return OrientationHoldScope(
      orientations: upright ? const [DeviceOrientation.portraitUp] : const [],
      child: AppPageScaffold(
        title: l10n.qiblaTitle,
        // Also while the place the person asked for is being read.
        loading:
            state.isLoading || fix.isLoading || (_locating && place == null),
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
  const _Compass({required this.qibla, required this.source});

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
              source,
              const SizedBox(height: 8),
              if (noSensorNote != null)
                AppNotice(noSensorNote)
              else ...[
                _FlatHint(live: !inert),
                const SizedBox(height: 8),
                AppNotice(l10n.qiblaHintCalibrate, icon: Icons.gesture),
              ],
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
      aligned: trusted && (pointing ?? false) && _readable(tilt?.angle),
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
    final readable =
        qibla == null ||
        ref.watch(phoneTiltProvider.select((tilt) => _readable(tilt?.angle)));
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final digits = ref.watch(digitsFormatterProvider);
    final pointing =
        qibla != null && (ref.watch(qiblaPointingProvider(qibla)) ?? false);
    final aligned = trusted && pointing && readable;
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

/// Where the direction is worked out from, how old or how exact that is, and
/// the way to take the phone's place again. Keeping it is doing nothing.
class _Source extends ConsumerWidget {
  const _Source({
    required this.place,
    required this.fixed,
    required this.locating,
    required this.onTake,
  });

  /// Null while the saved place loads: the card is in its place already.
  final PrayerPlace? place;
  final bool fixed;
  final bool locating;
  final VoidCallback onTake;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final digits = ref.watch(displayDigitsFormatterProvider);
    final language = Localizations.localeOf(context).languageCode;
    final accuracy = place?.accuracy;
    final takenAt = place?.takenAt;
    // Always two lines, so nothing under the card moves as it fills.
    final detail = fixed && accuracy != null
        ? l10n.qiblaAccuracy(digits('${math.max(1, accuracy.round())}'))
        : takenAt != null
        ? l10n.qiblaTakenAt(
            digits(DateFormat.yMMMd(language).format(takenAt)),
            digits(DateFormat.jm(language).format(takenAt)),
          )
        : place?.name ?? ' ';
    return AppTileCard(
      key: const ValueKey('qiblaSource'),
      icon: Icons.my_location,
      title: locating
          ? l10n.qiblaLocating
          : fixed
          ? l10n.qiblaFromHere
          : l10n.qiblaFromSaved,
      subtitle: '$detail\n${l10n.qiblaTapToUpdate}',
      onTap: locating || place == null ? null : onTake,
    );
  }
}
