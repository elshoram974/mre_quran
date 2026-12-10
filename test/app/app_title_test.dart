import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/quran_app.dart';

void main() {
  test('the name follows the system language, Latin for the rest', () {
    expect(systemAppTitle(const Locale('ar', 'EG')), 'مصحفي');
    expect(systemAppTitle(const Locale('en')), 'Mushafi');
    expect(systemAppTitle(const Locale('fr')), 'Mushafi');
  });
}
