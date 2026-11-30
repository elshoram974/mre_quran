import '../../../l10n/generated/app_localizations.dart';
import '../../quran_index/domain/quran_metadata.dart';

/// Names [quarter] as the Mushaf marks it in its margin: the hizb where it
/// begins, then a quarter, half and three quarters of it. The number is
/// written by [digits]. [short] writes the fraction as a figure («¾ الحزب
/// ٦٠»), for a row too short for the words.
String hizbQuarterLabel(
  AppLocalizations l10n,
  HizbQuarter quarter,
  String Function(int) digits, {
  bool short = false,
}) {
  final hizb = digits(quarter.hizb);
  return switch (quarter.quarter) {
    1 => short ? l10n.hizbQuarterShort(hizb) : l10n.hizbQuarter(hizb),
    2 => short ? l10n.hizbHalfShort(hizb) : l10n.hizbHalf(hizb),
    3 =>
      short ? l10n.hizbThreeQuartersShort(hizb) : l10n.hizbThreeQuarters(hizb),
    _ => l10n.hizbTitle(hizb),
  };
}
