import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/location_source.dart';
import '../domain/prayer_times.dart';
import 'prayer_provider.dart';

/// The place the Qibla or the mosques keep for themselves (D-234), as saved.
final ownPlaceProvider =
    AsyncNotifierProvider.family<OwnPlace, PrayerPlace?, PlaceOwner>(
      OwnPlace.new,
    );

/// Owns [ownPlaceProvider].
class OwnPlace extends AsyncNotifier<PrayerPlace?> {
  /// Creates the place of [owner].
  OwnPlace(this.owner);

  /// Whose place it is.
  final PlaceOwner owner;

  @override
  Future<PrayerPlace?> build() =>
      ref.watch(prayerRepositoryProvider).loadOwnPlace(owner);

  // A place is equal with or without its name and date, which are shown.
  @override
  bool updateShouldNotify(
    AsyncValue<PrayerPlace?> previous,
    AsyncValue<PrayerPlace?> next,
  ) => !identical(previous, next);

  /// Saves [place], and offers it to the adhan where it has none.
  Future<void> keep(PrayerPlace place) async {
    // After the first read, which would otherwise come later and undo this.
    await future;
    if (!ref.mounted) return;
    state = AsyncData(place);
    await ref.read(prayerRepositoryProvider).saveOwnPlace(owner, place);
    if (!ref.mounted) return;
    await ref.read(prayerProvider.notifier).adopt(place);
  }
}

/// The place [PlaceOwner] found while its page is open: the phone's, read as
/// it opens where location is already allowed or when the person asks, or one
/// picked on the map. Null when there is none, and the saved one serves.
final visitPlaceProvider = AsyncNotifierProvider.autoDispose
    .family<VisitPlace, PrayerPlace?, PlaceOwner>(VisitPlace.new);

/// Owns [visitPlaceProvider].
class VisitPlace extends AsyncNotifier<PrayerPlace?> {
  /// Creates the place of [owner]'s page.
  VisitPlace(this.owner);

  /// Whose page it is.
  final PlaceOwner owner;

  /// How far the mosques' place may be from a fix and still be kept: every
  /// move of it is a search over the network.
  static const double _sameSearchKm = 0.1;

  /// The place picked on the map while the page is open. A fix asked for
  /// before it was picked must not replace it, however late it comes.
  PrayerPlace? _picked;

  @override
  Future<PrayerPlace?> build() async {
    final fix = await ref.watch(locationSourceProvider).current();
    if (!ref.mounted) return null;
    if (_picked case final picked?) return picked;
    if (fix == null) return null;
    _clearProblem();
    return _settle(fix);
  }

  @override
  bool updateShouldNotify(
    AsyncValue<PrayerPlace?> previous,
    AsyncValue<PrayerPlace?> next,
  ) => !identical(previous, next);

  /// Reads the phone again when the app is come back to; a place picked on
  /// the map stays.
  void refresh() {
    if (_picked == null) ref.invalidateSelf();
  }

  /// Takes a fix from the person's tap, asking for permission if needed.
  /// Returns whether one came; [locationProblemProvider] says why not.
  Future<bool> take() async {
    final source = ref.read(locationSourceProvider);
    final held = state.value;
    final picked = _picked;
    _picked = null;
    state = const AsyncLoading<PrayerPlace?>();
    final fix = await source.current(ask: true);
    final problem = fix == null ? await source.problem() : LocationProblem.none;
    if (!ref.mounted) return fix != null;
    ref
        .read(locationProblemProvider.notifier)
        .set(
          fix == null && problem == LocationProblem.none
              ? LocationProblem.noFix
              : problem,
        );
    if (fix == null) {
      _picked = picked;
      state = AsyncData(held);
      return false;
    }
    final settled = await _settle(fix);
    if (ref.mounted) state = AsyncData(settled);
    return true;
  }

  /// Uses [place], picked on the map.
  Future<void> choose(PrayerPlace place) async {
    // Before any wait: a read under way looks here when it ends.
    _picked = place;
    _clearProblem();
    state = AsyncData(place);
    await _settle(place);
  }

  void _clearProblem() =>
      ref.read(locationProblemProvider.notifier).set(LocationProblem.none);

  /// Saves [place] as [owner]'s own and returns what was saved. The mosques'
  /// is rounded as every saved place is, and stays put while the phone is
  /// within [_sameSearchKm] of it; the Qibla's is as exact as it came.
  Future<PrayerPlace> _settle(PrayerPlace place) async {
    var kept = place;
    if (owner == PlaceOwner.mosques) {
      final saved = await ref.read(ownPlaceProvider(owner).future);
      kept =
          saved != null &&
              !saved.picked &&
              !place.picked &&
              saved.distanceKm(place) <= _sameSearchKm
          ? saved.withTakenAt(place.takenAt)
          : place.rounded();
    }
    if (ref.mounted) {
      unawaited(ref.read(ownPlaceProvider(owner).notifier).keep(kept));
    }
    return kept;
  }
}

/// A place as a page shows it: [place], [from] whose saved place it is, and
/// whether it is where the phone is [now].
typedef ShownPlace = ({PrayerPlace place, PlaceOwner from, bool now});

/// The place [PlaceOwner] works from: what this visit found, else its own
/// saved one, else the newest of the others' (D-234). Null while none of them
/// has one.
final shownPlaceProvider = Provider.autoDispose.family<ShownPlace?, PlaceOwner>(
  (ref, owner) {
    final adhan = ref.watch(prayerProvider).value?.place;
    if (owner == PlaceOwner.adhan) {
      return adhan == null ? null : (place: adhan, from: owner, now: false);
    }
    final visit = ref.watch(visitPlaceProvider(owner)).value;
    if (visit != null) {
      return (place: visit, from: owner, now: !visit.picked);
    }
    final own = ref.watch(ownPlaceProvider(owner)).value;
    if (own != null) return (place: own, from: owner, now: false);
    ShownPlace? newest;
    for (final other in PlaceOwner.values) {
      if (other == owner) continue;
      final place = other == PlaceOwner.adhan
          ? adhan
          : ref.watch(ownPlaceProvider(other)).value;
      if (place == null) continue;
      final held = newest?.place.takenAt;
      final taken = place.takenAt;
      // One saved before the date was kept counts as the oldest.
      if (newest == null ||
          taken != null && (held == null || taken.isAfter(held))) {
        newest = (place: place, from: other, now: false);
      }
    }
    return newest;
  },
);
