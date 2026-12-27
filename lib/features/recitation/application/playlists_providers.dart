import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../quran_index/domain/quran_metadata.dart';
import '../data/playlists_repository.dart';
import '../domain/playlist.dart';
import 'playlist_memory_provider.dart';

/// The saved playlists. Tests override it.
final recitationPlaylistsRepositoryProvider = Provider<PlaylistsRepository>(
  (ref) => LocalPlaylistsRepository(SharedPreferencesAsync()),
);

/// The clock playlists are stamped and named ids by. Tests override it.
final playlistsClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// The generator of new playlist and entry ids: each call gives a new one,
/// built from the clock and a counter. Tests override it.
final playlistIdsProvider = Provider<String Function()>((ref) {
  final DateTime Function() clock = ref.watch(playlistsClockProvider);
  int counter = 0;
  return () =>
      '${clock().microsecondsSinceEpoch.toRadixString(36)}'
      '-${(counter++).toRadixString(36)}';
});

/// Every playlist, in saved order (oldest first); loaded once, then kept in
/// step with what the notifier saves.
final playlistsProvider =
    AsyncNotifierProvider<PlaylistsNotifier, List<Playlist>>(
      PlaylistsNotifier.new,
    );

/// The playlists, the most recently changed first, for display. Empty while
/// loading.
final playlistsByRecentProvider = Provider<List<Playlist>>((ref) {
  final List<Playlist> all =
      ref.watch(playlistsProvider).value ?? const <Playlist>[];
  final List<MapEntry<int, Playlist>> indexed = all.asMap().entries.toList();
  // Equal stamps: the later one in saved order (made later) comes first.
  indexed.sort((a, b) {
    final int byTime = b.value.updatedAt.compareTo(a.value.updatedAt);
    return byTime != 0 ? byTime : b.key.compareTo(a.key);
  });
  return List<Playlist>.unmodifiable(indexed.map((e) => e.value));
});

/// The playlist with this id, or null when there is none (yet).
final playlistProvider = Provider.family<Playlist?, String>((ref, id) {
  final List<Playlist>? all = ref.watch(playlistsProvider).value;
  if (all == null) return null;
  for (final Playlist p in all) {
    if (p.id == id) return p;
  }
  return null;
});

/// Holds the playlists and keeps them on the device. Each change is applied
/// to the state at once, after the first load, so two quick calls both keep
/// their change, and saved in the order made.
class PlaylistsNotifier extends AsyncNotifier<List<Playlist>> {
  Future<void> _saving = Future<void>.value();

  @override
  Future<List<Playlist>> build() async {
    final List<Playlist> loaded = await ref
        .read(recitationPlaylistsRepositoryProvider)
        .load();
    return List<Playlist>.unmodifiable(loaded);
  }

