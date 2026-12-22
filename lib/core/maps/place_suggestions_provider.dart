import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../diagnostics/app_logger.dart';
import '../widgets/app_pin_map.dart' show MapPoint;
import 'place_search.dart';

/// The suggestions for the words last asked about.
@immutable
class PlaceSuggestions {
  /// Creates the state; the default is nothing asked.
  const PlaceSuggestions({
    this.query = '',
    this.places,
    this.loading = false,
    this.failed = false,
  });

  /// The words asked about; empty when nothing is.
  final String query;

  /// What was found, kept while newer words are asked about; null before the
  /// first answer.
  final List<PlaceSuggestion>? places;

  /// Whether an answer is awaited.
  final bool loading;

  /// Whether no service could answer.
  final bool failed;
}

/// Asks for place suggestions; an answer to older words never replaces a
/// newer one.
class PlaceSuggestionsNotifier extends Notifier<PlaceSuggestions> {
  /// The shortest typed words worth asking about.
  static const int minLength = 3;

  /// Completed when the question in flight is no longer wanted.
  Completer<void>? _asking;

  @override
  PlaceSuggestions build() {
    ref.onDispose(_drop);
    return const PlaceSuggestions();
  }

  void _drop() {
    final asking = _asking;
    _asking = null;
    if (asking != null && !asking.isCompleted) asking.complete();
  }

  /// Forgets the words and what was found.
  void clear() {
    _drop();
    state = const PlaceSuggestions();
  }

  /// Asks about [text], unless it is shorter than [shortest]. A place found
  /// without a name is named with [nameOf].
  Future<void> search(
    String text, {
    required Locale locale,
    MapPoint? near,
    int shortest = minLength,
    Future<String?> Function(MapPoint point)? nameOf,
  }) async {
    final query = text.trim();
    if (query.isEmpty || query.characters.length < shortest) return clear();
    if (query == state.query && !state.failed) return;
    _drop();
    final asking = _asking = Completer<void>();
    state = PlaceSuggestions(query: query, places: state.places, loading: true);
    bool stale() => !ref.mounted || _asking != asking;
    try {
      final places = [
        ...await ref
            .read(placeSuggestionSourceProvider)
            .suggest(query, locale: locale, near: near, cancel: asking),
      ];
      if (stale()) return;
      state = PlaceSuggestions(query: query, places: List.of(places));
      if (nameOf == null) return;
      for (var i = 0; i < places.length; i++) {
        final point = places[i].point;
        if (places[i].name != null || point == null) continue;
        final name = await nameOf(point);
        if (stale()) return;
        if (name == null) continue;
        places[i] = places[i].named(name);
        state = PlaceSuggestions(query: query, places: List.of(places));
      }
    } on Object catch (error) {
      AppLogger.debug('Place search failed: ${error.runtimeType}');
      if (stale()) return;
      state = PlaceSuggestions(query: query, failed: true);
    }
  }
}

/// The suggestions of the place search on screen.
final placeSuggestionsProvider =
    NotifierProvider.autoDispose<PlaceSuggestionsNotifier, PlaceSuggestions>(
      PlaceSuggestionsNotifier.new,
    );
