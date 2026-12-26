import 'dart:convert';

import 'package:meta/meta.dart';

import '../config/app_config.dart';
import '../features/app_feature.dart';
import 'rating_prompt_config.dart';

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
    this.features = Features.all,
    this.contactEmail = '',
    this.contactWhatsApp = '',
    this.received = false,
    this.privacyPolicyUrl = '',
    this.privacyPolicyVersion = 0,
    this.recitationMirrors = true,
    this.ratingPrompt = const RatingPromptConfig(),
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
      features: switch (json(enabledFeaturesKey)) {
        final List<Object?> names => Features.of(names),
        _ => Features.all,
      },
      contactEmail: _email(value(contactEmailKey)),
      contactWhatsApp: _phone(value(contactWhatsAppKey)),
      received: true,
      privacyPolicyUrl: _webAddress(value(privacyPolicyUrlKey)) ?? '',
      privacyPolicyVersion: int.tryParse(value(privacyPolicyVersionKey)) ?? 0,
      // Unset is the default, on: only a written value turns the mirrors off.
      recitationMirrors: const {
        '',
        'true',
      }.contains(value(recitationMirrorsKey).trim().toLowerCase()),
      ratingPrompt: RatingPromptConfig.fromJson(json(ratingPromptKey)),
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

  /// The features that are on (`enabled_features`, D-133).
  static const String enabledFeaturesKey = 'enabled_features';

  /// The address people can write to (`contact_email`).
  static const String contactEmailKey = 'contact_email';

  /// The WhatsApp number people can write to (`contact_whatsapp`).
  static const String contactWhatsAppKey = 'contact_whatsapp';

  /// The privacy policy's address (`privacy_policy_url`).
  static const String privacyPolicyUrlKey = 'privacy_policy_url';

  /// The privacy policy's version (`privacy_policy_version`). Raised above
  /// the one a person agreed to, the app shows the new text and asks again.
  static const String privacyPolicyVersionKey = 'privacy_policy_version';

  /// Whether a recitation may come from a mirror when everyayah.com fails
  /// (`use_recitation_mirrors`, D-135).
  static const String recitationMirrorsKey = 'use_recitation_mirrors';

  /// When the app asks to be rated (`rating_prompt`, D-181).
  static const String ratingPromptKey = 'rating_prompt';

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
    enabledFeaturesKey: jsonEncode([
      for (final feature in AppFeature.values) feature.id,
    ]),
    contactEmailKey: '',
    contactWhatsAppKey: '',
    privacyPolicyUrlKey: '',
    privacyPolicyVersionKey: AppConfig.privacyPolicyVersion,
    recitationMirrorsKey: true,
    ratingPromptKey: jsonEncode(const RatingPromptConfig().toJson()),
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

  /// The features that are on.
  final Features features;

  /// The address to write to; empty hides it.
  final String contactEmail;

  /// The WhatsApp number to write to, digits only; empty hides it.
  final String contactWhatsApp;

  /// Whether these were read from Remote Config, rather than being the
  /// values the app holds before it answers.
  final bool received;

  /// The privacy policy's address, or empty for the app's own.
  final String privacyPolicyUrl;

  /// The privacy policy's version, 0 when none was sent (D-132).
  final int privacyPolicyVersion;

  /// Whether the recitation's mirrors may be asked; off until sent.
  final bool recitationMirrors;

  /// When the rating card is shown; the app's own until sent.
  final RatingPromptConfig ratingPrompt;

  /// The rule of [store]; none when it was sent none.
  UpdateRule ruleOf(AppStore store) => updateRules[store] ?? UpdateRule.none;

  @override
  bool operator ==(Object other) =>
      other is RemoteValues &&
      _mapEquals(other.updateRules, updateRules) &&
      _mapEquals(other.storeLinks, storeLinks) &&
      _mapEquals(other.mediaHosts, mediaHosts) &&
      _setEquals(other.disabledEditions, disabledEditions) &&
      other.features == features &&
      other.contactEmail == contactEmail &&
      other.contactWhatsApp == contactWhatsApp &&
      other.received == received &&
      other.privacyPolicyUrl == privacyPolicyUrl &&
      other.privacyPolicyVersion == privacyPolicyVersion &&
      other.recitationMirrors == recitationMirrors &&
      other.ratingPrompt == ratingPrompt;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(updateRules.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(storeLinks.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(mediaHosts.entries.map((e) => (e.key, e.value))),
    Object.hashAllUnordered(disabledEditions),
    features,
    contactEmail,
    contactWhatsApp,
    received,
    privacyPolicyUrl,
    privacyPolicyVersion,
    recitationMirrors,
    ratingPrompt,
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

  /// [text] when it reads as an email address, else empty.
  static String _email(String text) {
    final trimmed = text.trim();
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)
        ? trimmed
        : '';
  }

  /// The digits of a phone number in international form, written with or
  /// without `+`, spaces or dashes; empty when it is none.
  static String _phone(String text) {
    final digits = text.replaceAll(RegExp(r'[\s+()-]'), '');
    return RegExp(r'^\d{7,15}$').hasMatch(digits) ? digits : '';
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
