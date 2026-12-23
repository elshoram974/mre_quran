import 'dart:async';

import 'package:flutter/widgets.dart';

import '../widgets/app_pin_map.dart';
import 'google_storage.dart';

/// What a place is called, and who said so.
@immutable
class PlaceName {
  /// Creates the name.
  const PlaceName(this.text, this.source);

  /// The name, such as "Nasr City, Cairo, Egypt".
  final String text;

  /// Who gave it, so that they can be credited beside it.
  final PlaceSource source;
}

/// Finds what a place is called, from its coordinates.
abstract interface class PlaceNameSource {
  /// The name of [point] in [locale], such as "Nasr City, Cairo, Egypt", or
  /// null when it cannot be found (offline, or no geocoder on the phone).
  /// Completing [cancel] says the answer is no longer wanted.
  Future<PlaceName?> nameOf(
    MapPoint point,
    Locale locale, {
    Future<void>? cancel,
  });
}

/// Asks [preferred] and [other] at the same time, so that the second answer
/// is already on its way if the first gives none (D-225).
///
/// [preferred]'s name is used when it comes within [patience]; after that the
/// first name either of them gives. [last] is asked only when neither has one.
class ParallelPlaceNameSource implements PlaceNameSource {
  /// Creates the race.
  const ParallelPlaceNameSource(
    this.preferred,
    this.other, {
    this.last,
    this.patience = const Duration(milliseconds: 1500),
  });

  /// Whose name is used when it comes in time.
  final PlaceNameSource preferred;

  /// Asked together with [preferred].
  final PlaceNameSource other;

  /// Asked when both give nothing; null where the phone has no geocoder.
  final PlaceNameSource? last;

  /// How long [preferred] is waited on before [other]'s name will do.
  final Duration patience;

  @override
  Future<PlaceName?> nameOf(
    MapPoint point,
    Locale locale, {
    Future<void>? cancel,
  }) async {
    var cancelled = false;
    // [other] is dropped once a name is chosen. [preferred] is not: a slow
    // answer of its must still count against it (Google's circuit breaker).
    final stopOther = Completer<void>();
    void stop() {
      if (!stopOther.isCompleted) stopOther.complete();
    }

    unawaited(
      cancel?.then((_) {
        cancelled = true;
        stop();
      }),
    );
    final first = _ask(preferred, point, locale, cancel);
    final second = _ask(other, point, locale, stopOther.future);
    final name =
        await first.timeout(patience, onTimeout: () => null) ??
        await _firstName(first, second);
    stop();
    if (name != null || cancelled || last == null) return name;
    return _ask(last!, point, locale, cancel);
  }

  /// The source's name, or null when it fails in any way.
  static Future<PlaceName?> _ask(
    PlaceNameSource source,
    MapPoint point,
    Locale locale,
    Future<void>? cancel,
  ) async {
    try {
      return await source.nameOf(point, locale, cancel: cancel);
    } on Object {
      return null;
    }
  }

  /// The first name either gives; null when both give none.
  static Future<PlaceName?> _firstName(
    Future<PlaceName?> a,
    Future<PlaceName?> b,
  ) {
    final found = Completer<PlaceName?>();
    var left = 2;
    for (final answer in [a, b]) {
      unawaited(
        answer.then((name) {
          left--;
          if (!found.isCompleted && (name != null || left == 0)) {
            found.complete(name);
          }
        }),
      );
    }
    return found.future;
  }
}

/// Names the point under a moving pin: waits until it has stayed for [delay],
/// and only the latest question is ever answered.
class PlaceNamer {
  /// Creates the namer.
  PlaceNamer({this.delay = const Duration(milliseconds: 500)});

  /// How long the pin must stay before its place is looked up.
  final Duration delay;

  Timer? _timer;
  Completer<void>? _dropped;

  /// Asks [source] what [point] is called, dropping the question before it.
  /// [onName] gets the name, or null when none can be found; it is not called
  /// for a question that was dropped.
  void ask(
    PlaceNameSource source,
    MapPoint point,
    Locale locale,
    void Function(PlaceName? name) onName,
  ) {
    cancel();
    final dropped = _dropped = Completer<void>();
    _timer = Timer(delay, () async {
      PlaceName? name;
      try {
        name = await source.nameOf(point, locale, cancel: dropped.future);
      } on Object {
        name = null;
      }
      if (dropped.isCompleted) return;
      // Answered: nothing is left to drop, and a source still working (a
      // slow Google) is left to finish.
      _dropped = null;
      onName(name);
    });
  }

  /// Drops the question under way.
  void cancel() {
    _timer?.cancel();
    final dropped = _dropped;
    if (dropped != null && !dropped.isCompleted) dropped.complete();
  }
}
