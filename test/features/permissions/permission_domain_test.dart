import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/permissions/domain/app_permission.dart';
import 'package:mre_quran/features/permissions/domain/permission_guide.dart';
import 'package:mre_quran/features/permissions/domain/phone_maker.dart';

void main() {
  test('the maker is read from the brand first, then the manufacturer', () {
    PhoneMaker of(String manufacturer, String brand) =>
        PhoneMaker.ofAndroid(manufacturer: manufacturer, brand: brand);
    expect(of('samsung', 'samsung'), PhoneMaker.samsung);
    expect(of('Xiaomi', 'Redmi'), PhoneMaker.xiaomi);
    expect(of('Xiaomi', 'POCO'), PhoneMaker.xiaomi);
    expect(of('HUAWEI', 'HONOR'), PhoneMaker.honor);
    expect(of('HUAWEI', 'HUAWEI'), PhoneMaker.huawei);
    expect(of('OPPO', 'realme'), PhoneMaker.oppo);
    expect(of('OnePlus', 'OnePlus'), PhoneMaker.oneplus);
    expect(of('vivo', 'iQOO'), PhoneMaker.vivo);
    expect(of('Google', 'google'), PhoneMaker.pixel);
    expect(of('motorola', 'moto'), PhoneMaker.otherAndroid);
    expect(of('', ''), PhoneMaker.otherAndroid);
  });

  test('every guide opens with the steps of this phone and offers the '
      'others', () {
    for (final topic in GuideTopic.values) {
      for (final maker in PhoneMaker.values) {
        // iOS has no exact alarm setting, and no guide of it is shown there.
        if (topic == GuideTopic.exactAlarms && maker == PhoneMaker.apple) {
          continue;
        }
        final sections = GuideSection.of(topic, maker);
        expect(sections.toSet(), hasLength(sections.length));
        // The first fits the phone.
        expect(sections.first.makers, contains(maker), reason: '$topic $maker');
        // iPhone steps are never first on an Android phone.
        if (maker != PhoneMaker.apple) {
          expect(sections.first, isNot(GuideSection.iphone));
        }
      }
    }
    expect(
      GuideSection.of(GuideTopic.background, PhoneMaker.huawei).first,
      GuideSection.huawei,
    );
    expect(
      GuideSection.of(GuideTopic.background, PhoneMaker.otherAndroid).first,
      GuideSection.android,
    );
    expect(
      GuideSection.of(GuideTopic.background, PhoneMaker.samsung),
      containsAll(GuideSection.values),
    );
  });

  test('each permission has a guide', () {
    expect(
      AppPermission.values.map(GuideTopic.of).toSet(),
      GuideTopic.values.toSet(),
    );
  });

  test('every feature that alerts asks for notifications first', () {
    for (final feature in PermissionFeature.values) {
      expect(feature.needs.first, AppPermission.notifications);
    }
    expect(PermissionFeature.prayerAlarms.needs, [
      AppPermission.notifications,
      AppPermission.exactAlarms,
      AppPermission.fullScreen,
      AppPermission.alarmVolume,
      AppPermission.battery,
    ]);
    expect(PermissionFeature.reminders.needs, [AppPermission.notifications]);
  });
}
