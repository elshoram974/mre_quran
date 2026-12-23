/// The phone's side of the push service (docs/PUSH.md). Each call answers
/// rather than throws: a failed one is tried again at the next start.
abstract interface class PushPlatform {
  /// Whether this phone and this build can receive.
  Future<bool> available();

  /// What the native side needs to draw a notice on its own, with the app
  /// closed: its [language], the channel's name, and whether the person has
  /// the announcements on. Nothing leaves the phone.
  Future<void> configure({
    required String language,
    required String channelName,
    required bool enabled,
  });

  /// Joins [topic]; true once the service has it.
  Future<bool> subscribe(String topic);

  /// Leaves [topic]; true once the service has it.
  Future<bool> unsubscribe(String topic);

  /// This install's token, or null. Asking may make one, so it is asked only
  /// of an install that joins or has joined.
  Future<String?> token();

  /// Stops making tokens and gives up the one it has. True when that left
  /// every topic with it.
  Future<bool> stop();

  /// The routes of taps on notices while the app runs, for a platform that
  /// reports them here (Apple; Android's come the way the reminders' do).
  Stream<String> get taps;

  /// The route of a tap that came before [taps] was listened to, once.
  Future<String?> takeTap();
}

/// A phone with no push service, and what tests get.
class NoPushPlatform implements PushPlatform {
  /// Creates one.
  const NoPushPlatform();

  @override
  Future<bool> available() async => false;

  @override
  Future<void> configure({
    required String language,
    required String channelName,
    required bool enabled,
  }) async {}

  @override
  Future<bool> subscribe(String topic) async => false;

  @override
  Future<bool> unsubscribe(String topic) async => false;

  @override
  Future<String?> token() async => null;

  @override
  Future<bool> stop() async => false;

  @override
  Stream<String> get taps => const Stream<String>.empty();

  @override
  Future<String?> takeTap() async => null;
}
