import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_palette.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_tile_card.dart';
import 'package:mre_quran/features/mushaf/application/recitation_follow.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/teaching/application/teaching_providers.dart';
import 'package:mre_quran/features/teaching/data/teaching_repository.dart';
import 'package:mre_quran/features/teaching/domain/teaching.dart';
import 'package:mre_quran/features/teaching/presentation/teaching_page.dart';
import 'package:mre_quran/features/teaching/presentation/teaching_surah_page.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../helpers/fake_ayah_audio_store.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/listen_page_app.dart';

class _MemoryTeaching implements TeachingRepository {
  _MemoryTeaching([this.progress = const TeachingProgress()]);

  TeachingProgress progress;

  @override
  Future<TeachingProgress> load() async => progress;

  @override
  Future<void> save(TeachingProgress progress) async =>
      this.progress = progress;
}

class _FakeWakelock extends WakelockPlusPlatformInterface {
  bool on = false;

  @override
  Future<void> toggle({required bool enable}) async => on = enable;

  @override
  Future<bool> get enabled async => on;
}

Future<ListenPageHarness> _pump(
  WidgetTester tester,
  Widget page, {
  _MemoryTeaching? repository,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  FakeAyahAudioStore? store,
}) => pumpListenPage(
  tester,
  store: store,
  home: page,
  locale: locale,
  theme: theme,
  size: size,
  textScale: textScale,
  overrides: [
    quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
    teachingRepositoryProvider.overrideWithValue(
      repository ?? _MemoryTeaching(),
    ),
  ],
);

