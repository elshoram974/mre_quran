import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/qiraa.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

void main() {
  test('ids and folders are unique', () {
    final List<Reciter> all = RecitersCatalogue.all;
    expect(all.map((Reciter r) => r.id).toSet().length, all.length);
    expect(all.map((Reciter r) => r.folder).toSet().length, all.length);
  });

  test('every reciter has a known qiraa and every qiraa has reciters', () {
    for (final Reciter r in RecitersCatalogue.all) {
      expect(Qiraa.byId(r.qiraaId), isNotNull);
    }
    for (final Qiraa q in Qiraa.all) {
      expect(RecitersCatalogue.of(q.id), isNotEmpty);
    }
  });

  test('which Warsh reciters open a surah with a basmala of its own', () {
    // Al-Dosary's files say none, so it is his Al-Fatiha 1 (D-251).
    expect(RecitersCatalogue.byId('warsh-dosary')!.basmalaFile, '001001.mp3');
    final jazaery = RecitersCatalogue.byId('warsh-jazaery')!;
    expect(jazaery.basmalaFile, isNull);
    expect(jazaery.basmalaInFirstAyah, isTrue);
    expect(
      RecitersCatalogue.byId('warsh-husary')!.hasBasmalaRecording,
      isFalse,
    );
  });

  test('lookup and defaults', () {
    expect(RecitersCatalogue.byId('alafasy')!.folder, 'Alafasy_128kbps');
    expect(RecitersCatalogue.byId('nope'), isNull);
    expect(RecitersCatalogue.defaultOf('hafs').id, 'alafasy');
    expect(RecitersCatalogue.defaultOf('warsh').id, 'warsh-dosary');
  });

  test('every reciter belongs to a sheikh of its own reading', () {
    final ids = RecitersCatalogue.sheikhs.map((Sheikh s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final Reciter r in RecitersCatalogue.all) {
      final Sheikh? sheikh = RecitersCatalogue.sheikhs
          .where((Sheikh s) => s.id == r.sheikhId)
          .firstOrNull;
      expect(sheikh, isNotNull, reason: r.id);
      expect(sheikh!.qiraaId, r.qiraaId, reason: r.id);
    }
  });

  test('every sheikh has recordings, one of each style at most', () {
    for (final Sheikh s in RecitersCatalogue.sheikhs) {
      final List<Reciter> recitations = RecitersCatalogue.recitationsOf(s.id);
      expect(recitations, isNotEmpty, reason: s.id);
      final styles = recitations.map((Reciter r) => r.style).toList();
      expect(styles.toSet().length, styles.length, reason: s.id);
      expect(s.names['ar'], isNotEmpty);
      expect(s.names['en'], isNotEmpty);
    }
  });

  test('a sheikh lists his plain recitation first, then the rest', () {
    expect(RecitersCatalogue.recitationsOf('husary').map((Reciter r) => r.id), [
      'husary',
      'husary-mujawwad',
      'husary-muallim',
    ]);
    expect(
      RecitersCatalogue.recitationsOf('minshawi').map((Reciter r) => r.style),
      [
        ReciterStyle.murattal,
        ReciterStyle.mujawwad,
        ReciterStyle.muallimChildren,
      ],
    );
    expect(
      RecitersCatalogue.recitationsOf('muaiqly').map((Reciter r) => r.id),
      ['muaiqly'],
    );
  });

  test('the sheikhs of a reading keep the order of the list', () {
    final List<String> hafs = RecitersCatalogue.sheikhsOf('hafs')
        .map((Sheikh s) => s.id)
        .toList();
    expect(hafs.take(3), ['muaiqly', 'alafasy', 'ghamdi']);
    expect(hafs, isNot(contains('warsh-dosary')));
    expect(RecitersCatalogue.sheikhsOf('warsh').map((Sheikh s) => s.id), [
      'warsh-dosary',
      'warsh-jazaery',
      'warsh-husary',
      'warsh-abdulbasit-surah',
      'warsh-dosary-surah',
    ]);
  });

  test('the recordings that were incomplete are gone', () {
    for (final id in ['mustafa-ismail', 'warsh-abdulbasit']) {
      expect(RecitersCatalogue.byId(id), isNull, reason: id);
      expect(RecitersCatalogue.recitationsOf(id), isEmpty, reason: id);
      expect(
        RecitersCatalogue.sheikhs.where((Sheikh s) => s.id == id),
        isEmpty,
        reason: id,
      );
    }
  });

  test('a sheikh answers to his name in either language', () {
    final Sheikh s = RecitersCatalogue.sheikhs.first;
    expect(s.name('ar'), 'ماهر المعيقلي');
    expect(s.name('en'), 'Maher Al-Muaiqly');
    expect(s.name('fr'), s.name('ar'));
  });

  group('the readings with a recording of each surah', () {
    final recordings = RecitersCatalogue.all
        .where(
          (Reciter r) =>
              r.isSurahRecording && !r.hasAyahClips && r.qiraaId != 'hafs',
        )
        .toList();

    test(
      'Qalun, Ad-Douri, Shu\'ba and Warsh each have a voice of their own',
      () {
        expect(
          {for (final Reciter r in recordings) r.qiraaId},
          {'qalon', 'douri', 'shubah', 'warsh'},
        );
        expect(RecitersCatalogue.defaultOf('qalon').id, 'qalon-hudhaify');
        expect(RecitersCatalogue.defaultOf('douri').id, 'douri-saltani');
        expect(RecitersCatalogue.defaultOf('shubah').id, 'shubah-hudhaify');
        expect(RecitersCatalogue.sheikhsOf('qalon').map((Sheikh s) => s.id), [
          'qalon-hudhaify',
          'qalon-husary',
        ]);
        expect(RecitersCatalogue.sheikhsOf('douri').map((Sheikh s) => s.id), [
          'douri-saltani',
          'douri-husary',
        ]);
      },
    );

    test('none opens with a basmala recording or has a mirror', () {
      for (final Reciter r in recordings) {
        expect(r.basmalaFile, isNull, reason: r.id);
        expect(r.mirrors, isEmpty, reason: r.id);
        expect(r.recording!.timingsSha256, hasLength(64), reason: r.id);
      }
    });

    test('their folders hold the reader and the read, as the host does', () {
      expect(
        recordings.map((Reciter r) => r.folder),
        containsAll(<String>[
          'ali-hudhaifi/r2',
          'ali-hudhaifi/r3',
          'mahmoud-husary/r4',
          'mahmoud-husary/r5',
          'muftah-saltani/r1',
        ]),
      );
    });

    test('the two voices of one sheikh are of different readings', () {
      expect(RecitersCatalogue.byId('qalon-husary')!.sheikhId, 'qalon-husary');
      expect(RecitersCatalogue.byId('douri-husary')!.sheikhId, 'douri-husary');
      expect(RecitersCatalogue.byId('husary')!.hasAyahClips, isTrue);
    });
  });
}
