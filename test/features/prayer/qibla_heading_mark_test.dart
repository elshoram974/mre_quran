import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/prayer/application/compass_provider.dart';
import 'package:mre_quran/features/prayer/domain/magnetic_field.dart';
import 'package:mre_quran/features/prayer/presentation/qibla_heading_mark.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required double? heading,
    MagneticField? field,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        compassHeadingProvider.overrideWithValue(heading),
        magneticFieldProvider.overrideWithValue(field),
      ],
      child: const MaterialApp(home: Center(child: QiblaHeadingMark())),
    ),
  );

  final beam = find.descendant(
    of: find.byType(QiblaHeadingMark),
    matching: find.byType(Transform),
  );

  testWidgets('the beam turns with the phone, up the map for north', (
    tester,
  ) async {
    await pump(tester, heading: 90);
    final turn = tester.widget<Transform>(beam).transform;
    // A quarter turn clockwise: what pointed up points right.
    expect(turn.entry(1, 0), closeTo(math.sin(math.pi / 2), 1e-9));
    expect(turn.entry(0, 0), closeTo(0, 1e-9));
  });

  testWidgets('nothing is drawn without a compass', (tester) async {
    await pump(tester, heading: null);
    expect(beam, findsNothing);
  });

  testWidgets('nothing is drawn where a compass cannot be trusted', (
    tester,
  ) async {
    // Beside the north magnetic pole.
    final field = magneticField(latitude: 86, longitude: 150, year: 2026.9);
    expect(field.zone, CompassZone.blackout);
    await pump(tester, heading: 90, field: field);
    expect(beam, findsNothing);
  });
}