  /// The playlist with [id] in the current state, or null.
  Playlist? byId(String id) {
    final List<Playlist>? all = state.value;
    if (all == null) return null;
    for (final Playlist p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Makes a playlist called [name] (trimmed, and cut to
  /// [playlistNameMaxLength]). Throws [ArgumentError] when the name is empty
  /// and [PlaylistLimitException] at [playlistsMax] playlists.
  Future<Playlist> create(String name) async {
    final String clean = normalizePlaylistName(name);
    if (clean.isEmpty) throw ArgumentError.value(name, 'name', 'is empty');
    final List<Playlist> held = await _held();
    if (held.length >= playlistsMax) {
      throw const PlaylistLimitException('too many playlists');
    }
    final Playlist made = Playlist(
      id: _newId(<String>{for (final Playlist p in held) p.id}),
      name: clean,
      updatedAt: _now(),
    );
    await _commit(<Playlist>[...held, made]);
    return made;
  }

  /// Renames the playlist [id]. Throws [ArgumentError] for an empty name;
  /// does nothing for an unknown id.
  Future<void> rename(String id, String name) async {
    final String clean = normalizePlaylistName(name);
    if (clean.isEmpty) throw ArgumentError.value(name, 'name', 'is empty');
    await _change(id, (Playlist p) => p.copyWith(name: clean));
  }

  /// Deletes the playlist [id]; does nothing for an unknown id.
  Future<void> delete(String id) async {
    final List<Playlist> held = await _held();
    if (!held.any((Playlist p) => p.id == id)) return;
    await _commit(held.where((Playlist p) => p.id != id).toList());
    await ref.read(playlistMemoriesProvider.notifier).forget(id);
  }

  /// Adds the run [from]..[to] (swapped if reversed) at the end of the
  /// playlist. Throws [ArgumentError] for an unknown playlist and
  /// [PlaylistLimitException] at [playlistEntriesMax] entries.
  Future<PlaylistEntry> addEntry(
    String playlistId, {
    required AyahRef from,
    required AyahRef to,
    String? reciterId,
  }) async {
    final List<PlaylistEntry> added = await addEntries(
      playlistId,
      <({AyahRef from, AyahRef to, String? reciterId})>[
        (from: from, to: to, reciterId: reciterId),
      ],
    );
    return added.single;
  }

  /// Adds every run of [runs], in order, at the end of the playlist, or none
  /// at all when they do not all fit. Throws like [addEntry].
  Future<List<PlaylistEntry>> addEntries(
    String playlistId,
    List<({AyahRef from, AyahRef to, String? reciterId})> runs,
  ) async {
    final List<Playlist> held = await _held();
    final Playlist? target = _find(held, playlistId);
    if (target == null) {
      throw ArgumentError.value(playlistId, 'playlistId', 'unknown playlist');
    }
    if (runs.isEmpty) return <PlaylistEntry>[];
    if (target.entries.length + runs.length > playlistEntriesMax) {
      throw const PlaylistLimitException('too many entries');
    }
    final Set<String> used = <String>{
      for (final Playlist p in held)
        for (final PlaylistEntry e in p.entries) e.id,
    };
    final List<PlaylistEntry> added = <PlaylistEntry>[];
    for (final run in runs) {
      final String id = _newId(used);
      used.add(id);
      added.add(
        PlaylistEntry(
          id: id,
          from: run.from,
          to: run.to,
          reciterId: run.reciterId,
        ),
      );
    }
    await _commit(<Playlist>[
      for (final Playlist p in held)
        p.id == playlistId
            ? p.copyWith(
                entries: <PlaylistEntry>[...p.entries, ...added],
                updatedAt: _now(),
              )
            : p,
    ]);
    return added;
  }

  /// Puts [entry], keeping its id, at [index] (clamped to `0..length`) in one
  /// change, one save and one `updatedAt`: the undo of a removal. Throws
  /// [ArgumentError] for an unknown playlist or when the playlist already has
  /// an entry with that id (no duplicate is made), and
  /// [PlaylistLimitException] at [playlistEntriesMax] entries.
  Future<void> insertEntry(
    String playlistId,
    int index,
    PlaylistEntry entry,
  ) async {
    final List<Playlist> held = await _held();
    final Playlist? target = _find(held, playlistId);
    if (target == null) {
      throw ArgumentError.value(playlistId, 'playlistId', 'unknown playlist');
    }
    if (target.entries.any((PlaylistEntry e) => e.id == entry.id)) {
      throw ArgumentError.value(entry.id, 'entry', 'id already in playlist');
    }
    if (target.entries.length >= playlistEntriesMax) {
      throw const PlaylistLimitException('too many entries');
    }
    final List<PlaylistEntry> next = List<PlaylistEntry>.of(target.entries)
      ..insert(index.clamp(0, target.entries.length), entry);
    await _commit(<Playlist>[
      for (final Playlist p in held)
        p.id == playlistId ? p.copyWith(entries: next, updatedAt: _now()) : p,
    ]);
  }

  /// The first name "[prefix] N" (N from 1) that no playlist has yet.
  String nextDefaultName(String prefix) {
    final Set<String> used = <String>{
      for (final Playlist p in state.value ?? const <Playlist>[]) p.name,
    };
    int n = 1;
    while (used.contains('$prefix $n')) {
      n++;
    }
    return '$prefix $n';
  }

  /// Removes the entry [entryId]; does nothing for an unknown playlist or
  /// entry.
  Future<void> removeEntry(String playlistId, String entryId) => _change(
    playlistId,
    (Playlist p) => p.entries.any((PlaylistEntry e) => e.id == entryId)
        ? p.copyWith(
            entries: p.entries.where((PlaylistEntry e) => e.id != entryId),
          )
        : null,
  );

  /// Moves the entry at [oldIndex] to [newIndex] with the semantics of
  /// `ReorderableListView.onReorder`: [newIndex] is the slot in the list
  /// before the move, so it is lowered by one here when it is after
  /// [oldIndex]. [newIndex] is clamped to `0..length`; an [oldIndex] out of
  /// range, or a move to the same place, does nothing.
  Future<void> moveEntry(String playlistId, int oldIndex, int newIndex) =>
      _change(playlistId, (Playlist p) {
        final int length = p.entries.length;
        if (oldIndex < 0 || oldIndex >= length) return null;
        int target = newIndex.clamp(0, length);
        if (target > oldIndex) target -= 1;
        if (target == oldIndex) return null;
        final List<PlaylistEntry> next = List<PlaylistEntry>.of(p.entries);
        next.insert(target, next.removeAt(oldIndex));
        return p.copyWith(entries: next);
      });

  /// Sets the reciter of the entry [entryId]; null goes back to the reciter
  /// chosen at play time. Does nothing for an unknown playlist or entry.
  Future<void> setEntryReciter(
    String playlistId,
    String entryId,
    String? reciterId,
  ) => _change(playlistId, (Playlist p) {
    bool found = false;
    final List<PlaylistEntry> next = <PlaylistEntry>[
      for (final PlaylistEntry e in p.entries)
        if (e.id == entryId)
          () {
            found = true;
            return e.copyWith(
              reciterId: reciterId,
              clearReciter: reciterId == null,
            );
          }()
        else
          e,
    ];
    return found ? p.copyWith(entries: next) : null;
  });

  /// The current playlists once the first load is done. Read from the state
  /// after the wait, not from the awaited value, which can be older than a
  /// change another call made meanwhile.
  Future<List<Playlist>> _held() async {
    await future;
    return state.requireValue;
  }

  DateTime _now() => ref.read(playlistsClockProvider)();

  String _newId(Set<String> used) {
    final String Function() next = ref.read(playlistIdsProvider);
    String id = next();
    while (used.contains(id)) {
      id = next();
    }
    return id;
  }

  static Playlist? _find(List<Playlist> all, String id) {
    for (final Playlist p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Applies [edit] to the playlist [id]: null from [edit] means no change.
  /// A change gets a new `updatedAt`.
  Future<void> _change(String id, Playlist? Function(Playlist) edit) async {
    final List<Playlist> held = await _held();
    final Playlist? target = _find(held, id);
    if (target == null) return;
    final Playlist? changed = edit(target);
    if (changed == null) return;
    await _commit(<Playlist>[
      for (final Playlist p in held)
        p.id == id ? changed.copyWith(updatedAt: _now()) : p,
    ]);
  }

  /// Puts [next] in the state at once and queues its save behind the earlier
  /// ones, so the last change made is the last one saved.
  ///
  /// If the save fails, the state goes back to what it was and the error is
  /// rethrown, so what is shown and what is on disk never disagree.
  Future<void> _commit(List<Playlist> next) {
    final AsyncValue<List<Playlist>> before = state;
    final List<Playlist> shown = List<Playlist>.unmodifiable(next);
    state = AsyncData(shown);
    final PlaylistsRepository repository = ref.read(
      recitationPlaylistsRepositoryProvider,
    );
    final Future<void> saved = _saving
        .catchError((Object _) {})
        .then((_) => repository.save(next));
    _saving = saved.catchError((Object _) {});
    return saved.catchError((Object error, StackTrace stack) {
      // Only when nothing newer has been applied meanwhile.
      if (identical(state.value, shown)) state = before;
      Error.throwWithStackTrace(error, stack);
    });
  }
}
