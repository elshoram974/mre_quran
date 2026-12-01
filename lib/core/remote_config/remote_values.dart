import 'dart:convert';

import 'package:meta/meta.dart';

/// The store an install came from, and so where its updates come from. Its
/// [key] names its rules in `app_update_config`.
enum AppStore {
  /// Google Play.
  google,

  /// The App Store.
  apple,

  /// Huawei AppGallery.
  huawei;

  /// The name of its entry in `app_update_config`.
  String get key => name;
}

/// What an install needs, by the rules of its store.
enum UpdateNeed {
  /// Nothing: it is current, or no rule asks for more.
  none,

  /// A newer build is out: offered, and may be put off.
  optional,

  /// This build is below the lowest the store's rule allows: the app waits
  /// for the update.
  required,
}

/// The update rules of one store, in build numbers (the number after `+` in
/// `version` in pubspec.yaml, which every upload raises).
@immutable
class UpdateRule {
  /// Creates a rule.
  const UpdateRule({
    this.minBuild = 0,
    this.currentBuild = 0,
    this.showUpdate = false,
  });

  /// Reads a rule, `{min_build, current_version, show_update}`; anything
  /// unreadable gives none.
  factory UpdateRule.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return none;
    int build(Object? value) => value is num && value >= 0 ? value.toInt() : 0;
    return UpdateRule(
      minBuild: build(json['min_build']),
      currentBuild: build(json['current_version']),
      showUpdate: json['show_update'] == true,
    );
  }

  /// A rule that asks for nothing.
  static const UpdateRule none = UpdateRule();

  /// Builds below it must update.
  final int minBuild;

  /// The newest build in the store.
  final int currentBuild;

  /// Whether a build below [currentBuild] is offered the update.
  final bool showUpdate;

  /// What [build] needs; nothing when it is unknown.
  UpdateNeed needOf(int? build) {
    if (build == null || build <= 0) return UpdateNeed.none;
    if (build < minBuild) return UpdateNeed.required;
    if (showUpdate && build < currentBuild) return UpdateNeed.optional;
    return UpdateNeed.none;
  }

  /// The form `app_update_config` holds.
  Map<String, Object> toJson() => {
    'min_build': minBuild,
    'current_version': currentBuild,
    'show_update': showUpdate,
  };

  @override
  bool operator ==(Object other) =>
      other is UpdateRule &&
      other.minBuild == minBuild &&
      other.currentBuild == currentBuild &&
      other.showUpdate == showUpdate;

  @override
  int get hashCode => Object.hash(minBuild, currentBuild, showUpdate);
}

/// Where an edition's page files are served from instead of the address in
/// its bundled manifest: its folder ([base]) and, when given, the folder of
/// its offline archives ([archives]). Every file is checked against its
/// SHA-256, so a host serving anything else is refused.
@immutable
class MediaHost {
  /// Creates a host.
  const MediaHost({required this.base, this.archives});

  /// The edition's folder, holding its `svg` and `json` folders.
  final Uri base;

  /// The folder holding its archives, by their names; null keeps theirs.
  final Uri? archives;

  @override
  bool operator ==(Object other) =>
      other is MediaHost && other.base == base && other.archives == archives;

  @override
  int get hashCode => Object.hash(base, archives);
}

/// The parts of the app that can be turned off from afar, by their names in
/// `disabled_features`.
abstract final class RemoteFeature {
  /// The tafsir of an ayah.
  static const String tafsir = 'tafsir';

  /// The occasions of revelation (asbab al-nuzul).
  static const String asbab = 'asbab';
}

/// What Firebase Remote Config says, read with a fallback for every key: a
/// value missing, of the wrong type, or not well-formed gives the default,
/// so nothing sent from afar can stop the app.
///
/// The keys, their types and their meaning: `docs/REMOTE_CONFIG_PLAN.md`;
/// the template uploaded to the console: `firebase/remote_config_template.json`.
@immutable
class RemoteValues {
  /// Creates the values.
  const RemoteValues({
    this.updateRules = const {},
    this.storeLinks = const {},
    this.mediaHosts = const {},
    this.disabledEditions = const {},
    this.disabledFeatures = const {},
    this.privacyPolicyUrl = '',
    this.privacyPolicyVersion = 0,
  });

  /// Reads the values through [value], which gives a key's text, empty when
  /// it has none.
  factory RemoteValues.read(String Function(String key) value) {
    Object? json(String key) {
      final text = value(key).trim();
      if (text.isEmpty) return null;
      try {
        return jsonDecode(text);
      } on FormatException {
        return null;
      }
    }

    final rules = json(updateConfigKey);
    final hosts = json(mediaHostsKey);
    return RemoteValues(
      updateRules: {
        if (rules is Map<String, Object?>)
          for (final store in AppStore.values)
            if (UpdateRule.fromJson(rules[store.key]) case final rule
                when rule != UpdateRule.none)
              store: rule,
      },
      storeLinks: {
        for (final MapEntry(key: store, value: key) in storeLinkKeys.entries)
          store: ?_webAddress(value(key)),
      },
      mediaHosts: {
        if (hosts is Map<String, Object?>)
          for (final MapEntry(:key, value: host) in hosts.entries)
            key: ?_host(host),
      },
      disabledEditions: _names(json(disabledEditionsKey)),
      disabledFeatures: _names(json(disabledFeaturesKey)),
      privacyPolicyUrl: _webAddress(value(privacyPolicyUrlKey)) ?? '',
      privacyPolicyVersion: int.tryParse(value(privacyPolicyVersionKey)) ?? 0,
    );
  }

