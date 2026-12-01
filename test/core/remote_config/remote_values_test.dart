import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
      RemoteValues.disabledFeaturesKey: '["asbab"]',
      RemoteValues.privacyPolicyUrlKey: 'https://example.org/privacy',
      RemoteValues.privacyPolicyVersionKey: '2',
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
    expect(values.allows(RemoteFeature.asbab), isFalse);
    expect(values.allows(RemoteFeature.tafsir), isTrue);
    expect(values.privacyPolicyUrl, 'https://example.org/privacy');
    expect(values.privacyPolicyVersion, 2);
  });

  test('the defaults, and an empty source, change nothing', () {
    final defaults = RemoteValues.read(
      (key) => '${RemoteValues.defaults[key] ?? ''}',
    );
    expect(defaults, const RemoteValues());
    expect(read({}), const RemoteValues());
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
    // a parameter's up to 100, a known type, and JSON that parses.
    final groups = (template['parameterGroups']! as Map<String, Object?>).values
        .cast<Map<String, Object?>>();
    for (final group in groups) {
      expect((group['description']! as String).length, lessThanOrEqualTo(256));
    }
    for (final MapEntry(:key, value: parameter) in parameters.entries) {
      expect(
        (parameter['description']! as String).length,
        lessThanOrEqualTo(100),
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
    expect(values.disabledFeatures, isEmpty);
    expect(values.mediaHosts, isEmpty);
  });
}
