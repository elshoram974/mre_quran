import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/store_links.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/remote_config/rating_prompt_config.dart';
import 'package:mre_quran/core/remote_config/remote_values.dart';

void main() {
  RemoteValues read(Map<String, String> values) =>
      RemoteValues.read((key) => values[key] ?? '');

  group('the update rule', () {
    const rule = UpdateRule(minBuild: 5, currentBuild: 9, showUpdate: true);

    test('below the lowest build, required; below the newest, offered', () {
      expect(rule.needOf(4), UpdateNeed.required);
      expect(rule.needOf(5), UpdateNeed.optional);
      expect(rule.needOf(9), UpdateNeed.none);
      expect(rule.needOf(12), UpdateNeed.none);
      // Without show_update the newest is not offered.
      expect(const UpdateRule(currentBuild: 9).needOf(5), UpdateNeed.none);
      // An unknown build is never stopped.
      expect(rule.needOf(null), UpdateNeed.none);
      expect(rule.needOf(0), UpdateNeed.none);
    });

    test('read per store; an unreadable or missing one asks for nothing', () {
      final values = read({
        RemoteValues.updateConfigKey: jsonEncode({
          'google': {'min_build': 3, 'current_version': 7, 'show_update': true},
          'apple': 'nonsense',
          'huawei': {'min_build': -2, 'current_version': '9'},
        }),
      });
      expect(
        values.ruleOf(AppStore.google),
        const UpdateRule(minBuild: 3, currentBuild: 7, showUpdate: true),
      );
      expect(values.ruleOf(AppStore.apple), UpdateRule.none);
      expect(values.ruleOf(AppStore.huawei), UpdateRule.none);
      expect(
        read({RemoteValues.updateConfigKey: '{oops'}).updateRules,
        isEmpty,
      );
    });
  });

  test('store links, hosts and hidden things are read, and only what is '
      'well formed is kept', () {
    final values = read({
      'play_store_link': ' https://play.google.com/store/apps/details?id=x ',
      'app_store_link': 'not a link',
      'app_gallery_link': 'ftp://appgallery.huawei.com/app/C1',
      RemoteValues.mediaHostsKey: jsonEncode({
        'hafs-kfqc': {
          'base': 'https://mirror.example/hafs/kfqc/',
          'archives': 'https://mirror.example/packs',
        },
        'warsh-kfqc': {'base': 'javascript:alert(1)'},
        'qalon-kfqc': 'https://x',
      }),
      RemoteValues.disabledEditionsKey: '["warsh-kfqc", 3, " "]',
      RemoteValues.enabledFeaturesKey: '["tafsir", "listen", "new_one", 3]',
      RemoteValues.contactEmailKey: ' help@example.org ',
      RemoteValues.contactWhatsAppKey: '+20 100-000-0000',
      RemoteValues.privacyPolicyUrlKey: 'https://example.org/privacy',
      RemoteValues.privacyPolicyVersionKey: '2',
      RemoteValues.recitationMirrorsKey: ' TRUE ',
    });
    expect(values.storeLinks, {
      AppStore.google: 'https://play.google.com/store/apps/details?id=x',
    });
    expect(values.mediaHosts, {
      'hafs-kfqc': MediaHost(
        base: Uri.parse('https://mirror.example/hafs/kfqc'),
        archives: Uri.parse('https://mirror.example/packs'),
      ),
    });
    expect(values.disabledEditions, {'warsh-kfqc'});
    expect(values.features.has(AppFeature.asbab), isFalse);
    expect(values.features.has(AppFeature.tafsir), isTrue);
    expect(values.contactEmail, 'help@example.org');
    expect(values.contactWhatsApp, '201000000000');
    expect(values.privacyPolicyUrl, 'https://example.org/privacy');
    expect(values.privacyPolicyVersion, 2);
    expect(values.recitationMirrors, isTrue);
    expect(read({}).recitationMirrors, isTrue);
    for (final text in ['false', '1', 'yes']) {
      expect(
        read({RemoteValues.recitationMirrorsKey: text}).recitationMirrors,
        isFalse,
        reason: text,
      );
    }
  });

  group('the rating prompt', () {
    RatingPromptConfig prompt(String json) =>
        read({RemoteValues.ratingPromptKey: json}).ratingPrompt;

    test('is on, after ten opens, when Remote Config says nothing', () {
      for (final values in [read({}).ratingPrompt, prompt('')]) {
        expect(values, const RatingPromptConfig());
      }
      const config = RatingPromptConfig();
      expect(config.enabled, isTrue);
      expect(config.afterOpens, 10);
      expect(config.snoozeDays, 14);
      expect(config.maxPrompts, 3);
    });

    test('reads what was sent, and keeps each number in its range', () {
      expect(
        prompt(
          '{"enabled": false, "after_opens": 25, "snooze_days": 30, '
          '"max_prompts": 5}',
        ),
        const RatingPromptConfig(
          enabled: false,
          afterOpens: 25,
          snoozeDays: 30,
          maxPrompts: 5,
        ),
      );
      expect(
        prompt('{"after_opens": 0, "snooze_days": 9999, "max_prompts": -1}'),
        const RatingPromptConfig(),
      );
      expect(prompt('{"after_opens": 3}').afterOpens, 3);
    });

    test('a value that is not JSON, or has the wrong shape, changes '
        'nothing', () {
      for (final text in ['{oops', '[1, 2]', '"on"', '7', '{"enabled": 1}']) {
        expect(prompt(text), const RatingPromptConfig(), reason: text);
      }
    });

    test('is part of the values: a new one is a different one', () {
      expect(
        const RemoteValues(),
        isNot(
          const RemoteValues(ratingPrompt: RatingPromptConfig(enabled: false)),
        ),
      );
    });
  });

  test('a new feature is on until the console list says otherwise, and the '
      'tasbih is one of them', () {
    expect(AppFeature.values.map((f) => f.id), contains('tasbih'));
    expect(read({}).features.has(AppFeature.tasbih), isTrue);
    expect(
      read({RemoteValues.enabledFeaturesKey: '["tafsir"]'}).features
          .has(AppFeature.tasbih),
      isFalse,
    );
  });

  test('the defaults, and an empty source, change nothing', () {
    final defaults = RemoteValues.read(
      (key) => '${RemoteValues.defaults[key] ?? ''}',
    );
    for (final values in [defaults, read({})]) {
      expect(values.updateRules, isEmpty);
      expect(values.mediaHosts, isEmpty);
      expect(values.disabledEditions, isEmpty);
      for (final feature in AppFeature.values) {
        expect(values.features.has(feature), isTrue, reason: feature.id);
      }
      expect(values.contactEmail, isEmpty);
      expect(values.contactWhatsApp, isEmpty);
      expect(values.recitationMirrors, isTrue);
    }
  });

  test('the console template holds every key, with values the app reads as '
      'the defaults would', () {
    final template = jsonDecode(
      File('firebase/remote_config_template.json').readAsStringSync(),
    ) as Map<String, Object?>;
    final parameters = <String, Map<String, Object?>>{
      for (final group
          in (template['parameterGroups']! as Map<String, Object?>).values)
        ...((group! as Map<String, Object?>)['parameters']!
                as Map<String, Object?>)
            .cast<String, Map<String, Object?>>(),
    };
    expect(parameters.keys.toSet(), RemoteValues.defaults.keys.toSet());
    String value(String key) {
      final given = parameters[key]!['defaultValue']! as Map<String, Object?>;
      return given['useInAppDefault'] == true
          ? '${RemoteValues.defaults[key]}'
          : given['value']! as String;
    }

    // What the console accepts: a group's description up to 256 characters,
    // a parameter's too, a known type, and JSON that parses.
    final groups = (template['parameterGroups']! as Map<String, Object?>).values
        .cast<Map<String, Object?>>();
    for (final group in groups) {
      expect((group['description']! as String).length, lessThanOrEqualTo(256));
    }
    for (final MapEntry(:key, value: parameter) in parameters.entries) {
      expect(
        (parameter['description']! as String).length,
        lessThanOrEqualTo(256),
        reason: key,
      );
      expect(
        ['STRING', 'NUMBER', 'BOOLEAN', 'JSON'],
        contains(parameter['valueType']),
        reason: key,
      );
      if (parameter['valueType'] == 'JSON') {
        expect(() => jsonDecode(value(key)), returnsNormally, reason: key);
      }
    }
    expect(template.keys, ['parameterGroups']);

    final values = RemoteValues.read(value);
    for (final store in AppStore.values) {
      expect(values.ruleOf(store).needOf(1), UpdateNeed.none);
    }
    expect(values.disabledEditions, isEmpty);
    expect(values.mediaHosts, isEmpty);
    // The published defaults are the app's own, but for the contact lines,
    // which the app holds none of. The store links are written out, as the
    // empty default stands for AppConfig's.
    for (final key in RemoteValues.defaults.keys) {
      if (key == RemoteValues.contactEmailKey ||
          key == RemoteValues.contactWhatsAppKey ||
          key == RemoteValues.updateConfigKey ||
          key == RemoteValues.privacyPolicyUrlKey ||
          RemoteValues.storeLinkKeys.containsValue(key)) {
        continue;
      }
      expect(value(key), '${RemoteValues.defaults[key]}', reason: key);
    }
    for (final MapEntry(key: store, value: key)
        in RemoteValues.storeLinkKeys.entries) {
      expect(value(key), storeUrlOf(store, const RemoteValues()), reason: key);
    }
    expect(jsonDecode(value(RemoteValues.enabledFeaturesKey)), [
      for (final feature in AppFeature.values) feature.id,
    ]);
    // Firebase's limits: keys and group names up to 256, keys as C names,
    // all values together under 1,000,000 characters.
    var total = 0;
    for (final MapEntry(:key) in parameters.entries) {
      expect(key, matches(RegExp(r'^[A-Za-z_][A-Za-z0-9_]{0,255}$')));
      total += value(key).length;
    }
    expect(total, lessThan(1000000));
    for (final name in (template['parameterGroups']! as Map).keys) {
      expect((name as String).length, lessThanOrEqualTo(256));
    }
  });
}
