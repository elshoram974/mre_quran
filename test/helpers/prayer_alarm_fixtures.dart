import 'package:mre_quran/features/prayer/data/prayer_alarm_platform.dart';
import 'package:mre_quran/features/prayer/data/prayer_alarms_repository.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';

/// Keeps the prayer alarms in memory.
class MemoryPrayerAlarmsRepository implements PrayerAlarmsRepository {
  /// The alarms as last saved.
  List<PrayerAlarm> alarms = [];

  @override
  Future<List<PrayerAlarm>> load() async => alarms;

  @override
  Future<void> save(List<PrayerAlarm> alarms) async => this.alarms = alarms;

  /// The shared choices as last saved.
  PrayerAlarmOptions options = const PrayerAlarmOptions();

  @override
  Future<PrayerAlarmOptions> loadOptions() async => options;

  @override
  Future<void> saveOptions(PrayerAlarmOptions options) async =>
      this.options = options;

  /// The rings dismissed in the app's notice.
  Map<String, DateTime> dismissed = {};

  /// The notices handed to the phone.
  Map<String, UpcomingNotice> notices = {};

  @override
  Future<Map<String, DateTime>> loadSkipped() async => dismissed;

  @override
  Future<void> saveSkipped(Map<String, DateTime> skipped) async =>
      dismissed = skipped;

  @override
  Future<Map<String, UpcomingNotice>> loadNotices() async => notices;

  @override
  Future<void> saveNotices(Map<String, UpcomingNotice> notices) async =>
      this.notices = notices;
}

/// Records the rings handed to the phone's alarm clock.
class FakePrayerAlarmPlatform implements PrayerAlarmPlatform {
  /// The rings as last scheduled.
  List<PrayerAlarmRing> rings = [];

  /// The config they were scheduled with.
  PrayerAlarmConfig? config;

  /// Whether the fake platform takes them (false: as if it failed).
  bool works = true;

  bool extras = true;
  final List<List<String>> kept = [];
  final List<(PrayerAlarmRing, PrayerAlarmConfig)> tried = [];
  AlarmTone? file;

  @override
  Future<bool> hasExtras() async => extras;

  @override
  Future<AlarmTone?> pickToneFile() async => file;

  @override
  Future<void> keepTones(List<String> files) async => kept.add(files);

  @override
  Future<bool> tryNow(PrayerAlarmRing ring, PrayerAlarmConfig config) async {
    tried.add((ring, config));
    return true;
  }

  @override
  Future<AlarmHandover> schedule(
    List<PrayerAlarmRing> rings,
    PrayerAlarmConfig config,
  ) async {
    if (!works || !supported) return AlarmHandover.refused;
    this.rings = rings;
    this.config = config;
    return AlarmHandover.complete;
  }

  /// The alarms whose unstopped rings the last [cancelAll] kept.
  List<String>? keptOnCancel;

  @override
  Future<void> cancelAll({List<String> alarmIds = const []}) async {
    rings = [];
    keptOnCancel = alarmIds;
  }

  /// The rings dismissed from the phone's own notice.
  final Map<String, DateTime> skippedRings = {};

  @override
  Future<Map<String, DateTime>> skipped() async => {...skippedRings};

  @override
  Future<void> unskip(String key) async => skippedRings.remove(key);

  /// Whether the phone rings the alarms as its alarm clock.
  bool supported = true;

  /// What [requestPermission] answers.
  bool allowed = true;

  @override
  Future<bool> isSupported() async => supported;

  /// How many times the person was asked to let the app set alarms.
  int permissionAsked = 0;

  @override
  Future<bool> requestPermission() async {
    permissionAsked++;
    return allowed;
  }

  /// What [pickTone] answers, as if the person picked it.
  AlarmTone? picked;

  /// The tone last previewed, null once stopped.
  AlarmTone? previewing;

  /// What [canFillScreen] answers.
  bool fillsScreen = true;

  /// How many times the full-screen setting was opened.
  int fillScreenSettingsOpened = 0;

  @override
  Future<AlarmTone?> pickTone(AlarmTone current) async => picked;

  @override
  Future<bool> previewTone(AlarmTone tone) async {
    previewing = tone;
    return endsAtOnce;
  }

  /// Whether a preview is over as soon as it is asked for.
  bool endsAtOnce = false;

  @override
  Future<void> stopPreview() async => previewing = null;

  @override
  Future<bool> canFillScreen() async => fillsScreen;

  @override
  Future<void> openFillScreenSettings() async => fillScreenSettingsOpened++;

  /// What [canNotify] answers.
  bool notifies = true;

  /// How many times the notification settings were opened.
  int notificationSettingsOpened = 0;

  @override
  Future<bool> canNotify() async => notifies;

  @override
  Future<void> openNotificationSettings() async => notificationSettingsOpened++;
}