  /// The update rules, by store (`app_update_config`).
  static const String updateConfigKey = 'app_update_config';

  /// The app's page in each store (`play_store_link`…).
  static const Map<AppStore, String> storeLinkKeys = {
    AppStore.google: 'play_store_link',
    AppStore.apple: 'app_store_link',
    AppStore.huawei: 'app_gallery_link',
  };

  /// Where each edition's pages are served (`mushaf_media_hosts`).
  static const String mediaHostsKey = 'mushaf_media_hosts';

  /// The editions hidden from everyone (`disabled_mushaf_editions`).
  static const String disabledEditionsKey = 'disabled_mushaf_editions';

  /// The features hidden from everyone (`disabled_features`).
  static const String disabledFeaturesKey = 'disabled_features';

  /// The privacy policy's address (`privacy_policy_url`).
  static const String privacyPolicyUrlKey = 'privacy_policy_url';

  /// The privacy policy's version (`privacy_policy_version`), kept for later.
  static const String privacyPolicyVersionKey = 'privacy_policy_version';

  /// The values the app holds before any arrive, and keeps for a key that
  /// arrives unreadable: no update asked for, nothing hidden, nothing moved.
  /// Empty texts mean "the app's own" ([AppConfig]).
  static Map<String, Object> get defaults => {
    updateConfigKey: jsonEncode({
      for (final store in AppStore.values) store.key: UpdateRule.none.toJson(),
    }),
    for (final key in storeLinkKeys.values) key: '',
    mediaHostsKey: '{}',
    disabledEditionsKey: '[]',
    disabledFeaturesKey: '[]',
    privacyPolicyUrlKey: '',
    privacyPolicyVersionKey: 0,
  };

  /// The update rules sent, by store; a store not here has none.
  final Map<AppStore, UpdateRule> updateRules;

  /// The app's page in each store, where one was sent; the others keep the
  /// app's own.
  final Map<AppStore, String> storeLinks;

  /// Where an edition's pages are served instead, by its id.
  final Map<String, MediaHost> mediaHosts;

  /// The ids of the editions hidden from everyone.
  final Set<String> disabledEditions;

  /// The names of the features hidden from everyone ([RemoteFeature]).
  final Set<String> disabledFeatures;

  /// The privacy policy's address, or empty for the app's own.
  final String privacyPolicyUrl;

  /// The privacy policy's version, 0 when none was sent. Not used yet: the
  /// app asks no one to agree to it.
  final int privacyPolicyVersion;

  /// The rule of [store]; none when it was sent none.
  UpdateRule ruleOf(AppStore store) => updateRules[store] ?? UpdateRule.none;

  /// Whether [feature] is on.
  bool allows(String feature) => !disabledFeatures.contains(feature);

  @override
  bool operator ==(Object other) =>
      other is RemoteValues &&
      _mapEquals(other.updateRules, updateRules) &&
      _mapEquals(other.storeLinks, storeLinks) &&
      _mapEquals(other.mediaHosts, mediaHosts) &&
      _setEquals(other.disabledEditions, disabledEditions) &&
      _setEquals(other.disabledFeatures, disabledFeatures) &&
      other.privacyPolicyUrl == privacyPolicyUrl &&
      other.privacyPolicyVersion == privacyPolicyVersion;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(updateRules.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(storeLinks.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(mediaHosts.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(disabledEditions),
    Object.hashAllUnordered(disabledFeatures),
    privacyPolicyUrl,
    privacyPolicyVersion,
  );

  static bool _mapEquals<K, V>(Map<K, V> a, Map<K, V> b) =>
      a.length == b.length &&
      a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);

  static bool _setEquals<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);

  /// [text] when it is an https or http address with a host, else null.
  static String? _webAddress(String text) {
    final trimmed = text.trim();
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
            uri.host.isNotEmpty &&
            (uri.scheme == 'https' || uri.scheme == 'http')
        ? trimmed
        : null;
  }

  static MediaHost? _host(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final base = json['base'];
    final archives = json['archives'];
    final baseUrl = base is String ? _webAddress(base) : null;
    if (baseUrl == null) return null;
    final archivesUrl = archives is String ? _webAddress(archives) : null;
    return MediaHost(
      base: Uri.parse(_withoutTrailingSlash(baseUrl)),
      archives: archivesUrl == null ? null : Uri.parse(archivesUrl),
    );
  }

  static String _withoutTrailingSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  static Set<String> _names(Object? json) => {
    if (json is List<Object?>)
      for (final name in json)
        if (name is String && name.trim().isNotEmpty) name.trim(),
  };
}
