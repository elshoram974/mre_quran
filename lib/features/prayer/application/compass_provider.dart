import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../../core/time/ticking_clock.dart';
import '../data/compass_platform.dart';
import '../data/location_source.dart';
import '../domain/magnetic_field.dart';
import '../domain/prayer_times.dart';
import '../domain/qibla.dart';
import 'prayer_provider.dart';

/// What the phone's sensors say at one moment, on the screen as drawn.
@immutable
class CompassReading {
  /// Creates a reading.
  const CompassReading({required this.heading, this.tilt});

  /// The way the top of the screen points, in degrees clockwise from
  /// magnetic north.
  final double heading;

  /// How the phone is held, toward the edges of the screen as drawn, or null
  /// where that cannot be told.
  final PhoneTilt? tilt;
}

/// The phone as a compass: which way the top of its screen points, and how
/// it is held.
abstract interface class CompassSource {
  /// Starts listening when the stream does and stops when it is cancelled.
  /// Emits an error when the device has no usable sensors.
  Stream<CompassReading> readings();
}

/// Reads the accelerometer, the magnetic field and how the screen is turned
/// on the device. None needs a permission, and nothing leaves the device.
///
/// The sensors count from the device's own top edge and the dial is drawn up
/// the screen, so each reading is turned by the screen's turn on the device
/// ([screenHeading], [PhoneTilt.turned]): a tablet or an unfolded phone,
/// whose screen turns with it whatever the app asks, points right held any
/// way up. No reading comes before the screen's turn is known.
class SensorsCompassSource implements CompassSource {
  /// Creates the source. Tests give it their own streams.
  const SensorsCompassSource({
    this.gravity = gravityReadings,
    this.field = magneticFieldReadings,
    this.screen = screenQuarterTurns,
  });

  /// Opens the accelerometer ([gravityReadings]).
  final Stream<DeviceAxes> Function() gravity;

  /// Opens the magnetic field ([magneticFieldReadings]).
  final Stream<DeviceAxes> Function() field;

  /// Opens the screen's quarter turns on the device ([screenQuarterTurns]).
  final Stream<int> Function() screen;

  @override
  Stream<CompassReading> readings() {
    late final StreamController<CompassReading> controller;
    final subscriptions = <StreamSubscription<Object?>>[];
    controller = StreamController<CompassReading>(
      onListen: () {
        final headings = HeadingFilter();
        final tilts = TiltFilter();
        int? turns;
        void send() {
          final heading = headings.heading;
          final quarterTurns = turns;
          if (heading == null || quarterTurns == null) return;
          controller.add(
            CompassReading(
              heading: screenHeading(heading, quarterTurns),
              tilt: tilts.tilt?.turned(quarterTurns),
            ),
          );
        }

        subscriptions
          // A turn of the screen is shown at once, not at the next reading.
          ..add(
            screen().listen((value) {
              turns = value;
              send();
            }, onError: controller.addError),
          )
          // One accelerometer subscription serves both: the tilt is gravity
          // itself, and the heading needs gravity to know which way is down.
          // It takes the gravity the tilt has steadied, not the raw reading.
          ..add(
            gravity().listen(
              (reading) => tilts.add(reading.x, reading.y, reading.z),
              onError: controller.addError,
            ),
          )
          ..add(
            field().listen((reading) {
              final heading = headings.addWith(
                tilts,
                reading.x,
                reading.y,
                reading.z,
              );
              if (heading != null) send();
            }, onError: controller.addError),
          );
      },
      onCancel: () async {
        await Future.wait([
          for (final subscription in subscriptions) subscription.cancel(),
        ]);
      },
    );
    return controller.stream;
  }
}

/// Provides the compass. Tests override it.
final compassSourceProvider = Provider<CompassSource>(
  (ref) => const SensorsCompassSource(),
);

/// What the sensors say while the Qibla page is open; an error when the
/// device has no compass. It is the one subscription to them: the page reads
/// it through [compassHeadingProvider], [compassMissingProvider] and
/// [phoneTiltProvider].
final compassReadingProvider = StreamProvider.autoDispose<CompassReading>(
  (ref) => ref.watch(compassSourceProvider).readings(),
);

/// Where the phone is now, for the Qibla while its page is open, or null:
/// taken as it opens where location is already allowed, whatever place the
/// prayer times use, else when the person asks ([QiblaFix.take]).
final qiblaFixProvider =
    AsyncNotifierProvider.autoDispose<QiblaFix, PrayerPlace?>(QiblaFix.new);