void main() {
  late _FakeWakelock wakelock;
  late WakelockPlusPlatformInterface original;

  setUp(() {
    original = wakelockPlusPlatformInstance;
    wakelock = _FakeWakelock();
    wakelockPlusPlatformInstance = wakelock;
  });
  tearDown(() => wakelockPlusPlatformInstance = original);

  testWidgets('the list counts what is memorised', (tester) async {
    await _pump(
      tester,
      const TeachingPage(),
      repository: _MemoryTeaching(const TeachingProgress(memorised: {1})),
      locale: const Locale('en'),
    );
    expect(find.text('Memorised 1 of 114 surahs'), findsOneWidget);
    expect(find.text('Al-Faatiha'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
  });

  testWidgets('a lesson plays the teacher with children, each ayah three '
      'times, and leaves the saved repeat alone', (tester) async {
    final lesson = await _pump(tester, const TeachingSurahPage(surah: 112));
    expect(find.text('اسمع وردّد'), findsOneWidget);

    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    expect(lesson.state.item?.reciter.id, 'minshawi-teacher');
    expect(lesson.state.item?.surah, 112);
    expect(lesson.state.item?.ayah, 1);
    expect(lesson.state.queue.length, 4);
    expect(lesson.state.repeatEach, 3);
    expect(wakelock.on, isTrue);
    expect(find.text('البسملة'), findsOneWidget);

    // The basmala is a step of its own before the first ayah.
    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    expect(lesson.state.item?.ayah, 1);
    expect(find.text('الآية ١ من ٤'), findsOneWidget);

    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    expect(lesson.state.item?.ayah, 2);
    expect(lesson.state.queue.length, 3);

    await tester.tap(find.text('إيقاف مؤقت'));
    await settle(tester);
    expect(lesson.state.status, RecitationStatus.paused);
    expect(wakelock.on, isFalse);

    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    expect(lesson.state.status, RecitationStatus.playing);
  });

  testWidgets('a new teacher and repeat are heard from the same ayah and '
      'kept', (tester) async {
    final repository = _MemoryTeaching();
    final lesson = await _pump(
      tester,
      const TeachingSurahPage(surah: 112),
      repository: repository,
    );
    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);

    await tester.ensureVisible(find.text('مع وقفة للترديد'));
    await settle(tester);
    await tester.tap(find.text('مع وقفة للترديد'));
    await settle(tester);
    expect(lesson.state.item?.reciter.id, 'husary-muallim');
    expect(lesson.state.item?.ayah, 2);
    expect(repository.progress.teacher, Teacher.withPause);

    await tester.tap(find.text('١٠'));
    await settle(tester);
    expect(lesson.state.repeatEach, 10);
    expect(repository.progress.repeat, 10);

    await tester.ensureVisible(find.byType(Switch));
    await settle(tester);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(repository.progress.memorised, {112});
  });

  testWidgets('a lesson opens where it was left', (tester) async {
    final repository = _MemoryTeaching(
      const TeachingProgress(place: (surah: 112, ayah: 3)),
    );
    final lesson = await _pump(
      tester,
      const TeachingSurahPage(surah: 112),
      repository: repository,
    );
    expect(find.text('الآية ٣ من ٤'), findsOneWidget);
    // How far in the surah, as a bar too.
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('lesson-progress')),
          )
          .value,
      0.75,
    );

    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    expect(lesson.state.item?.ayah, 3);

    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    expect(repository.progress.place, (surah: 112, ayah: 4));
  });

  testWidgets('the first surahs come first, then the rest, each counted', (
    tester,
  ) async {
    await _pump(
      tester,
      const TeachingPage(),
      repository: _MemoryTeaching(
        const TeachingProgress(memorised: {1, 112, 67}),
      ),
    );
    expect(find.text('ابدأ من هنا'), findsOneWidget);
    expect(
      find.text('الفاتحة وجزء عمّ، من الناس إلى النبأ · محفوظ ٢ من ٣٨'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey(114)), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('بقية السور'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('من المرسلات رجوعًا إلى البقرة · محفوظ ١ من ٧٦'),
      findsOneWidget,
    );
    // Al-Baqara is there, at the very end.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey(2)),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey(2)), findsOneWidget);
  });

  testWidgets('the order of the surahs is the person\'s to choose', (
    tester,
  ) async {
    final repository = _MemoryTeaching();
    await _pump(tester, const TeachingPage(), repository: repository);
    expect(find.text('ترتيب السور'), findsOneWidget);
    expect(find.text('من الناس رجوعًا'), findsOneWidget);
    expect(find.text('من آخر صفحة'), findsOneWidget);
    double top(int surah) => tester.getTopLeft(find.byKey(ValueKey(surah))).dy;
    // Back from An-Nas: An-Nas comes before Al-Ikhlas.
    expect(top(114), lessThan(top(112)));

    await tester.tap(find.text('من آخر صفحة'));
    await settle(tester);
    expect(repository.progress.order, TeachingOrder.byPage);
    expect(
      find.text('الفاتحة وجزء عمّ، صفحة صفحة من آخر المصحف · محفوظ ٠ من ٣٨'),
      findsOneWidget,
    );
    // By page: Al-Ikhlas first, then Al-Falaq and An-Nas, then Al-Kafirun.
    expect(top(112), lessThan(top(113)));
    expect(top(113), lessThan(top(114)));
    expect(top(114), lessThan(top(109)));
  });

  testWidgets('before the first lesson one button starts with Al-Fatiha', (
    tester,
  ) async {
    await _pump(tester, const TeachingPage());
    expect(find.text('ابدأ بسورة الفاتحة'), findsOneWidget);
    expect(find.textContaining('تابع:'), findsNothing);
  });

  testWidgets('a search finds any surah of the Quran, or says there is '
      'none', (tester) async {
    await _pump(tester, const TeachingPage());
    await tester.enterText(find.byType(TextField), 'الفلق');
    await settle(tester);
    expect(find.byKey(const ValueKey(113)), findsOneWidget);
    expect(find.byKey(const ValueKey(112)), findsNothing);
    expect(find.text('ابدأ من هنا'), findsNothing);

    await tester.enterText(find.byType(TextField), 'ؤؤؤؤؤ');
    await settle(tester);
    expect(find.text('لا توجد سورة بهذا الاسم.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    expect(find.text('ابدأ من هنا'), findsOneWidget);
  });

  testWidgets('the list offers to go on from there', (tester) async {
    await _pump(
      tester,
      const TeachingPage(),
      repository: _MemoryTeaching(
        const TeachingProgress(place: (surah: 112, ayah: 3)),
      ),
    );
    expect(find.textContaining('تابع:'), findsOneWidget);
  });

  testWidgets('a paused lesson stays silent when something is changed', (
    tester,
  ) async {
    final lesson = await _pump(tester, const TeachingSurahPage(surah: 112));
    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    await tester.tap(find.text('إيقاف مؤقت'));
    await settle(tester);

    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    expect(lesson.engine.isPlaying, isFalse);
    expect(find.text('الآية ١ من ٤'), findsOneWidget);
    await tester.tap(find.byTooltip('الآية التالية'));
    await settle(tester);
    expect(lesson.engine.isPlaying, isFalse);
    expect(find.text('الآية ٢ من ٤'), findsOneWidget);

    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    expect(lesson.state.item?.ayah, 2);
    expect(lesson.engine.isPlaying, isTrue);
  });

  testWidgets('a lesson plays at the normal speed and leaves the listening '
      'place and the Mushaf alone', (tester) async {
    final lesson = await _pump(tester, const TeachingSurahPage(surah: 112));
    await lesson.controller.setSpeed(1.5);

    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);
    expect(lesson.engine.speed, 1);
    expect(lesson.container.read(recitedPageProvider), isNull);

    await tester.tap(find.text('إيقاف مؤقت'));
    await settle(tester);
    expect(lesson.last.saves, isEmpty);
  });

  testWidgets('the end of a surah says well done and offers to go again', (
    tester,
  ) async {
    final repository = _MemoryTeaching(
      const TeachingProgress(repeat: 1, place: (surah: 112, ayah: 4)),
    );
    final lesson = await _pump(
      tester,
      const TeachingSurahPage(surah: 112),
      repository: repository,
    );
    await tester.tap(find.text('اسمع وردّد'));
    await settle(tester);

    lesson.engine.finish();
    await tester.pumpAndSettle();
    expect(find.text('أحسنت!'), findsOneWidget);
    expect(repository.progress.place, (surah: 112, ayah: 1));

    await tester.tap(find.text('علّمها محفوظة'));
    await tester.pumpAndSettle();
    expect(repository.progress.memorised, {112});

    await tester.tap(find.text('اسمعها مرة أخرى'));
    await tester.pumpAndSettle();
    expect(lesson.state.item?.ayah, 1);
    expect(lesson.engine.isPlaying, isTrue);
  });

  testWidgets('the whole download row is one button, and says when the surah '
      'is on the phone', (tester) async {
    const title = 'نزّل السورة لتسمعها بدون إنترنت';
    await _pump(tester, const TeachingSurahPage(surah: 112));
    await tester.scrollUntilVisible(
      find.text(title),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final row = tester.widget<AppTileCard>(
      find.widgetWithText(AppTileCard, title),
    );
    expect(row.onTap, isNotNull);

    // The surah's four ayahs, and the basmala said before them.
    final saved = FakeAyahAudioStore()
      ..saved.addAll([
        'minshawi-teacher/1/1',
        for (var ayah = 1; ayah <= 4; ayah++) 'minshawi-teacher/112/$ayah',
      ]);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const TeachingSurahPage(surah: 112), store: saved);
    await tester.scrollUntilVisible(
      find.text('محمّل'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byIcon(Icons.offline_pin_rounded), findsOneWidget);
  });

  testWidgets('both pages fit every width, language, theme and text size', (
    tester,
  ) async {
    for (final size in const [
      Size(360, 640),
      Size(700, 900),
      Size(1280, 800),
    ]) {
      for (final (locale, theme, scale) in [
        (const Locale('ar'), AppTheme.dark, 2.0),
        (const Locale('en'), AppTheme.light, 2.0),
        (const Locale('ar'), AppTheme.of(AppPaper.sepia, AppAccent.gold), 1.0),
      ]) {
        for (final page in const <Widget>[
          TeachingPage(),
          TeachingSurahPage(surah: 1),
          TeachingSurahPage(surah: 80),
          TeachingSurahPage(surah: 9),
        ]) {
          await _pump(
            tester,
            page,
            size: size,
            locale: locale,
            theme: theme,
            textScale: scale,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '$page $size $locale $scale',
          );
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  });
}
