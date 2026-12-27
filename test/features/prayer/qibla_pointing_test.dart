import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer/application/compass_provider.dart';

/// The heading the test sets, read by the pointing provider.
final _heading = NotifierProvider<_Heading, double?>(_Heading.new);

class _Heading extends Notifier<double?> {
  @override
  double? build() => null;

  void set(double? value) => state = value;
}

void main() {
  const qibla = 136.0;

  test('facing the Qibla comes in at 2 degrees and goes out past 3', () {
    final container = ProviderContainer(
      overrides: [
        compassHeadingProvider.overrideWith((ref) => ref.watch(_heading)),
      ],
    );
    addTearDown(container.dispose);
    final pointing = container.listen(qiblaPointingProvider(qibla), (_, _) {});
    void turnTo(double? heading) =>
        container.read(_heading.notifier).set(heading);

    expect(pointing.read(), isNull);
    turnTo(qibla + 2.5);
    expect(pointing.read(), isFalse, reason: 'not yet within 2°');
    turnTo(qibla + 1.9);
    expect(pointing.read(), isTrue);
    // A trembling hand at the edge keeps the claim.
    turnTo(qibla + 2.8);
    expect(pointing.read(), isTrue);
    turnTo(qibla - 2.9);
    expect(pointing.read(), isTrue);
    turnTo(qibla + 3.1);
    expect(pointing.read(), isFalse);
    // Coming back, 2.5° is not yet enough.
    turnTo(qibla + 2.5);
    expect(pointing.read(), isFalse);
    turnTo(qibla);
    expect(pointing.read(), isTrue);
    turnTo(null);
    expect(pointing.read(), isNull);
  });

  test('the bearing wraps around north', () {
    final container = ProviderContainer(
      overrides: [
        compassHeadingProvider.overrideWith((ref) => ref.watch(_heading)),
      ],
    );
    addTearDown(container.dispose);
    final pointing = container.listen(qiblaPointingProvider(358), (_, _) {});
    container.read(_heading.notifier).set(359);
    expect(pointing.read(), isTrue);
  });
}
