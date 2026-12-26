import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/recitation_prefs.dart';

/// Stores the recitation choices, on the device only.
abstract interface class RecitationPrefsRepository {
  /// Returns the saved choices, or the defaults.
  Future<RecitationPrefs> load();

  /// Replaces the saved choices.
  Future<void> save(RecitationPrefs prefs);
}

/// SharedPreferences-backed [RecitationPrefsRepository].
class LocalRecitationPrefsRepository implements RecitationPrefsRepository {
  /// Creates a repository over [preferences].
  LocalRecitationPrefsRepository(this._preferences);

  final SharedPreferencesAsync _preferences;
  static const _qiraaKey = 'recitation.qiraaOverride';
  static const _reciterKey = 'recitation.lastReciterByQiraa';
  static const _capKey = 'recitation.storageCapBytes';
  static const _cellularKey = 'recitation.allowCellular';
  static const _askedKey = 'recitation.cellularAsked';
  static const _autoNextKey = 'recitation.autoNextSurah';
  static const _speedKey = 'recitation.speed';
  static const _repeatKey = 'recitation.repeat';
  static const _continueKey = 'recitation.continueToEnd';
  static const _favouritesKey = 'recitation.favouriteSheikhs';
  static const _skipKey = 'recitation.skipSeconds';
  static const _stepSurahKey = 'recitation.stepBySurah';
  static const _keepHeardKey = 'recitation.keepHeard';

  @override
  Future<RecitationPrefs> load() async {
    try {
      return await _read();
    } on Object {
      // A key holding another type than expected (a damaged or hand-edited
      // store) must not stop the recitation from opening.
      return const RecitationPrefs();
    }
  }

  Future<RecitationPrefs> _read() async {
    const defaults = RecitationPrefs();
    final int? cap = await _preferences.getInt(_capKey);
    final double? speed = await _preferences.getDouble(_speedKey);
    final int? repeat = await _preferences.getInt(_repeatKey);
    final int? skip = await _preferences.getInt(_skipKey);
    return RecitationPrefs(
      skipSeconds: RecitationPrefs.skipChoices.contains(skip)
          ? skip!
          : defaults.skipSeconds,
      stepBySurah:
          await _preferences.getBool(_stepSurahKey) ?? defaults.stepBySurah,
      qiraaOverride: await _preferences.getString(_qiraaKey),
      lastReciterByQiraa: _decode(await _preferences.getString(_reciterKey)),
      storageCapBytes: cap != null && cap >= 0 ? cap : defaults.storageCapBytes,
      allowCellular:
          await _preferences.getBool(_cellularKey) ?? defaults.allowCellular,
      cellularAsked:
          await _preferences.getBool(_askedKey) ?? defaults.cellularAsked,
      autoNextSurah:
          await _preferences.getBool(_autoNextKey) ?? defaults.autoNextSurah,
      speed:
          speed != null &&
              speed >= RecitationPrefs.minSpeed &&
              speed <= RecitationPrefs.maxSpeed
          ? speed
          : defaults.speed,
      repeat:
          repeat != null &&
              repeat >= RecitationPrefs.minRepeat &&
              repeat <= RecitationPrefs.maxRepeat
          ? repeat
          : defaults.repeat,
      continueToEnd:
          await _preferences.getBool(_continueKey) ?? defaults.continueToEnd,
      keepHeard:
          await _preferences.getBool(_keepHeardKey) ?? defaults.keepHeard,
      favouriteSheikhs:
          await _preferences.getStringList(_favouritesKey) ??
          defaults.favouriteSheikhs,
    );
  }

  @override
  Future<void> save(RecitationPrefs prefs) async {
    final String? override = prefs.qiraaOverride;
    if (override == null) {
      await _preferences.remove(_qiraaKey);
    } else {
      await _preferences.setString(_qiraaKey, override);
    }
    await _preferences.setString(
      _reciterKey,
      jsonEncode(prefs.lastReciterByQiraa),
    );
    await _preferences.setInt(_capKey, prefs.storageCapBytes);
    await _preferences.setBool(_cellularKey, prefs.allowCellular);
    await _preferences.setBool(_askedKey, prefs.cellularAsked);
    await _preferences.setBool(_autoNextKey, prefs.autoNextSurah);
    await _preferences.setDouble(_speedKey, prefs.speed);
    await _preferences.setInt(_repeatKey, prefs.repeat);
    await _preferences.setBool(_continueKey, prefs.continueToEnd);
    await _preferences.setStringList(_favouritesKey, prefs.favouriteSheikhs);
    await _preferences.setInt(_skipKey, prefs.skipSeconds);
    await _preferences.setBool(_stepSurahKey, prefs.stepBySurah);
    await _preferences.setBool(_keepHeardKey, prefs.keepHeard);
  }

  static Map<String, String> _decode(String? raw) {
    if (raw == null) return const <String, String>{};
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return const <String, String>{};
      return <String, String>{
        for (final MapEntry<Object?, Object?> e in decoded.entries)
          if (e.key is String && e.value is String)
            e.key! as String: e.value! as String,
      };
    } on FormatException {
      return const <String, String>{};
    }
  }
}
