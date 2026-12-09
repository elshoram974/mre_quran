import '../../../l10n/generated/app_localizations.dart';

const int _kb = 1024;
const int _mb = _kb * 1024;
const int _gb = _mb * 1024;

/// [bytes] as the largest fit of KB, MB or GB, with [digits] writing the
/// digit shapes (the Arabic digits setting) and the Arabic decimal mark in
/// Arabic.
///
/// Under 1 MB it counts whole kilobytes (rounded up, so a little is never
/// zero); under 10 MB and 10 GB it keeps one decimal.
String formatStorageSize(
  AppLocalizations l10n,
  int bytes,
  String Function(String) digits,
) {
  final mark = l10n.localeName.startsWith('ar') ? '٫' : '.';
  String number(double value) {
    final text = value.toStringAsFixed(1);
    final trimmed = text.endsWith('.0')
        ? text.substring(0, text.length - 2)
        : text;
    return digits(trimmed.replaceAll('.', mark));
  }

  if (bytes < _mb) return l10n.recStorageKb(digits('${(bytes / _kb).ceil()}'));
  if (bytes < _gb) {
    final value = bytes / _mb;
    return l10n.recStorageMb(
      value < 10 ? number(value) : digits('${value.round()}'),
    );
  }
  final value = bytes / _gb;
  return l10n.recStorageGb(
    value < 10 ? number(value) : digits('${value.round()}'),
  );
}

/// How long ago [from] was, as «منذ ٣ أيام»: minutes, hours, days, then
/// months of 30 days.
String formatStorageAgo(
  AppLocalizations l10n,
  DateTime from,
  DateTime now,
  String Function(String) digits,
) {
  final age = now.difference(from);
  String count(int n) => digits('$n');
  if (age < const Duration(minutes: 1)) return l10n.recStorageAgoNow;
  if (age < const Duration(hours: 1)) {
    return l10n.recStorageAgoMinutes(age.inMinutes, count(age.inMinutes));
  }
  if (age < const Duration(days: 1)) {
    return l10n.recStorageAgoHours(age.inHours, count(age.inHours));
  }
  if (age < const Duration(days: 30)) {
    return l10n.recStorageAgoDays(age.inDays, count(age.inDays));
  }
  final months = age.inDays ~/ 30;
  return l10n.recStorageAgoMonths(months, count(months));
}