/// Owns [qiblaFixProvider].
class QiblaFix extends AsyncNotifier<PrayerPlace?> {
  @override
  Future<PrayerPlace?> build() => ref.watch(locationSourceProvider).current();

  /// Takes a fix from the person's tap, asking for permission if needed. The
  /// place saved for prayer times is left as it is. Returns whether one came.
  Future<bool> take() async {
    final source = ref.read(locationSourceProvider);
    final held = state.value;
    state = const AsyncLoading<PrayerPlace?>();
    final place = await source.current(ask: true);
    final problem = place == null
        ? await source.problem()
        : LocationProblem.none;
    if (!ref.mounted) return place != null;
    ref
        .read(locationProblemProvider.notifier)
        .set(
          place == null && problem == LocationProblem.none
              ? LocationProblem.noFix
              : problem,
        );
    state = AsyncData(place ?? held);
    return place != null;
  }
}

/// Where the Qibla is worked out from: the fix just taken, else the saved
/// place. The saved one may be a kilometre behind, which is the same place for
/// prayer times and not for a direction near the Kaaba.
final qiblaPlaceProvider = Provider.autoDispose<PrayerPlace?>((ref) {
  final saved = ref.watch(prayerProvider.select((state) => state.value?.place));
  if (saved == null) return null;
  return ref.watch(qiblaFixProvider).value ?? saved;
});

/// The Earth's magnetic field at the person's saved place today, from the
/// World Magnetic Model, or null while there is no place. Worked out once
/// each time the Qibla page opens: the field moves by about a tenth of a
/// degree in a year.
final magneticFieldProvider = Provider.autoDispose<MagneticField?>((ref) {
  final place = ref.watch(prayerProvider.select((state) => state.value?.place));
  if (place == null) return null;
  return magneticField(
    latitude: place.latitude,
    longitude: place.longitude,
    year: decimalYear(ref.watch(clockProvider)()),
    altitude: (place.altitude ?? 0) / 1000,
  );
});

/// The way the top of the screen points while the Qibla page is open, in
/// degrees clockwise from true north, or null before the first reading and on a device with no
/// compass. Every heading the page shows comes through here.
///
/// The sensors count from magnetic north and the Qibla's bearing from true
/// north, so this is where the one becomes the other: the magnetic
/// declination at the saved place ([magneticFieldProvider]) is added.
final compassHeadingProvider = Provider.autoDispose<double?>((ref) {
  final magnetic = ref.watch(compassReadingProvider).value?.heading;
  if (magnetic == null) return null;
  return ref.watch(magneticFieldProvider)?.trueFromMagnetic(magnetic) ??
      magnetic;
});

/// Whether the device turned out to have no usable compass.
final compassMissingProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(compassReadingProvider).hasError,
);

/// How the phone is held, or null while that is not known: before the first
/// reading, and on a device that cannot tell or has no compass.
final phoneTiltProvider = Provider.autoDispose<PhoneTilt?>((ref) {
  final reading = ref.watch(compassReadingProvider);
  return reading.hasError ? null : reading.value?.tilt;
});

/// How close to the Qibla, in degrees, the phone must come to count as
/// facing it.
const double qiblaTolerance = 4;

/// How far from the Qibla, in degrees, the phone must turn away before it no
/// longer counts as facing it. Wider than [qiblaTolerance], so a hand that
/// trembles at the edge does not make the claim blink on and off.
const double qiblaRelease = 6;

/// Whether the phone points at the Qibla, the bearing [qibla]: it comes in at
/// [qiblaTolerance] and goes out only past [qiblaRelease]. Null until the
/// compass reads.
final qiblaPointingProvider = NotifierProvider.autoDispose
    .family<QiblaPointing, bool?, double>(QiblaPointing.new);

/// Owns [qiblaPointingProvider].
class QiblaPointing extends Notifier<bool?> {
  /// Follows the compass against the Qibla bearing [qibla].
  QiblaPointing(this.qibla);

  /// The Qibla's bearing from true north, in degrees.
  final double qibla;

  @override
  bool? build() {
    final heading = ref.watch(compassHeadingProvider);
    if (heading == null) return null;
    final away = angleBetween(heading, qibla).abs();
    return (stateOrNull ?? false)
        ? away <= qiblaRelease
        : away <= qiblaTolerance;
  }
}
