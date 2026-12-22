import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/osm_http.dart';
import 'package:mre_quran/core/maps/place_search.dart';
import 'package:mre_quran/core/maps/place_suggestions_provider.dart';
import 'package:mre_quran/core/widgets/app_pin_map.dart';

class _Http extends OsmHttp {
  _Http(this.answer, [this.status = HttpStatus.ok]);

  final String answer;
  final int status;
  final List<Uri> asked = [];

  @override
  Future<(int, String)> send(
    String method,
    Uri uri, {
    String? body,
    ContentType? type,
    Future<void>? abort,
  }) async {
    asked.add(uri);
    return (status, answer);
  }
}

/// A source whose answers the test releases when it likes.
class _Slow implements PlaceSuggestionSource {
  final Map<String, Completer<List<PlaceSuggestion>>> answers = {};
  final Map<String, Completer<void>?> cancels = {};

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) {
    cancels[query] = cancel;
    return (answers[query] = Completer()).future;
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion;
}

class _Fixed implements PlaceSuggestionSource {
  _Fixed(this.places, {this.fails = false});

  final List<PlaceSuggestion> places;
  final bool fails;
  int asked = 0;

  @override
  Future<List<PlaceSuggestion>> suggest(
    String query, {
    required Locale locale,
    MapPoint? near,
    Completer<void>? cancel,
  }) async {
    asked++;
    if (fails) throw const SocketException('offline');
    return places;
  }

  @override
  Future<PlaceSuggestion> pick(
    PlaceSuggestion suggestion, {
    required Locale locale,
    MapPoint? near,
  }) async => suggestion;
}

PlaceSuggestion _place(String name) =>
    PlaceSuggestion((latitude: 30, longitude: 31), name: name);

const _answer =
    '{"features":['
    '{"properties":{"name":"القاهرة","country":"مصر"},'
    '"geometry":{"coordinates":[31.23,30.04]}},'
    '{"properties":{"name":"القاهرة","country":"مصر"},'
    '"geometry":{"coordinates":[31.5,30.0]}},'
    '{"properties":{"name":"جامعة القاهرة","city":"الجيزة","country":"مصر"},'
    '"geometry":{"coordinates":[31.2,30.02]}}]}';

void main() {
  const arabic = Locale('ar');

  test('Photon is asked for local names, near the map, once', () async {
    final http = _Http(_answer);
    final source = PhotonPlaceSource(http: http);
    const MapPoint near = (latitude: 30.12345, longitude: 31.98765);
    final places = await source.suggest(' قاه ', locale: arabic, near: near);
    await source.suggest('قاه', locale: arabic, near: near);
    expect(http.asked, hasLength(1));
    expect(http.asked.single.host, 'photon.komoot.io');
    expect(http.asked.single.queryParameters, {
      'q': 'قاه',
      'limit': '8',
      'lat': '30.12',
      'lon': '31.99',
    });
    // The same name in the same country is listed once.
    expect(places.map((p) => p.label), [
      'القاهرة، مصر',
      'جامعة القاهرة، الجيزة، مصر',
    ]);
    expect(places.last.detail, 'الجيزة، مصر');
    expect(places.first.point, (latitude: 30.04, longitude: 31.23));
  });

  test('a refusal is a failure, not an empty answer', () {
    final source = PhotonPlaceSource(http: _Http('', 429));
    expect(
      source.suggest('cairo', locale: arabic),
      throwsA(isA<HttpException>()),
    );
  });

  test('the phone is asked only when the first source fails', () async {
    final second = _Fixed([_place('b')]);
    final empty = FallbackPlaceSource(_Fixed(const []), second);
    expect(await empty.suggest('abc', locale: arabic), isEmpty);
    expect(second.asked, 0);

    final failing = FallbackPlaceSource(_Fixed(const [], fails: true), second);
    expect((await failing.suggest('abc', locale: arabic)).single.name, 'b');

    final alone = FallbackPlaceSource(_Fixed(const [], fails: true));
    expect(alone.suggest('abc', locale: arabic), throwsA(isA<Exception>()));

    // A question no longer wanted is not passed on.
    final cancelled = Completer<void>()..complete();
    await expectLater(
      failing.suggest('abc', locale: arabic, cancel: cancelled),
      throwsA(isA<Exception>()),
    );
    expect(second.asked, 1);
  });

  group('suggestions', () {
    late _Slow source;
    late ProviderContainer container;

    setUp(() {
      source = _Slow();
      container = ProviderContainer(
        overrides: [placeSuggestionSourceProvider.overrideWithValue(source)],
      );
      container.listen(placeSuggestionsProvider, (_, _) {});
      addTearDown(container.dispose);
    });

    PlaceSuggestionsNotifier notifier() =>
        container.read(placeSuggestionsProvider.notifier);
    PlaceSuggestions state() => container.read(placeSuggestionsProvider);

    test('fewer than three letters ask nothing', () async {
      await notifier().search('ca', locale: arabic);
      expect(source.answers, isEmpty);
      expect(state().query, isEmpty);
    });

    test('a late answer never replaces a newer one', () async {
      final first = notifier().search('cai', locale: arabic);
      final second = notifier().search('cairo', locale: arabic);
      expect(source.cancels['cai']!.isCompleted, isTrue);
      expect(source.cancels['cairo']!.isCompleted, isFalse);
      source.answers['cairo']!.complete([_place('new')]);
      await second;
      source.answers['cai']!.complete([_place('old')]);
      await first;
      expect(state().places!.single.name, 'new');
      expect(state().loading, isFalse);
    });

    test('clearing drops the question in flight', () async {
      final asked = notifier().search('cairo', locale: arabic);
      notifier().clear();
      source.answers['cairo']!.completeError(const SocketException('x'));
      await asked;
      expect(state().failed, isFalse);
      expect(state().query, isEmpty);
    });

    test('places without a name are named', () async {
      final asked = notifier().search(
        'cairo',
        locale: arabic,
        nameOf: (_) async => 'Cairo, Egypt',
      );
      source.answers['cairo']!.complete([
        const PlaceSuggestion((latitude: 30, longitude: 31)),
      ]);
      await asked;
      expect(state().places!.single.name, 'Cairo, Egypt');
    });
  });
}
