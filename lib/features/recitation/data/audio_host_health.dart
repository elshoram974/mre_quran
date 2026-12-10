/// Remembers which mirrors failed lately, so the others are asked first.
/// The first host is always asked, whatever happened before.
class AudioHostHealth {
  /// Creates the memory. Tests pass a [clock].
  AudioHostHealth({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// How long a failing host is asked last.
  static const Duration restFor = Duration(minutes: 5);

  final DateTime Function() _clock;
  final Map<String, DateTime> _until = {};

  /// Notes that the host of [url] could not be reached or would not serve.
  void failed(Uri url) => _until[url.host] = _clock().add(restFor);

  /// Notes that the host of [url] served a recording.
  void worked(Uri url) => _until.remove(url.host);

  /// Whether the host of [url] failed within [restFor].
  bool isDown(Uri url) => _until[url.host]?.isAfter(_clock()) ?? false;

  /// [urls] with the hosts that are down moved to the end, each group keeping
  /// its order. None is dropped: when every host failed (no connection, say)
  /// they are all still tried.
  List<Uri> order(List<Uri> urls) => [
    ...urls.where((url) => !isDown(url)),
    ...urls.where(isDown),
  ];
}
