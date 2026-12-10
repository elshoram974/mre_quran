import 'package:shared_preferences/shared_preferences.dart';

/// What the device remembers of the policy: the version agreed to, and the
/// one the install started with where no agreement was asked.
typedef ConsentRecord = ({int? accepted, int? seen});

/// Keeps the [ConsentRecord] on the device.
abstract interface class ConsentRepository {
  /// What is remembered.
  Future<ConsentRecord> load();

  /// Notes that the person agreed to [version].
  Future<void> saveAccepted(int version);

  /// Notes that the install started with [version], unasked.
  Future<void> saveSeen(int version);
}

/// SharedPreferences-backed [ConsentRepository].
class LocalConsentRepository implements ConsentRepository {
  /// Creates the repository.
  LocalConsentRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _acceptedKey = 'privacy.accepted_version';
  static const _seenKey = 'privacy.seen_version';

  @override
  Future<ConsentRecord> load() async => (
    accepted: await _preferences.getInt(_acceptedKey),
    seen: await _preferences.getInt(_seenKey),
  );

  @override
  Future<void> saveAccepted(int version) =>
      _preferences.setInt(_acceptedKey, version);

  @override
  Future<void> saveSeen(int version) => _preferences.setInt(_seenKey, version);
}
