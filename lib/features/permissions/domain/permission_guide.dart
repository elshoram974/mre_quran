import 'app_permission.dart';
import 'phone_maker.dart';

/// What a step-by-step guide teaches.
enum GuideTopic {
  /// Allowing the app's notifications.
  notifications,

  /// Allowing exact alarms.
  exactAlarms,

  /// Letting a ringing alarm fill the screen (iOS: letting the app set
  /// alarms).
  fullScreen,

  /// Keeping the app running: battery saving and the maker's auto start.
  background,

  /// Allowing the place.
  location,

  /// Raising the alarm volume.
  volume;

  /// The guide that teaches how to give [permission].
  static GuideTopic of(AppPermission permission) => switch (permission) {
    AppPermission.notifications => notifications,
    AppPermission.exactAlarms => exactAlarms,
    AppPermission.fullScreen => fullScreen,
    AppPermission.battery => background,
    AppPermission.location => location,
    AppPermission.alarmVolume => volume,
  };
}

/// One set of steps of a guide, for the phones it fits.
enum GuideSection {
  /// Samsung.
  samsung({PhoneMaker.samsung}),

  /// Xiaomi, Redmi and POCO.
  xiaomi({PhoneMaker.xiaomi}),

  /// Huawei.
  huawei({PhoneMaker.huawei}),

  /// Honor.
  honor({PhoneMaker.honor}),

  /// Oppo and Realme.
  oppo({PhoneMaker.oppo}),

  /// OnePlus.
  oneplus({PhoneMaker.oneplus}),

  /// vivo.
  vivo({PhoneMaker.vivo}),

  /// Pixel and Android as Google ships it.
  pixel({PhoneMaker.pixel}),

  /// Every Android phone with no steps of its own here.
  android({
    PhoneMaker.samsung,
    PhoneMaker.xiaomi,
    PhoneMaker.huawei,
    PhoneMaker.honor,
    PhoneMaker.oppo,
    PhoneMaker.oneplus,
    PhoneMaker.vivo,
    PhoneMaker.pixel,
    PhoneMaker.otherAndroid,
  }),

  /// iPhone and iPad.
  iphone({PhoneMaker.apple});

  const GuideSection(this.makers);

  /// The phones it fits.
  final Set<PhoneMaker> makers;

  /// The sets of steps the guide of [topic] holds, the one for [maker]'s
  /// phone first: its own where there is one, else the general one.
  static List<GuideSection> of(GuideTopic topic, PhoneMaker maker) {
    final sections = switch (topic) {
      GuideTopic.notifications => [xiaomi, android, iphone],
      GuideTopic.exactAlarms => [samsung, android],
      GuideTopic.fullScreen => [xiaomi, android, iphone],
      GuideTopic.background => [
        samsung,
        xiaomi,
        huawei,
        honor,
        oppo,
        oneplus,
        vivo,
        pixel,
        android,
        iphone,
      ],
      GuideTopic.location || GuideTopic.volume => [android, iphone],
    };
    final own = sections.firstWhere(
      (section) => section.makers.contains(maker),
      orElse: () => sections.first,
    );
    return [own, ...sections.where((section) => section != own)];
  }
}
