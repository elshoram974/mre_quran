import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/map_services.dart';

void main() {
  test('a map tile that cannot be had is no error', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final tiles = container.read(mapTileProviderProvider);
    expect((tiles as NetworkTileProvider).silenceExceptions, isTrue);
  });
}
