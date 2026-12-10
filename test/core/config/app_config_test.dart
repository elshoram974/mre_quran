import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';

void main() {
  test('every address is https on the media host', () {
    expect(AppConfig.mediaBase, startsWith('https://'));
    expect(AppConfig.mediaBase, endsWith('/'));
    expect(AppConfig.privacyPolicy, startsWith(AppConfig.mediaBase));
  });

  test('contact links open WhatsApp and email', () {
    expect(
      AppConfig.whatsApp('201000000000').toString(),
      'https://wa.me/201000000000',
    );
    final mail = AppConfig.mail('help@example.org');
    expect(mail.scheme, 'mailto');
    expect(mail.path, 'help@example.org');
  });
}
