import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Maps keys file (`docs/GOOGLE_MAPS_SETUP.md`): the real one is never in
/// git, so what is in git must hold its two fields and no key.
void main() {
  for (final path in const [
    'assets/config/google_maps.example.json',
    'app_assets/config/google_maps.local.json',
  ]) {
    test('$path has the two keys, left empty', () {
      final config =
          jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
      expect(config['androidApiKey'], '');
      expect(config['iosApiKey'], '');
    });
  }

  test('git ignores the file with the keys', () {
    expect(
      File('.gitignore').readAsLinesSync(),
      contains('/assets/config/*.local.json'),
    );
  });
}
