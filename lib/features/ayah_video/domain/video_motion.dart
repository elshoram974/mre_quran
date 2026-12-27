/// The size of a video and how its letters move: one set of numbers for the
/// preview and for what the phone makes, so they cannot differ.
abstract final class VideoMotion {
  /// The width of a video, in pixels.
  static const int width = 720;

  /// The height of a video, in pixels: upright, as phones show stories.
  static const int height = 1280;

  /// How long a letter takes to come down into its place, in milliseconds.
  static const double settleMs = 380;

  /// How long the words on the screen take to go, in milliseconds.
  static const double outMs = 260;

  /// How far above its place a letter starts, in pixels of the video.
  static const double drop = 40;

  /// How long the video takes to open from black and to close to it.
  static const double fadeMs = 400;

  /// How far a letter that started to come down at [atMs] is, from 0 to 1.
  static double settled(double nowMs, double atMs) {
    final k = ((nowMs - atMs) / settleMs).clamp(0.0, 1.0);
    return 1 - (1 - k) * (1 - k) * (1 - k);
  }

  /// How much is seen of words that go at [endMs], from 0 to 1.
  static double shown(double nowMs, double endMs) =>
      ((endMs - nowMs) / outMs).clamp(0.0, 1.0);

  /// How dark the whole video is at [nowMs], from 0 to 1.
  static double dark(double nowMs, double totalMs) {
    final edge = nowMs < totalMs - nowMs ? nowMs : totalMs - nowMs;
    return (1 - edge / fadeMs).clamp(0.0, 1.0);
  }
}
