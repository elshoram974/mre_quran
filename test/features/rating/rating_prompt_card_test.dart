import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/remote_config/rating_prompt_config.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/rating/application/rating_providers.dart';
import 'package:mre_quran/features/rating/domain/rating_state.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';

import '../../helpers/memory_rating_repository.dart';
import '../../helpers/rating_app.dart';

final _card = find.byKey(const ValueKey('ratingPromptCard'));

void main() {
  group('when the card comes', () {
    testWidgets('not before the tenth open, and then it takes no room', (
      tester,
    ) async {
      await pumpRatingCard(tester, opens: 9);
      expect(_card, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('at the tenth, and showing it counts as a showing', (
      tester,
    ) async {
      final h = await pumpRatingCard(tester);
      expect(_card, findsOneWidget);
      expect(find.text('هل أعجبك مصحفي؟'), findsOneWidget);
      for (final label in ['قيّم', 'ليس الآن', 'لا تسأل مجددًا']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(h.repository.state.opens, 10);
      expect(h.repository.state.shown, 1);
      expect(h.repository.state.lastShown, '2026-12-21');
    });

    testWidgets('the number of opens and the switch come from Remote Config', (
      tester,
    ) async {
      await pumpRatingCard(
        tester,
        opens: 5,
        config: const RatingPromptConfig(afterOpens: 5),
      );
      expect(_card, findsOneWidget);
    });

    testWidgets('switched off in Remote Config, it never comes', (
      tester,
    ) async {
      await pumpRatingCard(
        tester,
        opens: 500,
        config: const RatingPromptConfig(enabled: false),
      );
      expect(_card, findsNothing);
    });

    testWidgets(
      'not while something is being recited, and back when it stops',
      (tester) async {
        final h = await pumpRatingCard(
          tester,
          recitation: RecitationStatus.playing,
        );
        expect(_card, findsNothing);
        // The player went quiet: this one is a new run of the screen.
        await pumpRatingCard(tester, repository: h.repository, saved: null);
        expect(_card, findsOneWidget);
      },
    );

    testWidgets('not when the store this install came from has no page', (
      tester,
    ) async {
      await pumpRatingCard(
        tester,
        overrides: [
          // Remote Config sends nothing and AppConfig has no address.
          storeUrlProvider.overrideWith((ref, store) => ''),
        ],
      );
      expect(_card, findsNothing);
    });
  });

  group('what the person answers', () {
    testWidgets(
      '«not now» takes it away, and it is put off the days it waits',
      (tester) async {
        final h = await pumpRatingCard(tester);
        await tester.tap(find.text('ليس الآن'));
        await tester.pumpAndSettle();
        expect(_card, findsNothing);
        expect(h.repository.state.never, isFalse);
        expect(h.repository.state.rated, isFalse);
        // The next run of the app, a day later, is still too soon.
        await pumpRatingCard(tester, repository: h.repository);
        expect(h.repository.state.opens, 11);
        expect(_card, findsNothing);
      },
    );

    testWidgets('«never» is for good', (tester) async {
      final h = await pumpRatingCard(tester);
      await tester.tap(find.text('لا تسأل مجددًا'));
      await tester.pumpAndSettle();
      expect(_card, findsNothing);
      expect(h.repository.state.never, isTrue);
      await pumpRatingCard(
        tester,
        repository: MemoryRatingRepository(
          h.repository.state.copyWith(opens: 999, lastShown: '2000-01-01'),
        ),
      );
      expect(_card, findsNothing);
    });

    testWidgets('«rate» goes to the Play Store app, then to its page, and is '
        'asked no more', (tester) async {
      final h = await pumpRatingCard(tester);
      await tester.tap(find.text('قيّم'));
      await tester.pumpAndSettle();
      expect(h.links.opened.first.toString(), startsWith('market://details'));
      expect(h.links.opened, hasLength(1));
      expect(_card, findsNothing);
      expect(h.repository.state.rated, isTrue);
    });

    testWidgets('on an iPhone «rate» opens the App Store review sheet', (
      tester,
    ) async {
      final h = await pumpRatingCard(tester, store: AppStore.apple);
      await tester.tap(find.text('قيّم'));
      await tester.pumpAndSettle();
      expect(h.links.opened.single.queryParameters['action'], 'write-review');
      expect(h.links.opened.single.host, 'apps.apple.com');
    });

    testWidgets('where the app came from AppGallery, «rate» opens AppGallery', (
      tester,
    ) async {
      final h = await pumpRatingCard(tester, store: AppStore.huawei);
      await tester.tap(find.text('قيّم'));
      await tester.pumpAndSettle();
      expect(h.links.opened.single.host, 'appgallery.huawei.com');
    });

    testWidgets('when nothing opens, it says so and the card stays', (
      tester,
    ) async {
      final h = await pumpRatingCard(
        tester,
        links: RecordingLinks(result: false),
      );
      await tester.tap(find.text('قيّم'));
      await tester.pumpAndSettle();
      expect(h.links.opened, hasLength(2));
      expect(find.text('تعذّر فتح صفحة المتجر'), findsOneWidget);
      expect(_card, findsOneWidget);
      expect(h.repository.state.rated, isFalse);
    });
  });

  group('how it looks', () {
    testWidgets('English, left to right', (tester) async {
      await pumpRatingCard(tester, locale: 'en');
      expect(find.text('Enjoying Mushafi?'), findsOneWidget);
      expect(Directionality.of(tester.element(_card)), TextDirection.ltr);
      expect(find.text('Not now'), findsOneWidget);
    });

    testWidgets('dark, large text and every width lay out without error', (
      tester,
    ) async {
      for (final size in const [
        Size(320, 640),
        Size(700, 900),
        Size(1100, 800),
      ]) {
        for (final scale in [1.0, 2.0]) {
          await pumpRatingCard(
            tester,
            size: size,
            textScale: scale,
            theme: AppTheme.dark,
          );
          expect(tester.takeException(), isNull, reason: '$size $scale');
          expect(_card, findsOneWidget);
          final box = tester.getRect(_card);
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(size.width));
        }
      }
    });

    testWidgets('iOS glass lays out without error', (tester) async {
      await pumpRatingCard(
        tester,
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      );
      expect(tester.takeException(), isNull);
      expect(_card, findsOneWidget);
    });

    testWidgets('with animations off it is there at once', (tester) async {
      final h = await pumpRatingCard(tester, disableAnimations: true);
      expect(_card, findsOneWidget);
      await tester.tap(find.text('ليس الآن'));
      await tester.pump();
      expect(_card, findsNothing);
      expect(h.repository.state.shown, 1);
    });

    testWidgets('the buttons are at least 48 dp tall', (tester) async {
      await pumpRatingCard(tester);
      for (final key in ['ratingRate', 'ratingLater', 'ratingNever']) {
        expect(
          tester.getSize(find.byKey(ValueKey(key))).height,
          greaterThanOrEqualTo(48),
          reason: key,
        );
      }
    });
  });

  testWidgets('the session keeps the card until it is answered, even though it '
      'was counted when it first showed', (tester) async {
    final h = await pumpRatingCard(tester);
    expect(h.container.read(ratingPromptDueProvider), isTrue);
    expect(h.repository.state.shown, 1);
    expect(h.container.read(ratingProvider).value!.displayed, isTrue);
    expect(_card, findsOneWidget);
    expect(const RatingState().shown, 0);
  });
}
