import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_storage_format.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));
  String same(String v) => v;
  String arabic(String v) => formatDisplayDigits(v, arabic: true);
  const mb = 1024 * 1024;
  const gb = 1024 * mb;

  test('sizes pick the unit and round up the small ones', () {
    expect(formatStorageSize(en, 1, same), '1 KB');
    expect(formatStorageSize(en, 2048, same), '2 KB');
    expect(formatStorageSize(en, mb + mb ~/ 2, same), '1.5 MB');
    expect(formatStorageSize(en, 100 * mb, same), '100 MB');
    expect(formatStorageSize(en, gb, same), '1 GB');
    expect(formatStorageSize(en, gb + gb ~/ 2, same), '1.5 GB');
  });

  test('Arabic writes the units, the digits and the decimal mark', () {
    expect(formatStorageSize(ar, 100 * mb, arabic), '١٠٠ ميجا');
    expect(formatStorageSize(ar, mb + mb ~/ 2, arabic), '١٫٥ ميجا');
    expect(formatStorageSize(ar, 2 * gb, same), '2 جيجا');
  });

  test('relative time goes from now to months', () {
    final now = DateTime(2026, 12, 9, 12);
    String ago(Duration d) =>
        formatStorageAgo(ar, now.subtract(d), now, arabic);
    expect(ago(const Duration(seconds: 10)), 'الآن');
    expect(ago(const Duration(minutes: 5)), 'منذ ٥ دقائق');
    expect(ago(const Duration(hours: 2)), 'منذ ساعتين');
    expect(ago(const Duration(days: 3)), 'منذ ٣ أيام');
    expect(ago(const Duration(days: 65)), 'منذ شهرين');
    expect(
      formatStorageAgo(en, now.subtract(const Duration(days: 1)), now, same),
      '1 day ago',
    );
  });
}
