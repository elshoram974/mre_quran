import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What this install has asked of the push service.
@immutable
class PushRecord {
  /// Creates one.
  const PushRecord({
    this.asked = const {},
    this.joined = const {},
    this.tokenHash,
  });

  /// Every topic asked for and not yet left, whether or not the service
  /// answered: each is left when no longer wanted.
  final Set<String> asked;

  /// The topics the service confirmed.
  final Set<String> joined;

  /// The SHA-256 of the token they were joined with. A new token (a restored
  /// phone, a reinstall's backup) has joined nothing.
  final String? tokenHash;
}

/// Keeps the [PushRecord].
abstract interface class PushRecordStore {
  Future<PushRecord> load();

  Future<void> save(PushRecord record);
}

/// [PushRecordStore] in the app's preferences.
class LocalPushRecordStore implements PushRecordStore {
  /// Creates one over [preferences].
  LocalPushRecordStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const _askedKey = 'push.asked';
  static const _joinedKey = 'push.joined';
  static const _tokenKey = 'push.token_hash';

  @override
  Future<PushRecord> load() async {
    final (asked, joined, tokenHash) = await (
      _preferences.getStringList(_askedKey),
      _preferences.getStringList(_joinedKey),
      _preferences.getString(_tokenKey),
    ).wait;
    return PushRecord(
      asked: {...?asked},
      joined: {...?joined},
      tokenHash: tokenHash,
    );
  }

  @override
  Future<void> save(PushRecord record) async {
    await Future.wait([
      _preferences.setStringList(_askedKey, [...record.asked]),
      _preferences.setStringList(_joinedKey, [...record.joined]),
      if (record.tokenHash case final hash?)
        _preferences.setString(_tokenKey, hash)
      else
        _preferences.remove(_tokenKey),
    ]);
  }
}
