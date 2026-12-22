import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/links/link_opener.dart';
import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/core/maps/place_search.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';
import 'package:mre_quran/core/widgets/app_place_search.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

class _Source implements PlaceSuggestionSource {
  final List<String> asked = [];
  final List<String> picks = [];
  bool fails = false;
  int found = 8;

  /// Whether the places are Google's: with no point until picked.
  bool google = false;

  /// While set, a pick waits for it; and whether a pick fails.
  Completer<void>? holdPick;
  bool pickFails = false;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    asked.add(query);
    if (fails) throw const SocketException('offline');
    return [
      for (var i = 0; i < found; i++)
        PlaceSuggestion(
          google ? null : (latitude: 30, longitude: 31),
          name: 'Place $i',
          detail: 'Egypt',
          source: google ? PlaceSource.google : PlaceSource.openStreetMap,
          placeId: google ? 'id$i' : null,
        ),
    ];
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async {
    picks.add(suggestion.name ?? '');
    await holdPick?.future;
    if (pickFails) throw const SocketException('offline');
    return suggestion.point == null
        ? suggestion.at((latitude: 30, longitude: 31))
        : suggestion;
  }
}

class _Links implements LinkOpener {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

const _panel = ValueKey('place-suggestions');
const _map = ValueKey('map');

void main() {
  late _Source source;
  late _Links links;
  late List<PlaceSuggestion> picked;

  setUp(() {
    source = _Source();
    links = _Links();
    picked = [];
  });

  Future<void> open(
    WidgetTester tester, {
    String locale = 'en',
    Size size = const Size(390, 844),
    double textScale = 1,
    double keyboard = 0,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          placeSuggestionSourceProvider.overrideWithValue(source),
          linkOpenerProvider.overrideWithValue(links),
        ],
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme ?? AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: AppPlaceSearch(
                        hintText: 'search',
                        searchTooltip: 'go',
                        coordinatesLabel: (point) => '$point',
                        onPicked: picked.add,
                        child: const SizedBox.expand(key: _map),
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(EditableText), text);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  testWidgets('asks once, after a pause, from three letters', (tester) async {
    await open(tester);
    await type(tester, 'ca');
    expect(source.asked, isEmpty);
    expect(find.byKey(_panel), findsNothing);
    await tester.enterText(find.byType(EditableText), 'cai');
    await tester.pump(const Duration(milliseconds: 100));
    await type(tester, 'cair');
    expect(source.asked, ['cair']);
    expect(find.text('Place 0'), findsOneWidget);
  });

  testWidgets('the list floats over the map and scrolls under the field', (
    tester,
  ) async {
    await open(tester);
    final map = tester.getRect(find.byKey(_map));
    await type(tester, 'cairo');
    expect(tester.getRect(find.byKey(_map)), map);
    expect(tester.getRect(find.byKey(_panel)).height, lessThanOrEqualTo(360));
    final field = tester.getRect(find.byType(EditableText));
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(EditableText)), field);
    expect(find.text('Place 7'), findsOneWidget);
  });

