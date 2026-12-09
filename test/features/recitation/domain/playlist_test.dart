import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';

void main() {
  PlaylistEntry entry(AyahRef from, AyahRef to, {String? reciter}) =>
      PlaylistEntry(id: 'e', from: from, to: to, reciterId: reciter);

  group('PlaylistEntry', () {
    test('keeps an ordered range', () {
      final e = entry(const AyahRef(2, 1), const AyahRef(2, 5));
      expect(e.from, const AyahRef(2, 1));
      expect(e.to, const AyahRef(2, 5));
    });

    test('swaps a reversed range, also across surahs', () {
      final e = entry(const AyahRef(3, 2), const AyahRef(2, 255));
      expect(e.from, const AyahRef(2, 255));
      expect(e.to, const AyahRef(3, 2));
      expect(e.isSingleSurah, isFalse);
    });

    test('single ayah and single surah', () {
      final e = entry(const AyahRef(1, 3), const AyahRef(1, 3));
      expect(e.isSingleAyah, isTrue);
      expect(e.isSingleSurah, isTrue);
    });

    test('coversWholeSurah', () {
      expect(
        entry(const AyahRef(1, 1), const AyahRef(1, 7)).coversWholeSurah(7),
        isTrue,
      );
      expect(
        entry(const AyahRef(1, 1), const AyahRef(1, 6)).coversWholeSurah(7),
        isFalse,
      );
      expect(
        entry(const AyahRef(1, 2), const AyahRef(1, 7)).coversWholeSurah(7),
        isFalse,
      );
      expect(
        entry(const AyahRef(1, 1), const AyahRef(2, 7)).coversWholeSurah(7),
        isFalse,
      );
    });

    test('copyWith replaces, re-orders and clears the reciter', () {
      final e = entry(const AyahRef(2, 1), const AyahRef(2, 5), reciter: 'a');
      expect(e.copyWith(reciterId: 'b').reciterId, 'b');
      expect(e.copyWith().reciterId, 'a');
      expect(e.copyWith(clearReciter: true).reciterId, isNull);
      final moved = e.copyWith(from: const AyahRef(2, 9));
      expect(moved.from, const AyahRef(2, 5));
      expect(moved.to, const AyahRef(2, 9));
    });

    test('equality and hash', () {
      final a = entry(const AyahRef(2, 1), const AyahRef(2, 5), reciter: 'a');
      final b = entry(const AyahRef(2, 1), const AyahRef(2, 5), reciter: 'a');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(a.copyWith(reciterId: 'c')));
    });
  });

  group('Playlist', () {
    final at = DateTime.utc(2026, 1, 1);

    test('entries are unmodifiable and copied', () {
      final source = <PlaylistEntry>[
        entry(const AyahRef(1, 1), const AyahRef(1, 2)),
      ];
      final p = Playlist(id: 'p', name: 'n', entries: source, updatedAt: at);
      source.clear();
      expect(p.entries, hasLength(1));
      expect(() => p.entries.add(p.entries.first), throwsUnsupportedError);
    });

    test('copyWith and equality', () {
      final p = Playlist(id: 'p', name: 'n', updatedAt: at);
      expect(p.copyWith(name: 'm').name, 'm');
      expect(p.copyWith().id, 'p');
      expect(p, Playlist(id: 'p', name: 'n', updatedAt: at));
      expect(p.hashCode, Playlist(id: 'p', name: 'n', updatedAt: at).hashCode);
      expect(p, isNot(p.copyWith(updatedAt: DateTime.utc(2027))));
    });

    test('normalizePlaylistName trims and cuts', () {
      expect(normalizePlaylistName('  hi  '), 'hi');
      expect(normalizePlaylistName(' ' * 5), '');
      expect(normalizePlaylistName('a' * 80), hasLength(playlistNameMaxLength));
    });

    test('limits', () {
      expect(playlistNameMaxLength, 60);
      expect(playlistsMax, 100);
      expect(playlistEntriesMax, 500);
    });
  });
}
