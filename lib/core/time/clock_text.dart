/// [value] as a running time that grows with it: `2:05`, `1:02:05` from an
/// hour, `1:00:02:05` from a day. Never below zero.
///
/// [widest] makes it as long as another time shown beside it, so an elapsed
/// time reads `0:02:05` next to a total of hours and does not change shape on
/// the way.
String clockText(Duration value, {Duration? widest}) {
  final total = value.isNegative ? 0 : value.inSeconds;
  final longest = widest != null && widest.inSeconds > total
      ? widest.inSeconds
      : total;
  String two(int n) => n.toString().padLeft(2, '0');
  const hour = Duration.secondsPerHour;
  const day = Duration.secondsPerDay;
  final seconds = two(total % 60);
  if (longest < hour) return '${total ~/ 60}:$seconds';
  final minutes = two(total % hour ~/ 60);
  if (longest < day) return '${total ~/ hour}:$minutes:$seconds';
  return '${total ~/ day}:${two(total % day ~/ hour)}:$minutes:$seconds';
}
