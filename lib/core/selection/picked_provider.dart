import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What is picked on the page named by the key, or null when it is not
/// picking. It ends when the page is left.
final pickedProvider = NotifierProvider.autoDispose
    .family<Picked, Set<String>?, String>(Picked.new);

/// Holds [pickedProvider].
class Picked extends Notifier<Set<String>?> {
  /// Creates the picks of [page].
  Picked(this.page);

  /// The page they are picked on.
  final String page;

  @override
  Set<String>? build() => null;

  /// Starts picking, with [key] picked when given.
  void start([String? key]) => state = {?key};

  /// Picks [key], or unpicks it.
  void toggle(String key) {
    final held = state;
    if (held == null) return;
    state = held.contains(key) ? held.difference({key}) : {...held, key};
  }

  /// Picks all of [keys], or unpicks them when they are all picked.
  void toggleAll(Iterable<String> keys) {
    final held = state;
    if (held == null) return;
    state = keys.every(held.contains)
        ? held.difference(keys.toSet())
        : {...held, ...keys};
  }

  /// Ends picking.
  void clear() => state = null;
}
