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
}

/// Records the rings handed to Android's alarm clock.
class FakePrayerAlarmPlatform implements PrayerAlarmPlatform {
  /// The rings as last scheduled.
  List<PrayerAlarmRing> rings = [];

  /// The config they were scheduled with.
  PrayerAlarmConfig? config;

  /// Whether the fake platform takes them (false: as if it failed).
  bool works = true;

  @override
  Future<bool> schedule(
    List<PrayerAlarmRing> rings,
    PrayerAlarmConfig config,
  ) async {
    if (!works) return false;
    this.rings = rings;
    this.config = config;
    return true;
  }

  @override
  Future<void> cancelAll() async => rings = [];
}