  testWidgets('a pick closes it', (tester) async {
    await open(tester);
    await type(tester, 'cairo');
    await tester.tap(find.text('Place 1'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(picked.single.name, 'Place 1');
    expect(find.byKey(_panel), findsNothing);
  });

  testWidgets('a tap outside closes it', (tester) async {
    await open(tester);
    await type(tester, 'cairo');
    await tester.tapAt(const Offset(200, 800));
    await tester.pump();
    expect(find.byKey(_panel), findsNothing);
    expect(picked, isEmpty);
  });

  testWidgets('back closes the list first, then the page', (tester) async {
    await open(tester);
    await type(tester, 'cairo');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_panel), findsNothing);
    expect(find.byKey(_map), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_map), findsNothing);
  });

  testWidgets('says when nothing matches, and when it cannot search', (
    tester,
  ) async {
    source.found = 0;
    await open(tester);
    await type(tester, 'zzz');
    expect(find.text('No place matched that name.'), findsOneWidget);
    source.fails = true;
    await type(tester, 'zzzz');
    expect(
      find.text("Couldn't search. Check your internet connection."),
      findsOneWidget,
    );
    source.fails = false;
    source.found = 1;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Place 0'), findsOneWidget);
  });

  testWidgets('names no provider until the ⓘ is tapped', (tester) async {
    source.found = 1;
    await open(tester);
    await type(tester, 'cairo');
    expect(find.textContaining('OpenStreetMap'), findsNothing);
    await tester.tap(find.byTooltip('About the map data'));
    await tester.pump();
    await tester.tap(find.textContaining('OpenStreetMap'));
    expect(links.opened, [AppConfig.osmCopyright]);
  });

  for (final (name, locale, size, scale, keyboard, theme) in [
    ('Arabic', 'ar', const Size(390, 844), 1.0, 300.0, AppTheme.light),
    ('dark', 'en', const Size(390, 844), 1.0, 300.0, AppTheme.dark),
    ('large text', 'ar', const Size(320, 640), 2.0, 260.0, AppTheme.light),
    ('on its side', 'ar', const Size(844, 390), 1.0, 200.0, AppTheme.light),
    ('expanded', 'en', const Size(1100, 800), 1.0, 0.0, AppTheme.light),
  ]) {
    testWidgets('fits above the keyboard: $name', (tester) async {
      await open(
        tester,
        locale: locale,
        size: size,
        textScale: scale,
        keyboard: keyboard,
        theme: theme,
      );
      await type(tester, 'cairo');
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byKey(_panel)).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
    });
  }

  group('Google\'s suggestions', () {
    Future<void> search(WidgetTester tester) async {
      await open(tester);
      await type(tester, 'cairo');
    }

    testWidgets('are credited «Google Maps», not OpenStreetMap', (
      tester,
    ) async {
      source
        ..google = true
        ..found = 2;
      await search(tester);
      expect(find.text('Place 0'), findsOneWidget);
      expect(find.text(AppConfig.googleMapsName), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsNothing);
    });

    testWidgets('OpenStreetMap\'s keep their own credit', (tester) async {
      source.found = 2;
      await search(tester);
      expect(find.text(AppConfig.googleMapsName), findsNothing);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });

    testWidgets('get their point when one is tapped, and the list waits for '
        'it', (tester) async {
      source
        ..google = true
        ..holdPick = Completer<void>();
      await search(tester);
      await tester.tap(find.text('Place 2'));
      await tester.pump();
      expect(picked, isEmpty);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byKey(_panel), findsOneWidget);
      source.holdPick!.complete();
      await tester.pumpAndSettle();
      expect(source.picks, ['Place 2']);
      expect(picked.single.point, (latitude: 30.0, longitude: 31.0));
      expect(picked.single.name, 'Place 2');
      expect(find.byKey(_panel), findsNothing);
    });

    testWidgets('a pick that cannot get the point says so and keeps '
        'the search', (tester) async {
      source
        ..google = true
        ..pickFails = true;
      await search(tester);
      await tester.tap(find.text('Place 0'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      expect(
        find.text("Couldn't search. Check your internet connection."),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  });

  for (final (name, locale, size, scale, theme) in [
    ('Arabic', 'ar', const Size(390, 844), 1.0, AppTheme.light),
    ('dark', 'en', const Size(390, 844), 1.0, AppTheme.dark),
    ('large text', 'ar', const Size(320, 640), 2.0, AppTheme.light),
  ]) {
    testWidgets('Google\'s suggestions and their credit fit: $name', (
      tester,
    ) async {
      source
        ..google = true
        ..found = 2;
      await open(
        tester,
        locale: locale,
        size: size,
        textScale: scale,
        theme: theme,
      );
      await type(tester, 'cairo');
      expect(tester.takeException(), isNull);
      expect(find.text(AppConfig.googleMapsName), findsOneWidget);
    });
  }
}
